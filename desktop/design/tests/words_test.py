"""the top bar's words: qml/words.js (cells) and bin/bars set | get. python3 words_test.py (needs node)"""
import json, os, subprocess, tempfile
from pathlib import Path
D = Path(__file__).resolve().parents[2]
JS = (D / "design/qml/words.js").read_text().replace(".pragma library", "")
def js(expr): return json.loads(subprocess.run(["node", "-e", f"{JS}\nconsole.log(JSON.stringify({expr}))"], capture_output=True, text=True, check=True).stdout)

for (name, i), want in {("2 web", 3): ("2", "web"), ("5", 6): ("5", ""), ("", 12): ("b", ""), ("f", 16): ("f", ""), ("b long name", 12): ("b", "long name"), ("notes", 4): ("", "notes"), ("a cup of tea", 1): ("", "a cup of tea")}.items():
    assert tuple(js(f"parts({json.dumps(name)}, {i})").values()) == want, name

# twelve names at text 17, as measured: one width, "a" as wide as "home", on every screen; sixteen fit a 1920 laptop too
EM, SIDES = 17, 40 * 17
words = [60, 41, 47, 49, 54, 10, 10, 10, 10, 10, 9, 10]
def cells(w, screen, look="words"): return js(f"cells({w}, {EM}, {screen - SIDES}, '{look}')")
def total(c): return sum(c["widths"]) + c["gap"] * (len(c["widths"]) - 1)
for look, cell, gap in (("words", 68, 2), ("strip", 74, 0), ("boxes", 74, 6)):
    c = cells(words, 3072, look)
    assert c == {"even": True, "gap": gap, "widths": [cell] * 12}, c
    for screen in (1920, 2560, 3072):
        for w in (words, words + [9] * 4):
            c = cells(w, screen, look)
            assert c["even"] and len(set(c["widths"])) == 1 and total(c) <= screen - SIDES, (look, screen, c)
c = cells(words, 1536)
assert c["even"] and total(c) <= 1536 - SIDES
for w, screen in ((words + [9] * 4, 1536), (words[:-1] + [400], 1920), ([300] * 16, 1536)):  # no room for one width: each its own, still inside
    c = cells(w, screen)
    assert not c["even"] and total(c) <= screen - SIDES, (screen, c)

with tempfile.TemporaryDirectory() as h:
    bars = lambda *a: subprocess.run(["sh", str(D / "bin/bars"), *a], env={**os.environ, "XDG_STATE_HOME": h}, capture_output=True, text=True)
    assert [bars("get", k).stdout.strip() for k in ("ws", "shade", "open", "ground", "signs")] == ["words", "fade", "strength", "blur", "on"]
    for k, vs in {"ws": ("strip", "boxes", "outlines", "words"), "shade": ("none", "glass", "islands", "fade"), "open": ("line", "strength"), "ground": ("shelf", "blur", "none", "fade"), "signs": ("off", "on")}.items():
        for v in vs:
            assert bars("set", k, v).returncode == 0 and bars("get", k).stdout.strip() == v
    assert bars("set", "shade", "fog").returncode == bars("set", "open", "dot").returncode == 2 and json.loads((Path(h) / "yotland/bar.json").read_text()) == {"ws": "words", "shade": "fade", "open": "strength", "ground": "fade", "signs": "on"}
print("words: ok")
