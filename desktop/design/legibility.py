"""Glass legibility: the clearest glass whose text still reads, for any glass level L. Spec: SPEC.md § Legibility.

  seen backdrop   E = c + (1-a)·B         B = blurred wallpaper (grey level), a = tint alpha, c = light the tint adds
  legible         APCA Lc(text, E) ≥ target at the backdrop's worst end (dark text: darkest B; light text: brightest)
  target          role base at L=.5 (body 75, label 60 = APCA levels), ±15 at L=0|1  → the glass slider moves legibility
  clearest glass  least a that passes: a = (E* - B)/(T - B), T = tint (frost light / smoke dark)
  envelope        B ∈ [lo, hi] from your wallpapers through Hyprland's blur → backdrop.json (calibrate: `legibility.py walls`)

Renderers differ in c: sRGB blend (Hyprland, Firefox/Zen) c = a·T. ghostty `alpha-blending = linear-corrected`
premultiplies in linear light → c = enc(a·lin(T)) ≈ 1.8× brighter for light tints (measured 2026-10-09: #e4e4e8@.34 added
141, not 78) → paint() gives the colour to request so the seen tint is T."""
import json, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROLE = {"body": 75, "label": 60}  # APCA Lc at L = 0.5
TINT = {"light": "#f8f8fa", "dark": "#1c1c1e"}  # frost ≈ apple.com nav rgba(250,250,252) / WinUI acrylic #fcfcfc (grey #ececee read as a slab, 2026-10-14) / smoke = DMS sc, so bar, popups, terminal, sidebar and pages share one grey (was #1e1e1e | #16161a | #26262c)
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

def target(role, L):
    return ROLE[role] + 30 * (L - 0.5)

def threshold(text, Lc, mode):
    """grey level E* where text just reaches Lc: dark text needs E ≥ E*, light text E ≤ E*."""
    lo, hi = 0.0, 255.0
    for _ in range(40):
        m = (lo + hi) / 2
        ok = lc(text, (m,) * 3) >= Lc
        lo, hi = (lo, m) if ok == (mode == "light") else (m, hi)
    return (lo + hi) / 2

def envelope():
    return json.loads((HERE / "backdrop.json").read_text())["bounds"]

def solve(mode, role, L, text=None):
    """→ {alpha, tint, seen: [E at backdrop lo, hi], lc_worst}. mode light = dark text on frost, dark = light text on smoke."""
    text = hexrgb(text or TEXT[mode])
    T = hexrgb(TINT[mode])[1]
    B = envelope()["lo" if mode == "light" else "hi"]
    E = threshold(text, target(role, L), mode)
    a = min(1.0, max(0.0, (E - B) / (T - B)))
    seen = lambda b: a * T + (1 - a) * b
    lo, hi = envelope()["lo"], envelope()["hi"]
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

def tiers(mode, L):
    """→ {window, sidebar, content, popover}: total alpha of TINT[mode] over the blurred wallpaper. Ordered thin → thick."""
    need = {t: max(solve(mode, role, L, text[mode])["alpha"] for role, text in c) for t, c in CONSUMERS.items()}
    side = need["sidebar"]
    content = max(side, need["content"])
    out = {"window": 0.6 * side, "sidebar": side, "content": content, "popover": max(POPOVER_MIN, content + 0.4 * (1 - content))}
    return {k: round(v, 3) for k, v in out.items()}

def over(total, under):
    """alpha to request on top of a layer that already has alpha `under`, so that both together = total"""
    return max(0.0, 1 - (1 - total) / (1 - under)) if under < 1 else 0.0

def paint(tint, a, linear=False):
    """colour to request so the compositor adds a·tint. linear: renderer premultiplies in linear light (ghostty)."""
    if not linear: return tint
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
