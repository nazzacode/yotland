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
# the line, 9 positions from solid light to solid dark: nothing on it goes under HOLD, on any measured wallpaper
walls = [None, *g.json.loads((g.HERE / "backdrop.json").read_text())["walls"]]
for i in range(9):
    mode, L = "light" if i < 4 else "dark", abs(i - 4) / 4
    p = g.popup(mode, L)
    assert p["lc"][0] >= g.HOLD - 0.1 and p["lc"][1] >= g.SOFT - 0.1, (mode, L, p)
    for w in walls:
        env = g.envelope(w); t = g.tiers(mode, L, env); T = g.hexrgb(g.TINT[mode])[1]; b = env["lo" if mode == "light" else "hi"]
        for tier, texts in g.CONSUMERS.items():
            got = min(g.lc(g.hexrgb(c[mode]), (T * t[tier] + b * (1 - t[tier]),) * 3) for _, c in texts)
            assert got >= g.HOLD - 0.2, (mode, L, w, tier, got)
for mode in ("light", "dark"):
    for tier in ("sidebar", "content"): assert g.tiers(mode, 1)[tier] >= g.SOLID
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
