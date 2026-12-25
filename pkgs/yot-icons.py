"""One canvas, one optical size, one corner for every app icon in the dock and launcher.
  yot-icons [colour|tint|glass|off]   switch style (no argument: rebuild the current one, e.g. after installing an app)
  yot-icons sheet out.png [app-id …]  contact sheet: a row per style
Reads the .desktop files on this machine, writes ~/.local/state/yotland/icons/; nothing is redistributed.
DMS looks an app's Icon= up in map.json first (pkgs/patches/dms-icons.patch), so originals and icon themes stay as they are."""
import configparser, hashlib, io, json, os, re, shutil, subprocess, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw

STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "yotland/icons"
MARKS = [Path(__file__).resolve().parent / "tab-icons", Path("/etc/yotland/root/hypr/tab-icons"), Path("/etc/yotland/tab-icons")]
STYLES, DEFAULT = ("colour", "tint", "glass"), "glass"
N = 256                # canvas
TILE = 232             # tile side: 12px of air, so tiles match glyph height next to text
RADIUS = 0.23          # corner / tile side
GLYPH = 0.64           # a free-standing logo's box / tile side
GRAPHITE, PAPER = (44, 44, 48), (240, 240, 243)
ZOOM = {"com.mitchellh.ghostty": 1.17}  # art with a drawn bezel: crop it away
LOOSE = {"com.notion.app.desktop.notion"}  # nearly square, but a drawing, not a tile
RAMP = {"dark": ("#1f2937", "#5d7fa8", "#e6eef8"), "light": ("#2f4a6b", "#7d9fc6", "#f4f8fd")}  # tint: theme primary, dark → light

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

def load(path, px=512):
    if path.suffix == ".svg":
        r = subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), "-a", str(path)], capture_output=True)
        if r.returncode:
            raise OSError(r.stderr.decode()[:120])
        return Image.open(io.BytesIO(r.stdout)).convert("RGBA")
    return Image.open(path).convert("RGBA")

def mark(app, icon):
    """one-ink logo: the app's own -symbolic icon, else the tab logos (Simple Icons, CC0) by app id / icon name."""
    own = None if "/" in icon else next((f for d in data_dirs() for th in ("hicolor", "Adwaita") for f in d.glob(f"icons/{th}/symbolic/*/{icon}-symbolic.svg")), None)
    words = [app, icon if "/" not in icon else "", app.removeprefix("webapp-")]
    alias = {"google-calendar": "googlecalendar", "google-maps": "googlemaps", "google-translate": "googletranslate", "gemini": "googlegemini",
             "chatgpt": "openai", "reader": "readwise-reader", "code": "vscode", "icloud-mail": "icloud", "nixos-search": "nixos",
             "substack-dashboard": "substack", "substack-reader": "substack", "pocket-casts": "pocketcasts", "app.zen_browser.zen": "zenbrowser"}
    slugs = [s for w in words if w for s in (alias.get(w), w, w.lower().split(".")[-1], w.lower().split(".")[-1].replace("-", "")) if s]
    if app.startswith("org.gnome"):
        slugs = []  # "Maps", "Music" would hit other brands
    hit = own or next((f for s in slugs for d in MARKS for f in (d / f"{s}.svg", d / "icons" / f"{s}.svg") if f.exists()), None)
    return hit and load(hit).getchannel("A")

# ---- shape ------------------------------------------------------------------------------------------------------
def tile_mask(n=N):
    k = 4
    m = Image.new("L", (n * k, n * k), 0)
    a = (N - TILE) / 2 * k
    ImageDraw.Draw(m).rounded_rectangle((a, a, n * k - a - 1, n * k - a - 1), TILE * RADIUS * k, fill=255)
    return m.resize((n, n), Image.LANCZOS)

def trim(im):
    box = im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()  # > 40: ignore soft shadows
    return im.crop(box) if box else im

def is_plate(im):
    """the logo is already a tile: near-square and its box is ~full (a disc fills 79%)."""
    w, h = im.size
    solid = (np.asarray(im.getchannel("A")) > 200).mean()
    return 0.88 < w / h < 1.14 and solid > 0.86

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

def tile(im, app="", mode="dark"):
    """→ opaque square art in its own colours; the mask cuts the corner."""
    im = trim(im)
    if app not in LOOSE and is_plate(im):
        base = Image.new("RGBA", (N, N), (*edge(im), 255))
        base.alpha_composite(fit(crop(im, ZOOM.get(app, 1)), TILE * 1.02))
        return base
    a = np.asarray(im).astype(float)
    y = np.average(lum(a), weights=a[..., 3] + 1e-6)
    base = Image.new("RGBA", (N, N), (*(PAPER if y < (95 if mode == "dark" else 190) else GRAPHITE), 255))
    base.alpha_composite(fit(im, optical(im)))
    return base

def cut(im, mask):
    im = im.copy()
    im.putalpha(ImageChops.multiply(im.getchannel("A"), mask))
    return im

def rim(im, alpha=26):
    """1px inner highlight so dark tiles keep an edge on a dark dock."""
    k, a = 4, (N - TILE) / 2
    o = Image.new("L", (N * k, N * k), 0)
    ImageDraw.Draw(o).rounded_rectangle((a * k, a * k, (N - a) * k - 1, (N - a) * k - 1), TILE * RADIUS * k, outline=alpha, width=2 * k)
    im.alpha_composite(Image.merge("RGBA", [Image.new("L", (N, N), 255)] * 3 + [o.resize((N, N), Image.LANCZOS)]))
    return im

# ---- styles: (art, mark or None, mode) → icon --------------------------------------------------------------------
def colour(art, _mark, _mode):
    return rim(cut(art, tile_mask()))

def tint(art, _mark, mode):
    y = lum(np.asarray(art).astype(float))
    lo, hi = np.percentile(y, (2, 98))
    t = np.clip((y - lo) / max(hi - lo, 40), 0, 1)
    ramp = np.array([rgb(h) for h in RAMP[mode]], float)
    px = np.stack([np.interp(t, (0, 0.5, 1), ramp[:, c]) for c in range(3)], -1)
    return rim(cut(Image.fromarray(px.astype("uint8"), "RGB").convert("RGBA"), tile_mask()))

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

INK = {"dark": (242, 242, 245), "light": (29, 29, 31)}
inked = lambda alpha, mode: Image.merge("RGBA", [Image.new("L", (N, N), c) for c in INK[mode]] + [alpha])

def bare(art, mk, mode):
    """glass logo without its tile, for the dock: the pill is already the glass. Fills the canvas; N = 22px of a 28px icon."""
    m = mk if mk is not None else silhouette(art)
    m = trim(Image.merge("RGBA", [m] * 4))
    return inked(fit(m, optical(m) / (TILE * GLYPH) * N * 0.75).getchannel("A"), mode)

def glass(art, mk, mode):
    plate = (255, 255, 255, 34 if mode == "dark" else 120)
    if mk is not None:
        m = Image.merge("RGBA", [mk] * 4)
        m = trim(m)
        mk = fit(m, optical(m) * 0.9).getchannel("A")
    out = cut(Image.new("RGBA", (N, N), plate), tile_mask())
    out.alpha_composite(inked(mk if mk is not None else silhouette(art), mode))
    return rim(out, 70)

DRAW = {"colour": colour, "tint": tint, "glass": glass, "bare": bare}

# ---- write ------------------------------------------------------------------------------------------------------
def render(app, icon, styles, modes=("dark", "light")):
    src = source(icon)
    if not src:
        return {}
    try:
        raw = load(src)
        mk = mark(app, icon) if {"glass", "bare"} & set(styles) else None
        return {(s, m): DRAW[s](tile(raw, app, m if s == "colour" else "dark"), mk, m) for s in styles for m in modes}
    except (OSError, ValueError) as e:
        print(f"yot-icons: {app}: {e}", file=sys.stderr)
        return {}

def build(style):
    found = apps()
    stamp = hashlib.sha1(repr((style, sorted(found.items()), Path(__file__).read_bytes())).encode()).hexdigest()[:10]
    out, maps = STATE / f"{style}-{stamp}", {k: {} for k in ("dark", "light", "dock-dark", "dock-light")}
    out.mkdir(parents=True, exist_ok=True)
    for app, icon in found.items():
        for (s, mode), im in render(app, icon, [style, "bare"] if style == "glass" else [style]).items():
            key = f"dock-{mode}" if s == "bare" else mode  # dock-*: only glass; the dock falls back to dark / light
            f = out / f"{app}-{key}.png"
            im.save(f)
            maps[key][icon] = str(f)
    return out, maps

def switch(style):
    STATE.mkdir(parents=True, exist_ok=True)
    out, maps = (None, {"dark": {}, "light": {}}) if style == "off" else build(style)
    tmp = STATE / "map.json.tmp"
    tmp.write_text(json.dumps(maps, indent=0))
    os.replace(tmp, STATE / "map.json")
    (STATE / "style").write_text(style + "\n")
    for d in STATE.iterdir():
        if d.is_dir() and d != out:
            shutil.rmtree(d)
    print(f"yot-icons: {style}, {len(maps['dark'])} icons")

def sheet(path, want):
    found = apps()
    ids = [a for a in (want or found) if a in found]
    k, g = 96, 16
    ground = {"dark": (32, 32, 35), "light": (214, 215, 220)}
    im = Image.new("RGB", (g + len(ids) * (k + g), 6 * (k + 2 * g)), ground["dark"])
    for y, (s, m) in enumerate((s, m) for m in ground for s in STYLES):
        im.paste(ground[m], (0, y * (k + 2 * g), im.width, (y + 1) * (k + 2 * g)))
        for x, a in enumerate(ids):
            r = render(a, found[a], [s], [m])
            if r:
                i = r[s, m].resize((k, k), Image.LANCZOS)
                im.paste(i, (g + x * (k + g), y * (k + 2 * g) + g), i)
    im.save(path)

def main(argv):
    if argv[:1] == ["sheet"] and len(argv) > 1:
        return sheet(argv[1], argv[2:])
    saved = (STATE / "style").read_text().strip() if (STATE / "style").exists() else DEFAULT
    style = argv[0] if argv else saved
    if len(argv) > 1 or style not in (*STYLES, "off"):
        return print(__doc__, file=sys.stderr) or 2
    switch(style)

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
