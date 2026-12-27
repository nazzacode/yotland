"""One program for every logo on the desktop: tab strip, top bar, dock, launcher. See desktop/logos/README.md.
  yot-logos                  draw what is new or changed (a rebuild and a new app do this by themselves)
  yot-logos soft|off         soft: each logo cut down to its mark, colours held back, one optical size. off: the apps' own icons
  yot-logos find NAME        which logo an app gets, and why
  yot-logos add NAME FILE    a one-colour logo from a picture, for a brand Simple Icons lacks
  yot-logos letter NAME [--svg]   a letter on a tile, for a site without a picture (to standard output)
  yot-logos png [FILE]       any picture as a PNG of at most 512 px (from standard input, to standard output)
  yot-logos sheet OUT.png [APP …]  contact sheet: colour and one-colour, on dark and light
Whatever the style, every app also gets a one-colour mark ("ink" in map.json); the tab strip and the shell shade it to their own letters.
Reads the .desktop files on this machine, writes ~/.local/state/yotland/icons/; nothing is redistributed.
DMS looks an app's Icon= up in map.json first (pkgs/patches/dms-icons.patch), so originals and icon themes stay as they are."""
import configparser, hashlib, io, json, os, re, shutil, subprocess, sys, tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw

STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "yotland/icons"
MINE = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "yotland/logos"  # what `add` made: yours first
OURS = Path(os.environ.get("YOTLAND_DIR") or "/etc/yotland/root") / "logos"
MARKS = [MINE, OURS / "own", Path("/etc/yotland/tab-icons")]  # the last: Simple Icons (CC0)
NAMES = json.loads((OURS / "names.json").read_text()) if (OURS / "names.json").exists() else {}  # app → logo, where the two names differ; tab-icons.lua reads it too
STYLES, DEFAULT = ("soft", "off"), "soft"
N = 256                # canvas
TILE = 232             # tile side: 12px of air, so tiles match glyph height next to text
GLYPH = 0.64           # a free-standing logo's box / tile side
GRAPHITE, PAPER = (44, 44, 48), (240, 240, 243)
ZOOM = {"com.mitchellh.ghostty": 1.17}  # art with a drawn bezel: crop it away
LOOSE = {"com.notion.app.desktop.notion"}  # nearly square, but a drawing, not a tile
OWN = {"google-calendar", "gmail", "google-maps", "google-translate", "gemini", "chrome", "google-chrome", "firefox"}  # soft: many colours are the logo → its own art
SOFT_CAP, SOFT_KEEP = 0.105, 0.62  # soft: chroma ceiling, and how much of the rest stays

rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
data_dirs = lambda: [Path.home() / ".local/share", Path.home() / ".nix-profile/share",
                     *map(Path, os.environ.get("XDG_DATA_DIRS", "/run/current-system/sw/share").split(":"))]

# ---- find -------------------------------------------------------------------------------------------------------
def apps():
    """{desktop id: icon value}; earlier data dirs win."""
    out = {}
    for f in (f for d in data_dirs() for f in sorted((d / "applications").glob("*.desktop"))):
        c = configparser.RawConfigParser(strict=False)
        c.optionxform = str
        try:
            c.read(f, encoding="utf-8")
            e = c["Desktop Entry"]
        except (configparser.Error, KeyError, UnicodeDecodeError):
            continue
        if e.get("Icon"):
            out.setdefault(f.stem, None if e.get("NoDisplay") == "true" else e["Icon"])
    return {k: v for k, v in out.items() if v}

def source(icon):
    """largest file for an icon name (svg first) in Adwaita / hicolor / pixmaps; absolute path = itself."""
    if icon.startswith("/"):
        return Path(icon) if Path(icon).exists() else None
    hits = [f for d in data_dirs() for pat in (f"icons/hicolor/*/*/{icon}.*", f"icons/Adwaita/*/*/{icon}.*", f"pixmaps/{icon}.*")
            for f in d.glob(pat) if f.suffix in (".svg", ".png") and "symbolic" not in str(f)]
    size = lambda f: 9999 if f.suffix == ".svg" else next((int(m[1]) for p in f.parts if (m := re.match(r"(\d+)x\d+", p))), 48)
    return max(hits, key=size, default=None)

def raster(px, path="", data=None):
    """SVG file or bytes → PNG bytes"""
    r = subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), "-a", *([str(path)] if path else [])], input=data, capture_output=True, timeout=20)
    if r.returncode:
        raise OSError(r.stderr.decode()[:120])
    return r.stdout

def load(path, px=512):
    return Image.open(io.BytesIO(raster(px, path)) if path.suffix == ".svg" else path).convert("RGBA")

plain = lambda name: re.sub(r"[^a-z0-9]", "", name.lower())  # the tab strip and Simple Icons spell logos so

def slugs(app, icon=""):
    """names to look a logo up by, best first: names.json, the name itself, its last part"""
    if app.startswith("org.gnome"):
        return []  # "Maps", "Music" would hit other brands
    last = lambda w: w.lower().split(".")[-1]
    words = [w for w in (app, icon if "/" not in icon else "", app.removeprefix("webapp-")) if w]
    return list(dict.fromkeys(s for w in words for s in (NAMES.get(w), w, last(w), last(w).replace("-", "")) if s))

def mark(app, icon):
    """file of the one-colour logo: the app's own -symbolic icon, else ours, else Simple Icons"""
    own = None if not icon or "/" in icon else next((f for d in data_dirs() for th in ("hicolor", "Adwaita") for f in d.glob(f"icons/{th}/symbolic/*/{icon}-symbolic.svg")), None)
    return own or next((f for s in slugs(app, icon) for d in MARKS if (f := d / f"{s}.svg").exists()), None)

def art(app, icon):
    """the picture to start from: the app's icon; a web app without one: its brand's logo, else a letter"""
    return source(icon) or (app.startswith("webapp-") and (mark(app, icon) or lettered(app))) or None

def lettered(app):
    f = STATE / "letters" / f"{app}.svg"
    if not f.exists():
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_bytes(letter(app.removeprefix("webapp-")))
    return f

# ---- shape ------------------------------------------------------------------------------------------------------
def trim(im):
    box = im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()  # > 40: ignore soft shadows
    return im.crop(box) if box else im

def is_plate(im):
    """the logo is already a tile: near-square and its box is ~full (a disc fills 79%)."""
    w, h = im.size
    solid = (np.asarray(im.getchannel("A")) > 200).mean()
    return 0.88 < w / h < 1.14 and solid > 0.86

def is_disc(im):
    w, h = im.size
    return 0.94 < w / h < 1.06 and (np.asarray(im.getchannel("A")) > 200).mean() > 0.72

def edge(im):
    """colour along the sides of a plate, to fill what its own corners left open."""
    a = np.asarray(im).astype(float)
    k = max(2, im.width // 24)
    mid = slice(im.width // 4, -im.width // 4)
    px = np.concatenate([a[k:2 * k, mid].reshape(-1, 4), a[-2 * k:-k, mid].reshape(-1, 4), a[mid, k:2 * k].reshape(-1, 4), a[mid, -2 * k:-k].reshape(-1, 4)])
    px = px[px[:, 3] > 200]
    return tuple(int(v) for v in np.median(px, axis=0)[:3]) if len(px) else GRAPHITE

def crop(im, zoom):
    dx, dy = (round(v * (1 - 1 / zoom) / 2) for v in im.size)
    return im.crop((dx, dy, im.width - dx, im.height - dy))

def fit(im, box):
    k = box / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (N, N))
    out.alpha_composite(im, ((N - im.width) // 2, (N - im.height) // 2))
    return out

def optical(im):
    """box for a loose logo: thin or sparse ones a little larger, solid ones smaller, so they weigh the same."""
    fill = (np.asarray(im.getchannel("A")) / 255).mean()
    return TILE * GLYPH * min(1.12, max(0.94, (0.62 / max(fill, 0.1)) ** 0.25))

lum = lambda a: a[..., :3] @ np.array([0.2126, 0.7152, 0.0722])

def tile(im, app=""):
    """→ opaque square art in its own colours, for silhouette()"""
    im = trim(im)
    if app not in LOOSE and is_plate(im):
        base = Image.new("RGBA", (N, N), (*edge(im), 255))
        base.alpha_composite(fit(crop(im, ZOOM.get(app, 1)), TILE * 1.02))
        return base
    a = np.asarray(im).astype(float)
    y = np.average(lum(a), weights=a[..., 3] + 1e-6)
    base = Image.new("RGBA", (N, N), (*(PAPER if y < 95 else GRAPHITE), 255))
    base.alpha_composite(fit(im, optical(im)))
    return base

# ---- drawing ---------------------------------------------------------------------------------------------------
# OKLab (Ottosson): equal numbers look equally light and equally strong, which sRGB or HSL do not give
M1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929], [0.2119034982, 0.6806995451, 0.1073969566], [0.0883024619, 0.2817188376, 0.6299787005]])
M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468], [1.9779984951, -2.4285922050, 0.4505937099], [0.0259040371, 0.7827717662, -0.8086757660]])

def oklab(px):
    c = np.asarray(px, float) / 255
    return np.cbrt(np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4) @ M1.T) @ M2.T

def srgb(lab):
    c = np.clip((np.asarray(lab, float) @ np.linalg.inv(M2).T) ** 3 @ np.linalg.inv(M1).T, 0, 1)
    return np.round(255 * np.where(c <= 0.0031308, 12.92 * c, 1.055 * c ** (1 / 2.4) - 0.055)).astype("uint8")

def silhouette(art):
    """no drawn mark: distance from the tile's own ground, so any logo reduces to one ink."""
    a = np.asarray(art).astype(float)[..., :3]
    m = (N - TILE) // 2 + 14
    ground = np.median(np.concatenate([a[m, m + 30:-m - 30], a[-m, m + 30:-m - 30]]), axis=0)
    d = np.linalg.norm(a - ground, axis=-1)
    d = np.clip(d / max(np.percentile(d, 97), 30), 0, 1)
    inner = Image.new("L", (N, N), 0)
    ImageDraw.Draw(inner).rounded_rectangle((m, m, N - m, N - m), 40, fill=255)
    return ImageChops.multiply(Image.fromarray((d * 255).astype("uint8"), "L"), inner)

def softened(im):
    a = np.asarray(im)
    lab = oklab(a[..., :3])
    c = np.hypot(lab[..., 1], lab[..., 2])
    lab[..., 1:] *= np.minimum(1, np.minimum(c * SOFT_KEEP + 0.01, SOFT_CAP) / np.maximum(c, 1e-4))[..., None]
    lab[..., 0] = np.clip(lab[..., 0], 0, 1) * 0.86 + 0.10
    return Image.fromarray(np.dstack([srgb(lab), a[..., 3]]), "RGBA")

def main_colour(im):
    """the logo's one strong colour, None = black and white"""
    a = np.asarray(im)
    px = a[a[..., 3] > 200][:, :3]
    lab = oklab(px) if len(px) else np.zeros((1, 3))
    c = np.hypot(lab[:, 1], lab[:, 2])
    if (c > 0.05).mean() < 0.12:
        return None
    strong = lab[c > 0.05]
    h, bins = np.histogram(np.arctan2(strong[:, 2], strong[:, 1]), 24, (-np.pi, np.pi))
    k = h.argmax()
    at = np.arctan2(strong[:, 2], strong[:, 1])
    med = np.median(strong[(at >= bins[k]) & (at <= bins[k + 1])], axis=0)
    med[0] = max(0.62, med[0])  # a dark blue tile's mark still has to show on a dark picture
    return tuple(int(v) for v in srgb(med))

NEUTRAL = {"dark": (242, 240, 227), "light": (48, 47, 44)}  # logos without a colour: paper on dark, ink on light

def soft(raw, mk, mode, app):
    """like the marks on a Mac's menu: no plate. Plate with a known logo → the logo in the plate's colour;
    plate without one → whatever stands out from its ground; anything else is already free-standing."""
    im = trim(raw)
    neutral = NEUTRAL[mode]
    y = np.average(lum(np.asarray(im).astype(float)), weights=np.asarray(im)[..., 3] + 1e-6)
    paper = mk is not None and is_disc(im) and lum(np.array([[edge(im)]], float)).min() > 225  # a coloured mark on a white disc (WhatsApp)
    if app not in OWN | LOOSE and (is_plate(im) or paper):
        col = main_colour(im) or neutral
        alpha = mk if mk is not None else silhouette(tile(raw, app))
        im = trim(Image.merge("RGBA", [Image.new("L", alpha.size, v) for v in col] + [alpha]))
    elif main_colour(im) is None and (y < 90 if mode == "dark" else y > 170):  # black on black, white on white
        im = Image.merge("RGBA", [Image.new("L", im.size, v) for v in neutral] + [im.getchannel("A") if mk is None else mk.resize(im.size)])
    fill = (np.asarray(im.getchannel("A")) / 255).mean()
    box = N * 0.92 * min(1.04, max(0.88, (0.70 / max(fill, 0.1)) ** 0.22))  # solid shapes a little smaller, thin ones a little larger
    return fit(softened(im), box)

def ink(raw, mk):
    """white mark on nothing; the shell tints it to the bar's ink"""
    a = trim(raw)
    m = mk if mk is not None else (silhouette(tile(raw)) if is_plate(a) or solid(a) else a.getchannel("A"))
    m = trim(Image.merge("RGBA", [Image.new("L", m.size, 255)] * 3 + [m]))
    return fit(m, N * 0.94)

solid = lambda im: (np.asarray(im.getchannel("A")) / 255).mean() > 0.7  # a filled shape says nothing as a silhouette

# ---- write ------------------------------------------------------------------------------------------------------
def render(app, icon, styles, modes=("dark", "light")):
    src = art(app, icon)
    if not src:
        return {}
    try:
        raw = load(src)
        hit = mark(app, icon)
        mk = hit and load(hit).getchannel("A")
        one = lambda s, m: ink(raw, mk) if s == "ink" else soft(raw, mk, m, app)
        return {(s, m): one(s, m) for s in styles for m in (("dark",) if s == "ink" else modes)}
    except (OSError, ValueError) as e:
        print(f"yot-logos: {app}: {e}", file=sys.stderr)
        return {}

CODE = hashlib.sha1(Path(__file__).read_bytes()).hexdigest()

def names(app, icon):
    """what a tray or a notification may call this app: id, icon, last part, first word"""
    last = app.removeprefix("webapp-").split(".")[-1].lower()
    return [icon, app, app.lower(), last, re.split(r"[^a-z0-9]+", last)[0]]

def build(style):
    """one folder; a file's name says what it was drawn from, so an app is only drawn when it is new or changed"""
    out, maps = STATE / "drawn", {k: {} for k in ("dark", "light", "ink")}
    out.mkdir(parents=True, exist_ok=True)
    styles, new, keep = (["ink"] if style == "off" else [style, "ink"]), 0, set()
    for app, icon in apps().items():
        src = art(app, icon)
        if not src:
            continue
        logo = mark(app, icon)
        tag = hashlib.sha1(repr((CODE, app, icon, str(src.resolve()), src.stat().st_mtime, src.stat().st_size, logo and hashlib.sha1(logo.read_bytes()).hexdigest())).encode()).hexdigest()[:12]
        want = {(s, m): out / f"{app}-{tag}-{s}-{m}.png".replace("/", "_") for s in styles for m in (("dark",) if s == "ink" else ("dark", "light"))}
        if not all(f.exists() for f in want.values()):
            new += 1
            for k, im in render(app, icon, styles).items():
                im.save(want[k])
        for (s, m), f in want.items():
            if f.exists():
                keep.add(f)
                for n in names(app, icon) if s == "ink" else [icon]:
                    maps["ink" if s == "ink" else m].setdefault(n, str(f))
    return out, keep, new, maps

def switch(style):
    STATE.mkdir(parents=True, exist_ok=True)
    out, keep, new, maps = build(style)
    text = json.dumps(maps, indent=0)
    if not (STATE / "map.json").exists() or (STATE / "map.json").read_text() != text:  # unchanged → the shell has nothing to reload
        tmp = STATE / "map.json.tmp"
        tmp.write_text(text)
        os.replace(tmp, STATE / "map.json")
    for d in STATE.iterdir():
        if d.is_dir() and d not in (out, STATE / "letters"):
            shutil.rmtree(d)
    for f in out.iterdir():
        if f not in keep:
            f.unlink()
    print(f"yot-logos: {style}, {len(maps['dark'])} icons, {new} drawn")

def sheet(path, want):
    found = apps()
    ids = [a for a in (want or found) if a in found]
    k, g = 96, 16
    ground = {"dark": (32, 32, 35), "light": (214, 215, 220)}
    im = Image.new("RGB", (g + len(ids) * (k + g), 4 * (k + 2 * g)), ground["dark"])
    for y, (s, m) in enumerate((s, m) for m in ground for s in ("soft", "ink")):
        im.paste(ground[m], (0, y * (k + 2 * g), im.width, (y + 1) * (k + 2 * g)))
        for x, a in enumerate(ids):
            r = render(a, found[a], [s], [m])
            if (s, m) in r:
                i = r[s, m].resize((k, k), Image.LANCZOS)
                im.paste(i, (g + x * (k + g), y * (k + 2 * g) + g), i)
    im.save(path)

# ---- one logo ---------------------------------------------------------------------------------------------------
def png(raw):
    """any picture → PNG of at most 512 px; ValueError / OSError if it is none"""
    if b"<svg" in raw[:2048].lower():
        return raster(512, data=raw)
    with Image.open(io.BytesIO(raw), formats=("PNG", "ICO", "JPEG", "WEBP", "GIF", "BMP")) as im:
        if max(im.size) > 4096:
            raise ValueError("too large")
        out, im = io.BytesIO(), im.convert("RGBA")
        im.thumbnail((512, 512))
        im.save(out, "PNG")
        return out.getvalue()

def letter(name):
    return (OURS / "letter.svg").read_text().replace("{letter}", name[0].upper()).encode()

def add(name, file):
    """our own logo: an SVG that is a bare shape stays as it is, anything else is cut out of its ground and traced"""
    MINE.mkdir(parents=True, exist_ok=True)
    app = name.removeprefix("webapp-")
    to = MINE / f"{NAMES.get(app) or plain(app.split('.')[-1])}.svg"
    im = load(file)
    if file.suffix == ".svg" and not solid(trim(im)):
        text = file.read_bytes()
    else:
        shape = ink(im, None).getchannel("A").resize((4 * N, 4 * N), Image.LANCZOS)
        with tempfile.TemporaryDirectory() as d:
            shape.point(lambda v: 0 if v > 127 else 255).convert("1").save(f"{d}/a.pbm")  # black = the logo
            subprocess.run(["potrace", "-s", "-t", "8", "-o", f"{d}/a.svg", f"{d}/a.pbm"], check=True)
            text = Path(d, "a.svg").read_bytes()
    to.write_bytes(text)
    return to

def find(name):
    known = apps()
    app = next((a for a in (name, f"webapp-{name}", *(k for k in known if plain(name) in plain(k))) if a in known), name)
    icon = known.get(app, "")
    hit = mark(app, icon)
    print(f"app        {app}" + ("" if app in known else "   (not installed)"))
    print(f"icon       {source(icon) if icon else 'none'}")
    if not hit:
        return print(f"one colour cut out of its icon: no logo called {', '.join(slugs(app, icon)) or 'that (GNOME apps bring their own)'}\n           yot-logos add {name} FILE")
    at = next((w for d, w in ((MINE, "yours"), (OURS, "ours"), (Path("/etc/yotland/tab-icons"), "Simple Icons")) if d in hit.parents), "the app's own")
    print(f"one colour {hit}   ({at}{', by names.json' if hit.stem in NAMES.values() and hit.stem not in (app, plain(app)) else ''})")

def main(argv):
    pick = STATE / "choice"  # only what someone chose, so a new default reaches everyone else
    saved = pick.read_text().strip() if pick.exists() and pick.read_text().strip() in STYLES else DEFAULT
    try:
        match argv:
            case []: switch(saved)
            case [style] if style in STYLES:
                switch(style)
                pick.write_text(style + "\n")
            case ["find", name]: find(name)
            case ["add", name, file]:
                print(add(name, Path(file)))
                switch(saved)
            case ["letter", name, *svg] if name and svg in ([], ["--svg"]): sys.stdout.buffer.write(letter(name) if svg else raster(512, data=letter(name)))
            case ["png", *file] if len(file) < 2: sys.stdout.buffer.write(png(Path(file[0]).read_bytes() if file else sys.stdin.buffer.read()))
            case ["sheet", out, *want]: sheet(out, want)
            case _: return print(__doc__, file=sys.stderr) or 2
    except (OSError, ValueError, SyntaxError, subprocess.SubprocessError) as e:  # SyntaxError: Pillow on a broken PNG
        return print(f"yot-logos: {e}", file=sys.stderr) or 1

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
