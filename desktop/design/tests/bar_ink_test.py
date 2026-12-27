"""bin/bar-ink on made-up skies: which letters, how much strip, how thick the glass. python3 bar_ink_test.py"""
import importlib.machinery, importlib.util, itertools
from pathlib import Path
P = str(Path(__file__).resolve().parents[2] / "bin/bar-ink")
loader = importlib.machinery.SourceFileLoader("bar_ink", P)
bi = importlib.util.module_from_spec(importlib.util.spec_from_loader("bar_ink", loader)); loader.exec_module(bi)
sky = lambda *runs: [[g] * 32 for n, g in runs for _ in range(n)]  # (columns, grey)
DESK, LAP = bi.places(3072, 17, 12), bi.places(1920, 17, 12)
assert DESK["mid"] == (17, 31) and LAP["mid"] == (13, 35) and bi.places(1280, 17, 16)["mid"] == (11, 37)
def look(*runs, where=DESK):
    o, pale = bi.look(sky(*runs), where)
    return "".join("DL"[not o[p]["dark"]] for p in where), o["shade"], "".join("DL"[not o["bare"][p]["dark"]] for p in where), o, pale

assert look((48, 20))[:3] == ("LLL", 0, "LLL")
assert look((48, 230))[:3] == ("DDD", 0, "DDD")
assert look((14, 30), (34, 220))[:3] == ("LDD", 0, "LDD")  # each part reads as it is: no strip
ink, shade, bare, *_ = look((10, 60), (22, 150), (16, 60))  # one ink would need a heavy strip; two need next to none
assert ink == bare == "LDL" and shade < .05, (ink, shade)
assert look((15, 60), (18, 150), (15, 60), where=LAP)[0] == "LLL"  # a laptop's words reach over the rock on both sides
ink, shade, bare, *_ = look((24, 200), (24, 40))  # half a sky behind the middle: only light letters over a strip
assert (ink, shade) == ("LLL", bi.MOST) and bare[0] == "D" and bare[2] == "L", (ink, shade, bare)
for gs in itertools.product((15, 60, 110, 150, 200, 245), repeat=3):
    ink, shade, _, o, pale = look(*zip((16, 16, 16), gs))
    assert 0 <= shade <= (bi.HAZE if pale else bi.MOST)
    assert .5 < o["plate"]["dark"] < .75 and .5 < o["plate"]["light"] < .75, (gs, o["plate"])
    if len(set(ink)) > 1:
        cols = sky(*zip((16, 16, 16), gs))
        for p, (a, b) in DESK.items():
            assert all(bi.reads(c, o[p]["dark"], pale, shade) for c in cols[a:b]), (gs, p)

# the shade under the workspace letters
grey = lambda *g: [(v, v, v) for v in g]
N = 2 * bi.SUB * 8  # samples of a column: two aspects, SUB across, 8 rows; the ones beside each other are 8 apart
flat = lambda v: [grey(*[v] * N)] * bi.COLS
leaves = lambda lo, hi: [grey(*[hi if (i // 8) % 2 else lo for i in range(N)])] * bi.COLS
ridge = [grey(*[60 if i % (N // 2) < N // 8 else 100 for i in range(N)])] * bi.COLS

assert [bi.rough(w[0]) for w in (flat(120), ridge, leaves(60, 100))] == [0, 0, 40]  # one edge is not a rough picture
assert bi.soft(flat(60), False, 0, 16, 16) == 0 and bi.soft(flat(150), True, .1, 246, 246) == 0  # calm and readable: nothing drawn
a = bi.soft(flat(150), False, .1, 16, 16)
left = 150 * .9 + 16 * .1; left = left * (1 - a * bi.BODY) + 16 * a * bi.BODY
assert 0 < a < bi.SOFT and bi.contrast(bi.lin(bi.LIGHT), bi.lin(left)) >= bi.WANT
assert bi.soft(leaves(60, 100), False, 0, 16, 16) > bi.soft(ridge, False, 0, 16, 16)  # leaves: more than the thumbnail shows
assert bi.soft(flat(255), False, 0, 16, 16) == bi.SOFT  # never a black stain
# the dock: a strip always, more on leaves; no shade in the shape of the icons on a white picture, there ink goes into them
d = bi.dock(flat(120)); assert d["shade"] >= bi.LEAST and d["even"][0] < 120 and d["soft"] and d["tone"] > 0
assert bi.dock(leaves(60, 100))["shade"] > bi.dock(flat(40))["shade"] == bi.LEAST
assert (lambda d: (d["shade"], d["soft"], d["bright"], d["tone"] < 0))(bi.dock(flat(245))) == (bi.PALE, 0, True, True)
assert (lambda d: (d["soft"], d["tone"]))(bi.dock(flat(6))) == (0, 0)  # black: the icons as they are
for v in range(0, 256, 5):  # the darkest and the palest icon read on every grey
    d = bi.dock(flat(v)); g = bi.mix(v, bi.grey(d["tint"]), d["shade"]); g = bi.mix(g, bi.grey(d["tint"]), d["soft"] * bi.HOLD)
    sign = bi.mix(bi.FAIR, 0, -d["tone"]) if d["bright"] else bi.mix(bi.DULL, 246, d["tone"])
    assert d["shade"] <= bi.MOST and bi.contrast(bi.lin(sign), bi.lin(g)) >= 3, (v, d)
print("bar-ink: ok")
