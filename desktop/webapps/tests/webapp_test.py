#!/usr/bin/env python3
"""webapp + zen-webapp against a throwaway HOME, a web server on 127.0.0.1 and stand-ins for Zen, flatpak, clipboard, notifications.
  nix build .#checks.x86_64-linux.webapps
Nothing outside the temp folder is read or written; the real Zen is never asked."""
import io, json, os, shutil, stat, subprocess, sys, tempfile, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from PIL import Image

SRC = Path(__file__).resolve().parents[1]
TMP = Path(tempfile.mkdtemp(prefix="webapp-test-"))
HOME, LIB, BIN = TMP / "home", TMP / "lib", TMP / "bin"
PROF = HOME / ".var/app/app.zen_browser.zen/.zen/test"
ENTRIES, ICONS, LIST = HOME / ".local/share/applications", HOME / ".local/share/yotland/webapps", HOME / ".config/yotland/webapps.json"
checks = 0


def ok(what, true, seen=""):
    global checks
    checks += 1
    if not true:
        sys.exit(f"FAILED: {what}\n{seen}")


# ---- web server -------------------------------------------------------------------------------------------------
def picture(edge, colour, kind="PNG"):
    out = io.BytesIO()
    Image.new("RGBA", (edge, edge), colour).save(out, kind)
    return out.getvalue()


RED, GREEN, BLUE = (255, 0, 0, 255), (0, 255, 0, 255), (0, 0, 255, 255)
html = lambda head: ("text/html; charset=utf-8", f"<!doctype html><html><head>{head}</head><body><svg><title>no</title></svg></body></html>".encode())
PAGES = {
    "/full/": html('<title>Slogan first | Full</title><link rel="manifest" href="app.json"><link rel="apple-touch-icon" href="/green.png"><link rel="icon" href="/blue.png">'),
    "/full/app.json": ("application/json", json.dumps({"name": "Full App", "icons": [{"src": "small.png", "sizes": "48x48"}, {"src": "/red.png", "sizes": "192x192"},
                                                                                    {"src": "/blue.png", "sizes": "512x512", "purpose": "monochrome"}]}).encode()),
    "/apple/": html('<title>Apple &amp;\n Pear</title><link rel=icon sizes=512x512 href=/blue.png><link rel="apple-touch-icon" href="/green.png">'),
    "/icons/": html('<title>Icons</title><link rel="icon" sizes="16x16" href="/red.png"><link rel="shortcut icon" sizes="96x96" href="/blue.ico">'),
    "/svg/": html("""<title>Drawing</title><link rel="icon" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 8 8'%3E%3Crect width='8' height='8' fill='%2300ff00'/%3E%3C/svg%3E">"""),
    "/plain/": html("<title>Plain</title>"),
    "/broken/": html('<title>Broken</title><link rel="manifest" href="/nothing.json"><link rel="icon" href="/fake.png"><link rel="icon" href="file:///etc/passwd">'),
    "/big/": html('<title>Big</title><link rel="icon" href="/huge.png">'),
    "/evil/": html("<title>Evil&#10;Exec=rm -rf ~&#13;&#10;\\n%u\"</title>"),
    "/untitled/": html(""),
    "/japanese/": html("<title>日本語</title>"),
    "/red.png": ("image/png", picture(192, RED)), "/green.png": ("image/png", picture(180, GREEN)), "/blue.png": ("image/png", picture(512, BLUE)),
    "/blue.ico": ("image/x-icon", picture(96, BLUE, "ICO")), "/fake.png": ("image/png", b"\x89PNG\r\n\x1a\nnot really"), "/huge.png": ("image/png", b"\x89PNG" + b"0" * (5 << 20)),
}
asked = []


class Site(BaseHTTPRequestHandler):
    def do_GET(self):
        asked.append((self.path, dict(self.headers)))
        if self.path == "/slow/":
            for _ in range(200):  # drips: no single wait is long
                try:
                    self.wfile.write(b"X"), time.sleep(0.1)
                except OSError:
                    return
            return
        self.path = self.path.split("?")[0]
        code = {"/moved/": 302, "/tofile/": 302, "/login/": 403}.get(self.path, 200 if self.path in PAGES else 404)
        kind, body = PAGES.get(self.path, ("text/plain", b""))
        self.send_response(code)
        if code == 302:
            self.send_header("Location", {"/moved/": "/full/", "/tofile/": "file:///etc/passwd"}[self.path])
        self.send_header("Content-Type", kind)
        self.send_header("Set-Cookie", "track=me")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        try:
            self.wfile.write(body)
        except OSError:
            pass

    def log_message(self, *_):
        pass


server = ThreadingHTTPServer(("127.0.0.1", 0), Site)
threading.Thread(target=server.serve_forever, daemon=True).start()
WEB = f"http://127.0.0.1:{server.server_port}"


# ---- the two programs, filled in as pkgs/webapps.nix does ------------------------------------------------------------
def program(name, text):
    f = BIN / name
    f.write_text(text)
    f.chmod(f.stat().st_mode | stat.S_IXUSR)
    return f


def filled(name, **subst):
    text = (SRC / name).read_text()
    for k, v in subst.items():
        text = text.replace(f"@{k}@", str(v))
    return text


for d in (HOME, LIB, BIN, PROF):
    d.mkdir(parents=True)
stub = lambda name, body: program(name, f"#!/bin/sh\n{body}\n")
says = lambda name: stub(name, f'printf "%s\\n" "$*" >> {TMP}/{name}.log')
says("notify"), says("flatpak"), says("chromium")
stub("pgrep", f"cat {TMP}/zen-runs 2>/dev/null")
stub("paste", f"cat {TMP}/clipboard 2>/dev/null")
DECLARED = [{"slug": "linear", "name": "Linear", "url": "https://linear.app/x/", "id": "b1946ac9-2ee1-5bc4-8d23-1f1b8e8b8e8b"}]
(TMP / "manifest.json").write_text(json.dumps(DECLARED))
(LIB / "applist.py").write_text(filled("applist.py", manifest=TMP / "manifest.json", prefix="test-"))
py = f"#!{sys.executable}\n"
zen_webapp = program("zen-webapp", py + filled("zen-webapp.py", lib=LIB, pgrep=BIN / "pgrep", notify=BIN / "notify"))
fill = dict(lib=LIB, notify=BIN / "notify", paste=BIN / "paste", logos=shutil.which("yot-logos"))
webapp = program("webapp", py + filled("webapp.py", browser="zen", launch=zen_webapp, **fill))
chromium = program("webapp-chromium", py + filled("webapp.py", browser="chromium", launch=BIN / "chromium", **fill))

(PROF.parent / "profiles.ini").write_text("[Install1]\nDefault=test\n")

env = {"HOME": str(HOME), "PATH": f"{BIN}:{os.environ['PATH']}", "PYTHONDONTWRITEBYTECODE": "1", "YOTLAND_DIR": str(SRC.parent)}
assert "HYPRLAND_INSTANCE_SIGNATURE" not in env


def run(*args, prog=webapp):
    r = subprocess.run([prog, *args], env=env, capture_output=True, text=True, timeout=60)
    ok(f"no traceback: {args}", "Traceback" not in r.stderr, r.stderr)
    return r


def log(name):
    f = TMP / f"{name}.log"
    text = f.read_text() if f.exists() else ""
    f.unlink(missing_ok=True)
    return text


def files():
    return {str(f.relative_to(HOME)): f.read_bytes() for d in (ENTRIES, ICONS, LIST.parent) for f in d.rglob("*") if f.is_file()}


entry = lambda slug: (ENTRIES / f"webapp-{slug}.desktop").read_text()
colour = lambda slug: Image.open(ICONS / f"{slug}.png").convert("RGBA").getpixel((60, 60))
mine = lambda: json.loads(LIST.read_text())
registry = lambda: {t.get("shortcutRelativePath"): t for t in json.loads((PROF / "taskbartabs/taskbartabs.json").read_text())["taskbarTabs"]}
zen_runs = lambda on: (TMP / "zen-runs").write_text(f"{os.getpid()} /app/zen/zen --name app.zen_browser.zen\n" if on else "")

try:
    # add: name, icon by rank, entry, list, Zen's registry
    r = run("add", f"{WEB}/full/")
    ok("add", r.returncode == 0 and "Full App is in the launcher (full-app)" in r.stdout and "estart" not in r.stdout, r.stdout + r.stderr)
    ok("list file", mine() == {"full-app": {"name": "Full App", "url": f"{WEB}/full/"}}, mine())
    ok("manifest icon, monochrome skipped", colour("full-app") == RED)
    ok("entry", all(x in entry("full-app").splitlines() for x in ("Name=Full App", "Exec=webapp open full-app", f"Icon={ICONS}/full-app.png", "StartupWMClass=webapp-full-app")), entry("full-app"))
    ok("registry has both lists", {"webapp-full-app.desktop", "webapp-linear.desktop"} == set(registry()), registry())
    ok("only the page, its manifest, its icon", [p for p, _ in asked] == ["/full/", "/full/app.json", "/red.png"], asked)
    ok("no cookies", not any("cookie" in k.lower() or "referer" in k.lower() for _, h in asked for k in h))
    run("add", f"{WEB}/apple/"); ok("title on one line, touch icon", "Name=Apple & Pear\n" in entry("apple-pear") and colour("apple-pear") == GREEN, entry("apple-pear"))
    run("add", f"{WEB}/icons/"); ok("largest favicon, .ico", colour("icons") == BLUE)
    run("add", f"{WEB}/svg/"); ok("drawing in the page", colour("drawing") == GREEN)
    run("add", f"{WEB}/plain/"); ok("no icon → a letter", Image.open(ICONS / "plain.png").size == (512, 512) and colour("plain")[:3] == (0x5b, 0x64, 0x70), colour("plain"))
    r = run("add", f"{WEB}/broken/"); ok("broken manifest and icons → a letter", r.returncode == 0 and colour("broken")[:3] == (0x5b, 0x64, 0x70), r.stderr)
    run("add", f"{WEB}/big/"); ok("icon over the limit → a letter", colour("big")[:3] == (0x5b, 0x64, 0x70))
    run("add", f"{WEB}/evil/"); evil = next(s for s in mine() if s.startswith("evil"))
    ok("a title cannot write into the entry", [ln for ln in entry(evil).splitlines() if ln.startswith("Exec")] == [f"Exec=webapp open {evil}"], entry(evil))
    run("add", f"{WEB}/untitled/", "My", "Own", "Name"); ok("a name of one's own", mine()["my-own-name"]["name"] == "My Own Name")
    run("add", f"{WEB}/japanese/"); ok("no Latin letters → slug from the host", mine()["127-0-0-1"]["name"] == "日本語", mine())
    run("add", f"{WEB}/login/"); ok("page wants a login → named by its host", mine()["127-0-0-1-2"]["name"] == "127.0.0.1", mine())
    run("add", f"{WEB}/moved/", "Moved"); ok("redirect followed, given address kept", mine()["moved"]["url"].endswith("/moved/") and colour("moved") == RED)

    # collisions
    r = run("add", f"{WEB}/plain/?again", "Plain"); ok("same name, other page → -2", "(plain-2)" in r.stdout, r.stdout)
    r = run("add", f"{WEB}/plain/?linear", "Linear"); ok("name of a declared app → -2", "(linear-2)" in r.stdout and not (ENTRIES / "webapp-linear.desktop").exists(), r.stdout)
    (ENTRIES / "webapp-foreign.desktop").write_text("[Desktop Entry]\n")
    r = run("add", f"{WEB}/plain/?f", "Foreign"); ok("someone else's entry stays", "(foreign-2)" in r.stdout and entry("foreign") == "[Desktop Entry]\n", r.stdout)
    was = files(); r = run("add", f"{WEB}/plain"); ok("same page twice", "already" in r.stdout and files() == was, r.stdout)
    r = run("add", "https://linear.app/x"); ok("declared page", "Linear is a web app already" in r.stdout and files() == was, r.stdout)

    # bad addresses: said plainly, nothing written
    for bad, word in {"file:///etc/passwd": "Not a web", "javascript:alert(1)": "Not a web", "not a url": "Not a web", "http://": "Not a web", "https://me:secret@localhost/": "login",
                      f"{WEB}/none/": "no page", "http://127.0.0.1:9/": "Cannot reach", "https://nowhere.invalid/": "Cannot reach", f"{WEB}/tofile/": "Cannot reach"}.items():
        r = run("add", bad)
        ok(f"bad address {bad}", r.returncode == 1 and word in r.stderr and r.stdout == "" and files() == was, r.stderr)
    t = time.monotonic(); r = run("add", f"{WEB}/slow/"); ok("a page that drips is given up", r.returncode == 1 and time.monotonic() - t < 12 and files() == was, r.stderr)
    ok("usage", run().returncode == 2 and run("add", "--what").returncode == 2 and run("remove").returncode == 2 and run("--help").returncode == 0)

    # list, open
    r = run("list"); ok("list", any(ln.split()[0] == "linear" and "declared" in ln for ln in r.stdout.splitlines()) and "added" in r.stdout and "restart" not in r.stdout, r.stdout)
    log("flatpak"); run("open", "full-app")
    ident = registry()["webapp-full-app.desktop"]["id"]
    ok("open → Zen's app window", f"-taskbar-tab {ident} -new-window {WEB}/full/" in log("flatpak"))
    run("open", f"{WEB}/full/deeper?x=1"); ok("open by address", ident in log("flatpak"))
    ok("open: unknown", run("open", "nope").returncode == 1 and "webapp add" in run("open", "example.com").stderr and log("flatpak") == "")

    # Zen is running: says so once, no second app in Zen
    zen_runs(True)
    r = run("add", f"{WEB}/plain/?late", "Late"); ok("says: restart Zen", "Restart Zen once" in r.stdout, r.stdout)
    ok("list says it too", [ln.split()[0] for ln in run("list").stdout.splitlines() if "restart" in ln] == ["late"])
    log("notify"); run("open", "late"); seen = log("flatpak"); ok("till then an ordinary window", "-taskbar-tab" not in seen and "?late" in seen and "restart Zen" in log("notify"), seen)
    run("open", "full-app"); ok("known apps open as ever", "-taskbar-tab" in log("flatpak") and log("notify") == "")
    reg = PROF / "taskbartabs/taskbartabs.json"; reg.write_text(reg.read_text().replace(json.dumps(registry()["webapp-full-app.desktop"]["scopes"][0]["hostname"]), '"gone.example"'))
    run("open", "full-app"); seen = log("flatpak"); ok("moved to another host: its new address, in an ordinary window till the restart", "-taskbar-tab" not in seen and "/full/" in seen and "restart Zen" in log("notify"), seen)
    zen_runs(False); run("open", "late"); ok("after the restart: an app", "-taskbar-tab" in log("flatpak"))

    # copied address + notification
    (TMP / "clipboard").write_text(f"{WEB}/plain/?copied\n")
    r = run("add", "--notify"); ok("copied address", r.returncode == 0 and "is in the launcher" in log("notify") and "plain-3" in mine(), r.stderr)
    (TMP / "clipboard").write_text("some words"); was = files()
    run("add", "--notify"); ok("nothing useful copied", "Copy the page's address first" in log("notify") and files() == was)

    # tab names
    if lua := shutil.which("lua"):
        r = subprocess.run([lua, "-e", f'local r = dofile("{SRC.parent}/hypr/tab-icons.lua").rules; for i = 1, 40 do if r[i] then print(r[i].class, r[i].strip) end end'], env=env, capture_output=True, text=True)
        ok("tab-icons.lua loads", r.stdout, r.stderr)
        rows = [ln.split("\t")[0] for ln in r.stdout.splitlines()]
        ok("tab rules: longer names first", rows.index("webapp-plain-2") < rows.index("webapp-plain") and "webapp-127-0-0-1" in rows, r.stdout + r.stderr)

    # declared wins, and gives way again
    (TMP / "manifest.json").write_text(json.dumps([*DECLARED, {"slug": "icons", "name": "Icons (mine)", "url": "https://icons.example/", "id": "x"}]))
    run("sync"); ok("declared by now → our entry goes, the list keeps it", not (ENTRIES / "webapp-icons.desktop").exists() and "icons" in mine())
    run("--sync", prog=zen_webapp); ok("Zen gets the declared one", registry()["webapp-icons.desktop"]["startUrl"] == "https://icons.example/")
    ok("remove: declared as well", run("remove", "linear").returncode == 1 and "declared in your Nix config" in run("remove", "linear").stderr)
    (TMP / "manifest.json").write_text(json.dumps(DECLARED)); run("sync"); ok("no longer declared → back", "Icons" in entry("icons"))

    # remove: ours only
    ok("remove: unknown", run("remove", "nope").returncode == 1 and run("remove", "../../x").returncode == 1)
    for slug in list(mine()):
        ok(f"remove {slug}", run("remove", slug).returncode == 0)
    ok("nothing of ours left", set(files()) == {".config/yotland/webapps.json", ".local/share/applications/webapp-foreign.desktop"} and mine() == {}, files().keys())
    ok("registry: declared only", set(registry()) == {"webapp-linear.desktop"}, registry())

    # a list broken by hand is never overwritten
    for text in ("{ oops", '{"../x": {"name": "x", "url": "https://x.example/"}}', '{"x": {"name": "x\\nExec=y", "url": "https://x.example/"}}', '{"x": {"name": "x", "url": "file:///x"}}', "[]"):
        LIST.write_text(text)
        r = run("add", f"{WEB}/plain/"); ok(f"broken list {text}", r.returncode == 1 and "webapps.json" in r.stderr and LIST.read_text() == text, r.stderr)
        ok("declared apps still open", run("linear", prog=zen_webapp).returncode == 0 and "-taskbar-tab" in log("flatpak"))
    LIST.unlink()

    # Chromium side
    r = run("add", f"{WEB}/plain/", prog=chromium); ok("chromium: no word of Zen", r.stdout == "Plain is in the launcher (plain).\n", r.stdout)
    ok("chromium: window class", f"StartupWMClass=chrome-{WEB[7:]}__plain_-Default" in entry("plain"), entry("plain"))
    run("open", "plain", prog=chromium); ok("chromium: open", log("chromium") == f"--app={WEB}/plain/\n")
    shutil.rmtree(HOME / ".var"); r = run("add", f"{WEB}/apple/"); ok("no Zen profile yet: still in the launcher", r.returncode == 0 and "run Zen once" in r.stdout, r.stdout + r.stderr)
    print(f"{checks} checks ok")
finally:
    server.shutdown()
    shutil.rmtree(TMP)
