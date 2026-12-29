"""Pills, popups and windows stay readable at every glass level, and hypr/glass.lua uses the solved numbers. python3 legibility_test.py"""
import re, sys
from pathlib import Path
D = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(D / "design"))
import legibility as g
FLOOR = {"dark": (60, 45), "light": (45, 35)}  # label, idle number, worst wallpaper. Light: see SPEC.md § Legibility
for mode, floor in FLOOR.items():
    for L in (0, 0.18, 0.5, 0.75, 1):
        got = g.pill_lc(mode, L)
        print(mode, L, got)
        assert all(a >= b for a, b in zip(got, floor)), (mode, L, got)
# the line, 9 positions from solid light to solid dark: clear is clear, and from .75 on nothing goes under HOLD, on any measured wallpaper
walls = [None, *g.json.loads((g.HERE / "backdrop.json").read_text())["walls"]]
for i in range(9):
    mode, L = "light" if i < 4 else "dark", abs(i - 4) / 4
    p = g.popup(mode, L); floor = L >= 0.75
    assert L < 0.25 or p["lc"][0] >= g.HOLD - 0.1 and p["lc"][1] >= g.SOFT - 0.1, (mode, L, p)
    for w in walls:
        env = g.envelope(w); t = g.tiers(mode, L, env); T = g.hexrgb(g.TINT[mode])[1]; b = env["lo" if mode == "light" else "hi"]
        if L == 0: assert t["window"] == t["sidebar"] == t["content"] == g.files(mode, 0, env) == 0, (mode, w, t)
        if not floor: continue
        for tier, texts in g.CONSUMERS.items():
            got = min(g.lc(g.hexrgb(c[mode]), (T * t[tier] + b * (1 - t[tier]),) * 3) for _, c in texts)
            assert got >= g.HOLD - 0.2, (mode, L, w, tier, got)
for mode in ("light", "dark"):
    for tier in ("sidebar", "content"): assert g.tiers(mode, 1)[tier] >= g.SOLID
    for w in walls:  # further along is never clearer, and no step is a jump
        line = [g.tiers(mode, i / 40, g.envelope(w))["content"] for i in range(41)]
        assert all(0 <= b - a < 0.11 for a, b in zip(line, line[1:])), (mode, w, line)
lua = (D / "hypr/glass.lua").read_text()
for name, want in (("pill", g.PILL), ("popup", g.POPUP)):
    block = re.search(rf"^  local {name} = \{{\n(.*?)^  \}}", lua, re.M | re.S)[1]
    for mode, p in want.items():
        line = re.search(rf"^    {mode}\s+= (\{{ tint = .*)$", block, re.M)[1]
        for k in ("tint", "dim", "boost"):
            m = re.search(rf"\b{k} = (?:seg\(([^)]*)\)|([\d.]+))", line)
            have = tuple(float(x) for x in m[1].split(",")) if m[1] else (float(m[2]),) * 3
            assert have == tuple(map(float, p[k])), (name, mode, k, have, p[k])
    for mode in want: assert name == "pill" or f"brightness = {want[mode]['brightness']}" in lua
# a notification: title and the line under it (.78 of the ink) read over every grey, also where no glass lies below; the patch has the same number
patch = (D.parent / "pkgs/patches/dms-notes.patch").read_text()
assert f"ground: Math.max({g.NOTE}, Theme.popupGlass)" in patch
for mode in ("light", "dark"):
    ink = g.hexrgb(g.POPUP_INK[mode][0])
    for L in (0, 0.5, 1):
        E = [g.popup_seen(mode, L, g.NOTE, b, glass) for b in range(256) for glass in (True, False)]
        assert min(g.wcag([a * i + (1 - a) * e for i in ink], (e,) * 3) for e in E for a in (1, 0.78)) >= 4.5, (mode, L)
