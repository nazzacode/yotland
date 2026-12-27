"""webapp: a website as an app of its own, without a rebuild.

  webapp add [url] [name]    no url = the address you copied. Name and icon come from the page
  webapp list
  webapp remove <slug>       only what `add` made
  webapp open <slug|url>
  webapp sync                launcher entries in step with the list (rebuilds call this)

add --notify: the answer as a notification (menu, launcher).
Fetches the page, its manifest and its icon; no cookies, 8 s and a few MB at most each.
Writes ~/.config/yotland/webapps.json, ~/.local/share/applications/webapp-<slug>.desktop,
~/.local/share/yotland/webapps/<slug>.png, ~/.local/state/yotland/webapps.lua (names for the window tabs).
"""
import ipaddress
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import unicodedata
from contextlib import contextmanager
from html.parser import HTMLParser
from http.client import HTTPException
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import quote, urljoin, urlsplit, urlunsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

sys.path.insert(0, "@lib@")
from applist import ADDED, added, apps, declared, is_url

BROWSER, LAUNCH = "@browser@", "@launch@"  # zen: zen-webapp · a Chromium: itself
ENTRIES = Path.home() / ".local/share/applications"
ICONS = Path.home() / ".local/share/yotland/webapps"
NAMES = Path.home() / ".local/state/yotland/webapps.lua"
MARK = "X-Yotland-WebApp=added"
SECONDS, PAGE, ICON = 8, 1 << 20, 4 << 20
AGENT = "Mozilla/5.0 (X11; Linux x86_64) webapp"
WEB_ERRORS = (OSError, HTTPException, ValueError)


class Sorry(Exception):
    """a plain sentence for the person who asked"""


# ---- fetch ------------------------------------------------------------------------------------------------------
class WebOnly(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return super().redirect_request(req, fp, code, msg, headers, newurl) if is_url(newurl) else None


@contextmanager
def at_most(seconds):
    def late(*_):
        raise TimeoutError("too slow")
    old = signal.signal(signal.SIGALRM, late)
    signal.setitimer(signal.ITIMER_REAL, seconds)
    try:
        yield
    finally:
        signal.setitimer(signal.ITIMER_REAL, 0)
        signal.signal(signal.SIGALRM, old)


def fetch(url, limit):
    """→ (up to limit + 1 bytes, address after redirects, charset)"""
    if not (is_url(url) or url.startswith("data:image/")):
        raise ValueError("not a web address")
    with at_most(SECONDS), build_opener(WebOnly).open(Request(url, headers={"User-Agent": AGENT}), timeout=SECONDS) as r:
        return r.read(limit + 1), r.url or url, r.headers.get_content_charset()


# ---- read the page ----------------------------------------------------------------------------------------------
class Head(HTMLParser):
    def __init__(self, html):
        super().__init__()
        self.title, self.meta, self.links, self.base, self.inside = "", {}, [], "", False
        self.feed(html)

    def handle_starttag(self, tag, attrs):
        a = {k: v or "" for k, v in attrs}
        self.inside = tag == "title" and not self.title
        if tag == "meta" and a.get("name"):
            self.meta.setdefault(a["name"].lower(), a.get("content", ""))
        if tag == "link" and a.get("href"):
            self.links.append((a.get("rel", "").lower().split(), a["href"].strip(), a))
        if tag == "base":
            self.base = self.base or a.get("href", "")

    def handle_endtag(self, tag):
        self.inside = False

    def handle_data(self, data):
        self.title += data if self.inside else ""


def decoded(raw, charset):
    m = re.search(rb"<meta[^>]+charset=[\"']?([\w-]+)", raw[:4096], re.I)
    try:
        return raw.decode(charset or (m[1].decode() if m else "utf-8"), "replace")
    except LookupError:
        return raw.decode("utf-8", "replace")


def size(sizes, href="", kind=""):
    """edge in px; a drawing (svg) fits any size"""
    if "svg" in kind or urlsplit(href).path.endswith(".svg") or "any" in sizes:
        return 1024
    return max((int(n) for n in re.findall(r"(\d{1,5})x", sizes.lower())), default=0)


def manifest(url):
    """→ (names, icons best first); a missing or odd one counts as empty"""
    try:
        raw, at, _ = fetch(url, PAGE)
        m = json.loads(raw)
        icons = [(("any" in i.get("purpose", "any").split()), size(i.get("sizes", ""), i["src"], i.get("type", "")), urljoin(at, i["src"]))
                 for i in m.get("icons", []) if i.get("purpose", "") != "monochrome"]
        return [n for n in (m.get("name"), m.get("short_name")) if isinstance(n, str)], [i[2] for i in sorted(icons, reverse=True)]
    except (*WEB_ERRORS, AttributeError, KeyError, TypeError):
        return [], []


def read_page(url):
    """→ (names, icon addresses), best first. Only an address that leads nowhere is an error."""
    try:
        raw, at, charset = fetch(url, PAGE)
    except HTTPError as e:
        if e.code in (404, 410):
            raise Sorry(f"There is no page at {url} ({e.code}).")
        if e.code < 400:
            raise Sorry(f"Cannot reach {url}: it sends you to something that is no web page.")
        return [], [urljoin(url, "/favicon.ico")]  # exists, but wants a login or no robots
    except WEB_ERRORS as e:
        raise Sorry(f"Cannot reach {url}: {getattr(e, 'reason', None) or e}")
    head = Head(decoded(raw[:PAGE], charset))
    base = urljoin(at, head.base)
    links = lambda *rels: [urljoin(base, h) for _, h in sorted(
        ((size(a.get("sizes", ""), h, a.get("type", "")), h) for rel, h, a in head.links if set(rel) & set(rels)), reverse=True)]
    names, icons = manifest(links("manifest")[0]) if links("manifest") else ([], [])
    return ([*names, head.meta.get("application-name", ""), head.meta.get("apple-mobile-web-app-title", ""), head.title],
            [*icons[:3], *links("apple-touch-icon", "apple-touch-icon-precomposed")[:2], *links("icon")[:3], urljoin(at, "/favicon.ico")])


# ---- name, slug, icon -------------------------------------------------------------------------------------------
def tidy(name):
    """one printable line (it goes into a launcher entry), the site's name rather than its slogan"""
    line = " ".join("".join(c if c.isprintable() else " " for c in name).split())
    return (line if len(line) <= 30 else re.split(r"\s+[-–—|·•]\s+|: ", line)[0])[:40].strip()


def slug_of(text):
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "-", plain).strip("-")


def free(slug):
    taken = lambda s: s in apps() or (ENTRIES / f"webapp-{s}.desktop").exists()
    return next(s for s in (slug, *(f"{slug}-{n}" for n in range(2, 1000))) if not taken(s))


def logo(*args, raw=b""):
    """a PNG from yot-logos (logos/)"""
    r = subprocess.run(["@logos@", *args], input=raw, capture_output=True, timeout=SECONDS)
    if r.returncode:
        raise ValueError("not a picture")
    return r.stdout


def png(raw):
    """any picture → PNG of at most 512 px; ValueError if it is none"""
    if len(raw) > ICON:
        raise ValueError("too large")
    return logo("png", raw=raw)


def letter(slug):
    return logo("letter", slug)


def icon(urls, slug):
    for url in dict.fromkeys(urls):
        try:
            return png(fetch(url, ICON)[0])
        except (*WEB_ERRORS, subprocess.TimeoutExpired):
            continue
    return letter(slug)


# ---- files ------------------------------------------------------------------------------------------------------
def write(path, data):
    """→ did it change"""
    data = data if isinstance(data, bytes) else data.encode()
    if path.exists() and path.read_bytes() == data:
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_bytes(data)
    os.replace(tmp, path)
    return True


def save(mine):
    write(ADDED, json.dumps({s: {"name": a["name"], "url": a["url"]} for s, a in sorted(mine.items())}, indent=2, ensure_ascii=False) + "\n")


def window_class(slug, url):
    u = urlsplit(url)
    return f"webapp-{slug}" if BROWSER == "zen" else f"chrome-{u.netloc}_{(u.path or '/').replace('/', '_')}-Default"


def desktop(slug, a):
    name = a["name"].replace("\\", "\\\\")
    return (f"[Desktop Entry]\nType=Application\nName={name}\nExec=webapp open {slug}\nIcon={ICONS / slug}.png\nCategories=Network;\n"
            f"Keywords={urlsplit(a['url']).hostname};webapp;\nStartupWMClass={window_class(slug, a['url'])}\nTerminal=false\n{MARK}\n")


def sync():
    """launcher entries, icons and tab names from the list; entries of apps that left it or are declared by now go"""
    want = {s: a for s, a in added().items() if s not in declared()}
    for slug, a in want.items():
        if not (ICONS / f"{slug}.png").exists():
            write(ICONS / f"{slug}.png", letter(slug))
        write(ENTRIES / f"webapp-{slug}.desktop", desktop(slug, a))
    for f in ENTRIES.glob("webapp-*.desktop"):
        if f.stem.removeprefix("webapp-") not in want and MARK in f.read_text(errors="replace").splitlines():
            f.unlink()
    if want or NAMES.exists():
        q = lambda s: json.dumps(s, ensure_ascii=False)
        new = write(NAMES, "return {\n" + "".join(f"  [{q(s)}] = {q(a['name'])},\n" for s, a in sorted(want.items())) + "}\n")
        if new and os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") and shutil.which("hyprctl"):
            subprocess.run(["hyprctl", "reload"], capture_output=True)  # the window tabs read the names then


def zen(arg):
    """→ (lines it said, or None when it failed, its last complaint)"""
    if BROWSER != "zen":
        return [], ""
    r = subprocess.run([LAUNCH, arg], capture_output=True, text=True)
    return None if r.returncode else r.stdout.split(), (r.stderr.strip().splitlines() or [""])[-1].removeprefix("zen-webapp: ")


# ---- commands ---------------------------------------------------------------------------------------------------
def address(text):
    """what a person types or copies → full address"""
    text = text.strip()
    if "://" not in text:
        host = re.split(r"[:/?#]", text)[0]
        try:
            local = host == "localhost" or bool(ipaddress.ip_address(host))
        except ValueError:
            local = False
        text = ("http://" if local else "https://") + text
    if not is_url(text):
        raise Sorry(f"Not a web address: {text[:80]}")
    u = urlsplit(text)
    if "@" in u.netloc:
        raise Sorry("That address has a login in it. Give it without the part before the @.")
    try:
        host = u.netloc.encode("idna").decode().lower()
    except UnicodeError:
        raise Sorry(f"Not a web address: {text[:80]}")
    keep = "/%:@!$&'()*+,;=~-._?"
    return urlunsplit((u.scheme, host, quote(u.path or "/", safe=keep), quote(u.query, safe=keep), quote(u.fragment, safe=keep)))


def copied():
    try:
        text = subprocess.run(["@paste@", "-n", "-t", "text"], capture_output=True, text=True, timeout=3).stdout.strip()
    except (OSError, ValueError, subprocess.TimeoutExpired):
        text = ""
    if not re.match(r"https?://\S+$", text):
        raise Sorry("Copy the page's address first (in Zen: y twice), then do this again.")
    return text


def add(url=None, *name):
    url, mine = address(url or copied()), added()
    if twin := next((a for a in apps().values() if a["url"].rstrip("/") == url.rstrip("/")), None):
        return f"{twin['name']} is a web app already ({twin['slug']})."
    names, icons = read_page(url)
    host = urlsplit(url).hostname.removeprefix("www.")
    title = next((t for n in (" ".join(name), *names, host) if (t := tidy(n))))
    slug = free(slug_of(title) or slug_of(host) or "app")
    write(ICONS / f"{slug}.png", icon(icons, slug))
    save({**mine, slug: {"name": title, "url": url}})
    sync()
    done, complaint = zen("--sync")
    if done is None:
        return f"{title} is in the launcher ({slug}). Zen does not know it yet: {complaint}"
    wait = slug in (zen("--pending")[0] or [])
    return f"{title} is in the launcher ({slug})." + (
        "\nRestart Zen once: it reads its web apps only when it starts. Until then it opens as an ordinary window." if wait else "")


def remove(slug):
    mine = added()
    if slug not in mine:
        raise Sorry(f"{slug} is declared in your Nix config: take it out there." if slug in declared() else f"No web app called {slug}. See: webapp list")
    name = mine.pop(slug)["name"]
    save(mine)
    (ICONS / f"{slug}.png").unlink(missing_ok=True)
    sync()
    zen("--sync")
    return f"{name} is gone. Logins and cookies stay in the browser."


def listing():
    mine, waits = added(), zen("--pending")[0] or []
    rows = [(s, a["name"], a["url"], "declared" if s in declared() else "added", "after a Zen restart" if s in waits else "")
            for s, a in sorted({**mine, **declared()}.items())]
    wide = [max(map(len, c)) for c in zip(*rows)]
    return "\n".join("  ".join(v.ljust(w) for v, w in zip(r, wide)).rstrip() for r in rows) or "None yet: webapp add <url>"


def launch(what):
    """a slug, or an address at or below an app's own; the app opens on its own page"""
    every = apps()
    if what not in every:
        url = address(what) if "." in what or ":" in what else ""
        under = [s for s, a in every.items() if url.rstrip("/") == a["url"].rstrip("/") or url.startswith(a["url"].rstrip("/") + "/")]
        if not under:
            raise Sorry(f"No web app for {what}. Make one: webapp add {what}" if url else f"No web app called {what}. See: webapp list")
        what = max(under, key=lambda s: len(every[s]["url"]))
    os.execvp(LAUNCH, [LAUNCH, what if BROWSER == "zen" else f"--app={every[what]['url']}"])


COMMANDS = {"add": (add, 0, 99), "remove": (remove, 1, 1), "list": (listing, 0, 0), "open": (launch, 1, 1), "sync": (sync, 0, 0)}


def main(argv):
    loud = "--notify" in argv
    cmd, *args = [a for a in argv if a != "--notify"] or [""]
    run, least, most = COMMANDS.get(cmd, (None, 0, 0))
    if not run or not least <= len(args) <= most or any(a.startswith("-") for a in args):
        print(__doc__.strip(), file=sys.stdout if cmd in ("-h", "--help", "help") else sys.stderr)
        return 0 if cmd in ("-h", "--help", "help") else 2
    try:
        text, code = run(*args), 0
    except Sorry as e:
        text, code = str(e), 1
    except (OSError, ValueError) as e:  # a list someone broke by hand, a full disk
        text, code = f"{ADDED if isinstance(e, ValueError) else 'webapp'}: {e}", 1
    if loud:
        subprocess.run(["@notify@", "-a", "Web apps", text.split("\n")[0], "\n".join(text.split("\n")[1:])], check=False)
        return 0  # told already; the menu would tell it twice
    if text:
        print(text, file=sys.stderr if code else sys.stdout)
    return code


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
