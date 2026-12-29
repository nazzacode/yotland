"""Glass legibility: the clearest glass whose text still reads, for any glass level L. Spec: SPEC.md § Legibility.

  seen backdrop   E = c + (1-a)·B         B = blurred wallpaper (grey level), a = tint alpha, c = light the tint adds
  legible         APCA Lc(text, E) ≥ target at the backdrop's worst end (dark text: darkest B; light text: brightest)
  target          role base at L=.5 (body 75, label 60 = APCA levels), ±15 at L=0|1  → the glass slider moves legibility
  clearest glass  least a that passes: a = (E* - B)/(T - B), T = tint (frost light / smoke dark)
  envelope        B ∈ [lo, hi] from your wallpapers through Hyprland's blur → backdrop.json (calibrate: `legibility.py walls`)

Renderers differ in c: sRGB blend (Hyprland, Firefox/Zen) c = a·T. ghostty `alpha-blending = linear-corrected`
premultiplies in linear light → c = enc(a·lin(T)) ≈ 1.8× brighter for light tints (measured: #e4e4e8@.34 added
141, not 78) → paint() gives the colour to request so the seen tint is T."""
import json, sys
from functools import lru_cache
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROLE = {"body": 75, "label": 60}  # APCA Lc at L = 0.5
TINT = {"light": "#f8f8fa", "dark": "#1c1c1e"}  # frost ≈ apple.com nav rgba(250,250,252) / WinUI acrylic #fcfcfc (grey #ececee read as a slab) / smoke = DMS sc, so bar, popups, terminal, sidebar and pages share one grey (was #1e1e1e | #16161a | #26262c)
TEXT = {"light": "#111113", "dark": "#e4e4e4"}  # default text the targets are solved for

hexrgb = lambda h: tuple(int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
rgbhex = lambda c: "#%02x%02x%02x" % tuple(max(0, min(255, round(v))) for v in c)
lin = lambda v: (v / 255) ** 2.2  # sRGB ≈ γ2.2 (what ghostty's linear blend inverts)
enc = lambda v: 255 * max(0.0, v) ** (1 / 2.2)

def Y(rgb):  # APCA screen luminance + soft black clamp
    y = sum(k * (v / 255) ** 2.4 for k, v in zip((0.2126729, 0.7151522, 0.0721750), rgb))
    return y + (0.022 - y) ** 1.414 if y < 0.022 else y

def lc(text, bg):  # |APCA-W3 0.0.98G Lc|
    yt, yb = Y(text), Y(bg)
    s = 1.14 * (yb ** 0.56 - yt ** 0.57) if yb > yt else 1.14 * (yt ** 0.62 - yb ** 0.65)
    return max(0.0, s - 0.027) * 100 if s >= 0.1 else 0.0

HOLD = 60  # APCA Lc no text goes under on tinted glass. Under the middle of the slider you decide, not the text: clear = no tint at all (2026-12-28)

def held(L):
    """how much of a floor counts: none up to the default, all of it from .75 on"""
    return max(0.0, min(1.0, (L - 0.5) / 0.25))

def target(role, L):
    return max(HOLD, ROLE[role] + 30 * (L - 0.5))

@lru_cache(None)
def threshold(text, Lc, mode):
    """grey level E* where text just reaches Lc: dark text needs E ≥ E*, light text E ≤ E*."""
    lo, hi = 0.0, 255.0
    for _ in range(40):
        m = (lo + hi) / 2
        ok = lc(text, (m,) * 3) >= Lc
        lo, hi = (lo, m) if ok == (mode == "light") else (m, hi)
    return (lo + hi) / 2

TAILS = 12  # greys: a wallpaper's range is its middle 90 %, a little of it is darker or brighter

@lru_cache(None)
def envelope(picture=None):
    """{lo, hi}: grey behind the glass. picture = wallpaper name: its own range if measured, else the range over all of them"""
    d = json.loads((HERE / "backdrop.json").read_text())
    w = d["walls"].get(Path(picture).stem) if picture else None
    return {"lo": max(0, w[0] - TAILS), "hi": min(255, w[2] + TAILS)} if w else d["bounds"]

def solve(mode, role, L, text=None, env=None):
    """→ {alpha, tint, seen: [E at backdrop lo, hi], lc_worst}. mode light = dark text on frost, dark = light text on smoke."""
    text = hexrgb(text or TEXT[mode])
    T = hexrgb(TINT[mode])[1]
    env = env or envelope()
    B = env["lo" if mode == "light" else "hi"]
    E = threshold(text, target(role, L), mode)
    a = min(1.0, max(0.0, (E - B) / (T - B)))
    seen = lambda b: a * T + (1 - a) * b
    lo, hi = env["lo"], env["hi"]
    return {"alpha": round(a, 3), "tint": TINT[mode], "seen": [round(seen(lo)), round(seen(hi))],
            "lc_worst": round(lc(text, (seen(B),) * 3), 1), "target": round(target(role, L), 1)}

# ---- tiers: one number per role, for every surface on the screen ----------------------------------------------------
#   sidebar   bar pills, dock, Zen sidebar, page sidebars + top bars      short labels
#   content   terminal, page content                                     body text + small secondary labels
#   popover   DMS popups, page menus + dialogs                           body text over another surface, not over blur alone
#   window    bare backdrop between panes                                no text → no floor, only a hint of the tint
# Same tier → same tint and same total alpha, whoever draws it. A tier is solved for the neediest text any consumer puts on it.
CONSUMERS = {"sidebar": [("label", {"light": "#1c1c1e", "dark": "#f2f2f5"})],                             # Zen + glass.css --g-fg
             "content": [("body", TEXT), ("body", {"light": "#1c1c1e", "dark": "#f2f2f5"}),              # ghostty · --g-fg
                         ("label", {"light": "#333338", "dark": "#dfdfe3"})]}                            # --g-fg-2
POPOVER_MIN = 0.8  # below this the surface underneath reads through a menu's labels (glasslab LAYER_ALPHA)

SOLID = 0.96  # alpha at L = 1
seg = lambda a, m, b, L: a + (m - a) * 2 * L if L < 0.5 else m + (b - m) * (2 * L - 1)  # a | m @ 0.5 | b

MIDDLE = {"light": {"sidebar": 0.46, "content": 0.56}, "dark": {"sidebar": 0.42, "content": 0.60}}  # tint at .5: more hides the picture

def strength(need, L, half):
    """the line: nothing at clear, `half` at .5, SOLID at 1; the same on every picture, so the slider always does something. need(L) = least alpha that reads"""
    a = seg(0, half, SOLID, L)
    return a + max(0.0, need(L) - a) * held(L)

def tiers(mode, L, env=None):
    """→ {window, sidebar, content, popover}: total alpha of TINT[mode] over the blurred wallpaper. Ordered thin → thick.
    env = envelope(picture): a picture that lets the text read needs less"""
    need = lambda c: lambda l, e=env: max(solve(mode, role, l, text[mode], e)["alpha"] for role, text in c)
    side = strength(need(CONSUMERS["sidebar"]), L, MIDDLE[mode]["sidebar"])
    content = max(side, strength(need(CONSUMERS["content"]), L, MIDDLE[mode]["content"]))
    out = {"window": 0.6 * side, "sidebar": side, "content": content, "popover": max(seg(0.35, POPOVER_MIN, POPOVER_MIN, L), content + 0.4 * (1 - content))}
    return {k: round(v, 3) for k, v in out.items()}

# ---- Files (Nautilus): small text, also on a selected row ---------------------------------------------------------
# files/glass.py paints this alpha under Hyprland's blur. The content tier; on tinted glass never under WCAG 4.5:1.
FILES_INK = {"light": "#333338", "dark": "#dfdfe3"}  # the weaker of its two text colours
FILES_PICK = 0.13  # a selected, hovered row: this much of the text colour laid over the glass

def wcag(a, b):
    """WCAG 2 contrast of two sRGB colours"""
    y = lambda c: sum(k * (v / 255 / 12.92 if v <= 10.31 else ((v / 255 + 0.055) / 1.055) ** 2.4) for k, v in zip((0.2126, 0.7152, 0.0722), c))
    hi, lo = sorted((y(a), y(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)

def files_worst(mode, a, env):
    """contrast of the weaker text on a picked row over the hardest grey of the envelope"""
    ink, T = hexrgb(FILES_INK[mode]), hexrgb(TINT[mode])
    B = env["lo" if mode == "light" else "hi"]
    seen = [(1 - FILES_PICK) * (a * t + (1 - a) * B) + FILES_PICK * i for t, i in zip(T, ink)]
    return wcag(ink, seen)

def files(mode, L, env=None):
    env = env or envelope()
    need = next((i / 200 for i in range(201) if files_worst(mode, i / 200, env) >= 4.5), 1.0)
    a = tiers(mode, L, env)["content"]
    return round(a + max(0.0, need - a) * held(L), 3)

# ---- bar pills + dock: see-through first ---------------------------------------------------------------------------
# A tint alone needs ~.5 to keep white numbers over a bright sky, and then it is a slab. hyprglass can instead dim only the bright
# parts of the backdrop (dark mode) or lift only the dark ones (light mode): same contrast with half the tint, and the picture stays.
# hypr/glass.lua › pill holds the same numbers for dim / boost / tint; tests/legibility_test.py compares them.
PILL = {"dark": {"fill": (0.25, 0.25, 0.45), "tint": (0.0, 0.05, 0.2), "dim": (0.35, 0.35, 0.3), "boost": (0, 0, 0)},
        "light": {"fill": (0.25, 0.3, 0.45), "tint": (0.1, 0.18, 0.36), "dim": (0, 0, 0), "boost": (0.8, 0.8, 0.6)}}
PILL_INK = {"dark": ("#f2f2f5", 0.8), "light": ("#1d1d1f", 0.75)}  # ink, strength of a workspace number that is not the open one

def pill(mode, L):
    return {k: seg(*v, L) for k, v in PILL[mode].items()}

def pill_seen(mode, L, B):
    """grey seen in a pill over a blurred wallpaper of grey B: hyprglass 0.8.1's fragment shader, then DMS's fill"""
    p, l, T = pill(mode, L), B / 255, hexrgb(TINT[mode])[1]
    x = max(0.0, min(1.0, (l - 0.25) / 0.3))
    c = x * x * (3 - 2 * x)
    v = min(255, 255 * (l * (1 - p["dim"] * c) + p["boost"] * (1 - c) * 0.5))
    return (v * (1 - p["tint"]) + T * p["tint"]) * (1 - p["fill"]) + T * p["fill"]

def pill_lc(mode, L):
    """→ (label, idle number): worst APCA over every wallpaper in the envelope"""
    ink, idle = hexrgb(PILL_INK[mode][0]), PILL_INK[mode][1]
    e = envelope()
    E = [pill_seen(mode, L, b) for b in range(int(e["lo"]), int(e["hi"]) + 1)]
    return tuple(round(min(lc([a * i + (1 - a) * x for i in ink], (x,) * 3) for x in E), 1) for a in (1, idle))

# ---- desktop popups: clear in the middle ---------------------------------------------------------------------------
# A popup lies over anything, a white page or a black one, so it is solved for every grey 0..255, not for the wallpaper. hyprglass
# darkens what is bright (dark mode) or lifts what is dark (light mode) under it. hypr/glass.lua › popup holds the same numbers.
POPUP = {"dark": {"tint": (0.0, 0.25, 0.35), "dim": (0.6, 0.5, 0.4), "boost": (0, 0, 0), "brightness": 0.8},
         "light": {"tint": (0.0, 0.375, 0.55), "dim": (0, 0, 0), "boost": (0.8, 0, 0), "brightness": 1.05}}
POPUP_INK = {"dark": ("#d4d6db", "#a1a1a6", "#1c1c1e"), "light": ("#1d1d1f", "#6e6e73", "#f2f2f7")}  # text, second text, fill: dms/yotland-theme.json
NOTE = 0.84  # least fill of a notification, at every glass level: it comes unasked, over anything. pkgs/patches/dms-notes.patch › ground
POPUP_LEAST, SOFT = 0.12, 45  # glass.lua drops the glass under .1 (soft shadows) · Lc of the second text

def popup_seen(mode, L, fill, B, glass=True):
    """grey seen in a popup over a blurred grey B: hyprglass's shader (if it is there), then DMS's fill"""
    T, v = hexrgb(POPUP_INK[mode][2])[1], B
    if glass:
        p, l = {k: seg(*x, L) if isinstance(x, tuple) else x for k, x in POPUP[mode].items()}, B / 255
        x = max(0.0, min(1.0, (l - 0.25) / 0.3))
        c = x * x * (3 - 2 * x)
        v = 255 * min(1.0, l * p["brightness"] * (1 - p["dim"] * c) + p["boost"] * (1 - c) * 0.5)
        v = v * (1 - p["tint"]) + T * p["tint"]
    return v * (1 - fill) + T * fill

def popup(mode, L, glass=True):
    """→ {fill: alpha DMS paints, soft: how far the second text moves towards the first, lc: (text, second text) at worst}"""
    ink, soft, T = (hexrgb(c) for c in POPUP_INK[mode])
    v = (max if mode == "dark" else min)(popup_seen(mode, L, 0, b, glass) for b in range(0, 256, 3))  # the grey that is hardest on the text
    line = over(seg(0, tiers(mode, 0.5)["popover"], SOLID, L), seg(*POPUP[mode]["tint"], L) if glass else 0)
    fill = min(1.0, max(POPUP_LEAST, line, (threshold(ink, HOLD, mode) - v) / (T[1] - v) * min(1.0, 4 * L)) + 0.0005)
    E = (v * (1 - fill) + T[1] * fill,) * 3
    mix = lambda s: [a + (b - a) * s for a, b in zip(soft, ink)]
    s = next((i / 20 for i in range(20) if lc(mix(i / 20), E) >= SOFT), 1.0)
    return {"fill": round(fill, 3), "soft": s, "lc": (round(lc(ink, E), 1), round(lc(mix(s), E), 1))}

def over(total, under):
    """alpha to request on top of a layer that already has alpha `under`, so that both together = total"""
    return max(0.0, 1 - (1 - total) / (1 - under)) if under < 1 else 0.0

def paint(tint, a, linear=False):
    """colour to request so the compositor adds a·tint. linear: renderer premultiplies in linear light (ghostty)."""
    if not linear or a <= 0: return tint
    return rgbhex(enc(lin(a * v) / a) for v in hexrgb(tint))  # enc(a·lin(P)) = a·T  →  P = enc(lin(a·T)/a)

def calibrate(paths, quota_drop=("night", "southern-lights", "earth-iss")):
    """walls: wallpaper frames → blurred like Hyprland (≈36 px @4K) → p5/p50/p95 grey levels → backdrop.json.
    lo = darkest p5 of day clips (night clips are dark-mode wallpapers by nature; light mode on them = frost by design)."""
    import numpy as np
    from PIL import Image, ImageFilter
    walls = {}
    for p in map(Path, paths):
        im = Image.open(p).convert("RGB").resize((960, 540)).filter(ImageFilter.GaussianBlur(9))
        x = (np.asarray(im, float)[::2, ::2] / 255) ** 2.4 @ np.array([0.2126729, 0.7151522, 0.0721750])
        walls[p.stem] = [round(float(np.percentile(255 * x ** (1 / 2.4), q)), 1) for q in (5, 50, 95)]
    day = [v for k, v in walls.items() if not any(s in k for s in quota_drop)]
    out = {"bounds": {"lo": min(v[0] for v in day), "hi": max(v[2] for v in walls.values())},
           "night": [k for k in walls if any(s in k for s in quota_drop)], "walls": walls}
    (HERE / "backdrop.json").write_text(json.dumps(out, indent=1) + "\n")
    return out["bounds"]

if __name__ == "__main__":
    if sys.argv[1:2] == ["walls"]:
        print(calibrate(sys.argv[2:])); sys.exit()
    for mode in ("light", "dark"):
        print(mode, "tiers", *(f"L={L}: {tiers(mode, L)}" for L in (0, 0.18, 0.5, 1)), sep="\n  ")
        for role in ROLE:
            print(mode, role, *(f"L={L}: {solve(mode, role, L)}" for L in (0, 0.5, 1)), sep="\n  ")
