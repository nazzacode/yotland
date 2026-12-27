"""qml/outlines.js: windows on a screen → rectangles in the bar. python3 outlines_test.py (needs node)"""
import json, subprocess
from pathlib import Path
JS = (Path(__file__).resolve().parents[1] / "qml/outlines.js").read_text().replace(".pragma library", "")
def js(expr): return json.loads(subprocess.run(["node", "-e", f"{JS}\nconsole.log(JSON.stringify({expr}))"], capture_output=True, text=True, check=True).stdout)
def win(a, ws, at, size, **k): return {"address": a, "workspace": {"id": ws}, "at": at, "size": size, "mapped": True, "floating": False, "grouped": [], "fullscreen": 0, **k}
def places(wins, ws, m): return js(f"places({json.dumps(wins)}, {ws}, area({json.dumps(m)}))")
def pixels(p, *a): return js(f"pixels({json.dumps(p)}, {', '.join(map(str, a))})")
def close(p, *want): return all(abs(p[k] - v) < 0.012 for k, v in zip("xywh", want))

BIG = {"x": 0, "y": 0, "width": 3840, "height": 2160, "scale": 1.25, "transform": 0, "reserved": [0, 36, 0, 0]}
LAP = {**BIG, "width": 2560, "height": 1600, "scale": 1.6}
assert js(f"area({json.dumps(BIG)})") == {"x": 0, "y": 36, "w": 3072, "h": 1692}
assert js(f"area({json.dumps(LAP)})") == {"x": 0, "y": 36, "w": 1600, "h": 964}

# a real desktop: two tabs left, a browser right (its top a tab strip higher), a scratchpad, another workspace
left, right = ([173, 217], [850, 1331]), ([1197, 180], [1702, 1368])
real = [win("0x1", 11, *left, grouped=["0x1", "0x2"]), win("0x3", 12, [143, 143], [2786, 1442], grouped=["0x3"]),
        win("0x2", 11, *left, grouped=["0x1", "0x2"]), win("0x4", 11, *right, grouped=["0x4"]), win("0x5", -98, [600, 300], [900, 900], floating=True)]
p = places(real, 11, BIG)
assert len(p) == 2, p  # tabs: one place
assert close(p[0], .056, .085, .277, .808) and close(p[1], .390, .085, .554, .808), p
assert p[0]["y"] == p[1]["y"]  # one line, though a tab strip apart
assert len(places(real, 12, BIG)) == 1 and places(real, 3, BIG) == []
assert len(places(real, -98, BIG)) == 1 and sum(len(places(real, i, BIG)) for i in range(1, 13)) == 3  # the scratchpad is in none of the twelve

# a second screen to the right, on its side: its own origin, its own shape
SIDE = {**BIG, "x": 3072, "transform": 1, "reserved": [0, 36, 0, 0]}
assert js(f"area({json.dumps(SIDE)})") == {"x": 3072, "y": 36, "w": 1728, "h": 3036}
p = places([win("a", 4, [3072, 36], [1728, 1518]), win("b", 4, [3072, 1554], [1728, 1518])], 4, SIDE)
assert close(p[0], 0, 0, 1, .5) and close(p[1], 0, .5, 1, .5), p
ABOVE = {**BIG, "x": -500, "y": -2160 / 1.25}  # above and to the left: below zero
assert close(places([win("a", 4, [-500, -1692], [1536, 1692])], 4, ABOVE)[0], 0, 0, .5, 1)

# fullscreen covers the rest and the bar's strip; parked off the screen is not drawn; half off is cut; no geometry yet is no window
full = [win("a", 1, [0, 36], [1536, 1692]), win("b", 1, [0, 0], [3072, 1728], fullscreen=2)]
assert [close(q, 0, 0, 1, 1) for q in places(full, 1, BIG)] == [True]
assert places([win("a", 1, [9000, 36], [500, 500]), {}, None, {"address": "x"}], 1, BIG) == []
assert close(places([win("a", 1, [2304, 36], [1536, 1692], floating=True)], 1, BIG)[0], .75, 0, .25, 1)
assert [q["over"] for q in places([win("f", 1, [900, 500], [900, 600], floating=True), win("t", 1, [0, 36], [3072, 1692])], 1, BIG)] == [False, True]  # floating on top

# whole pixels: neighbours never touch, nothing leaves the box, nothing vanishes
half = [win("a", 1, [0, 36], [1536, 1692]), win("b", 1, [1536, 36], [1536, 846]), win("c", 1, [1536, 882], [1536, 846])]
for W, H, gap in ((35, 19, 1), (40, 24, 2), (28, 16, 1)):
    a, b, c = pixels(places(half, 1, BIG), W, H, gap)
    assert b["x"] - a["x"] - a["w"] >= gap and c["y"] - b["y"] - b["h"] >= gap, (a, b, c)
    assert a["x"] == a["y"] == 0 and c["x"] + c["w"] == W and c["y"] + c["h"] == H and a["h"] == H
many = [win(str(i), 1, [i * 256, 36], [256, 1692]) for i in range(12)]
assert all(q["w"] >= 2 and 0 <= q["x"] and q["x"] + q["w"] <= 35 for q in pixels(places(many, 1, BIG), 35, 19, 1))

for (name, i), want in {("2 web", 3): "web", ("5", 6): "5", ("a", 11): "a", ("", 12): "b", ("b long name here", 12): "long name here", ("home", 1): "home", ("a cup of tea", 1): "a cup of tea"}.items():
    assert js(f"label({json.dumps(name)}, {i})") == want, name
print("outlines: ok")
