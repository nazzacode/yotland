"""tokens.py and hypr/design.lua must agree for any size. python3 tokens_test.py (needs lua)"""
import json, os, subprocess, sys, tempfile
from pathlib import Path
D = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(D / "design"))
import tokens as tk
KEYS = ("size", "text", "tab", "bar", "icon", "pad", "gap", "edge", "label", "dock", "lift", "rest", "radius")  # font below
lua = "local t=dofile(arg[1]);for _,k in ipairs({%s}) do print(string.format('%%.4f',t[k])) end" % ",".join(f"'{k}'" for k in KEYS)
with tempfile.TemporaryDirectory() as h:
    st = Path(h) / "yotland"; st.mkdir(); (Path(h) / "t.lua").write_text(lua)
    cases = [{}, *({"size": s / 100} for s in range(65, 170, 5)), {"tab": 24}, {"bar": 41}, *({"size": n} for n in tk.NOTCH), {"corner": 0}, {"corner": 14}, {"corner": 99}, {"size": 1.3, "tab": 22, "bar": 20}]
    for c in cases:
        (st / "size.json").write_text(json.dumps(c))
        got = subprocess.run(["lua", f"{h}/t.lua", str(D / "hypr/design.lua")], env={**os.environ, "HOME": h, "XDG_STATE_HOME": h, "YOTLAND_DIR": str(D)}, capture_output=True, text=True, check=True).stdout.split()
        want = [f"{tk.resolve(c=c)[k]:.4f}" for k in KEYS]
        assert got == want, (c, got, want)
    (st / "size.json").write_text('{"font": "Golos Text"}')
    lua_font = subprocess.run(["lua", "-e", f"print(dofile('{D}/hypr/design.lua').font)"], env={**os.environ, "HOME": h, "XDG_STATE_HOME": h, "YOTLAND_DIR": str(D)}, capture_output=True, text=True, check=True).stdout.strip()
    assert lua_font == "Golos Text" == tk.resolve(c={"font": "Golos Text"})["font"], lua_font
    steps = [tk.resolve(c={"size": round(n, 4)}) for n in tk.NOTCH]
    assert [tk.notch(s["size"]) for s in steps] == list(range(1, 10))
    for a, b in zip(steps, steps[1:]):  # every notch is seen, in the bar and in the dock, and neither runs ahead
        assert b["text"] == a["text"] + 1 and b["bar"] == a["bar"] + 2 and 2 <= b["dock"] - a["dock"] <= 4, (a, b)
        assert 1.27 < b["dock"] / b["bar"] < 1.36, b
    m = steps[4]
    assert (m["text"], m["label"], m["bar"], m["dock"], m["lift"]) == (17, 19, 32, 42, 11), m
    r = tk.resolve(c={"size": 1.6, "tab": 20})
    assert r["tab"] >= r["text"] + 5, r  # never cuts its text
for s, c in [(s / 100, c) for s in range(65, 170, 5) for c in (0, 3, 8, 20)]:  # menus: any size, any corner
    t = tk.resolve(c={"size": s, "corner": c})
    assert t["menuRow"] >= t["text"] + 5 and t["menuRow"] % 2 == 0 and t["menuLine"] % 2 == 1 and t["menuIcon"] <= t["menuRow"] - 6, t
    assert t["menuRow"] <= max(30 * t["size"], t["text"] + 7), t  # tighter than a panel's row
    css = tk.zen_menu(t)
    assert f"--zz-menu-row: {t['menuRow']}px" in css and f"--zz-menu-corner: {max(0, c - t['menuEdge'])}px" in css, css
m = tk.resolve(c={})
assert [m[k] for k in ("menuRow", "menuEdge", "menuPad", "menuIcon", "menuGap", "menuLine", "menuWide")] == [26, 4, 8, 16, 6, 7, 180], m
print(f"tokens: {len(cases)} sizes agree")
