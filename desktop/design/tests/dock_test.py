"""what stays in the dock: qml/docklist.js reads and writes ~/.config/yotland/dock.txt; bin/dms-design makes it once. python3 dock_test.py (needs node)"""
import importlib.machinery, importlib.util, json, os, subprocess, tempfile
from pathlib import Path
D = Path(__file__).resolve().parents[2]
JS = (D / "design/qml/docklist.js").read_text().replace(".pragma library", "")
def js(expr): return json.loads(subprocess.run(["node", "-e", f"{JS}\nconsole.log(JSON.stringify({expr}))"], capture_output=True, text=True, check=True).stdout)
def write(text, apps): return js(f"write({json.dumps(text)}, {json.dumps(apps)})")

first = (D / "dms/dock.txt").read_text()
apps = js(f"read({json.dumps(first)})")
assert apps[0] == "Firefox" and "Zen Browser" in apps and not any("#" in a for a in apps), apps
assert write(first, apps) == first  # nothing changed, nothing touched
assert js('read("a # note\\n\\n#b\\n  c  \\na\\nC# Studio\\n")') == ["a", "c", "C# Studio"]  # twice counts once; # inside a word is no note
text = "# head\n\na\n# about b\nb # mine\nc\n# end\n"
assert write(text, ["b", "a"]) == "# head\n\n# about b\nb # mine\na\n# end\n"   # moved with its notes, c gone
assert write(text, ["a", "b", "c", "d"]) == "# head\n\na\n# about b\nb # mine\nc\nd\n# end\n"
assert write("", ["a"]) == "a\n" and write("a\n", []) == "\n" and js('read("\\n")') == []
for t in (first, text, "", "a\nb", "# only a note\n"):
    for want in ([], ["b"], ["x", "a"]): assert js(f"read({json.dumps(write(t, want))})") == want, (t, want)

# an icon in the hand: a, b kept (b has two windows), c and d only open. Icons 10 wide, 2 of air, the line 1
assert js('arrange(["a", "gone", "b", "c"], ["gone"], ["c", "b", "a"])') == ["c", "b", "a", "gone"] and js('arrange(["gone", "a"], ["gone"], ["b"])') == ["gone", "b"]
ROW = [dict(key=k, app=k[0], part=p, size=s, runs=k != "a") for k, p, s in (("a", "kept", 10), ("b1", "kept", 10), ("b2", "kept", 10), ("line", "line", 1), ("c1", "open", 10), ("d1", "open", 10))]
at = js(f"centres({json.dumps(ROW)}, 2)")
assert at["a"] == -at["d1"] and at["b1"] - at["a"] == 12 and at["c1"] - at["b2"] == 15, at
def hold(key, x, off=False, row=ROW):
    p = js(f"plan({json.dumps(row)}, {json.dumps(key)}, {x}, {json.dumps(off)}, 2)"); return p["kept"], p["open"], " ".join(i["key"] for i in p["row"])
for got, want in (
    (hold("a", at["a"]), (["a", "b"], ["c", "d"], "a b1 b2 line c1 d1")),            # picked up, not moved
    (hold("a", at["b2"]), (["b", "a"], ["c", "d"], "b1 b2 a line c1 d1")),           # past both windows of b
    (hold("b1", at["a"] - 9), (["b", "a"], ["c", "d"], "b1 b2 a line c1 d1")),       # b goes with both
    (hold("a", at["line"] - 1)[0], ["b", "a"]), (hold("a", at["line"] + 1)[0], ["b"]),  # its middle has to pass the line
    (hold("c1", at["a"]), (["c", "a", "b"], ["d"], "c1 a b1 b2 line d1")),           # over the line: kept
    (hold("d1", at["c1"]), (["a", "b"], ["d", "c"], "a b1 b2 line d1 c1")),          # open ones among themselves
    (hold("b1", at["d1"])[0], ["a"]),                                               # to the right: no longer kept
    (hold("a", at["a"], True), (["b"], ["c", "d"], "b1 b2 line c1 d1")),             # off, and it does not run: gone
    (hold("b2", 0, True), (["a"], ["c", "d", "b"], "a line c1 d1 b1 b2")),           # off, but it runs: open, not kept
    (hold("c1", 0, True), ([], [], "a b1 b2 line c1 d1")),                           # never kept: nothing to take off
    (hold("a", 99, row=ROW[:3]), (["b", "a"], [], "b1 b2 a")),                       # no line: nothing to cross
    (hold("d1", -99, row=ROW[4:]), ([], ["d", "c"], "d1 c1"))): assert got == want, (got, want)
assert js(f"plan({json.dumps(ROW)}, 'c1', 0, true, 2).same") and js(f"plan({json.dumps(ROW)}, 'x', 0, false, 2)") is None

def design(home):
    env, (os.environ["HOME"], state) = dict(os.environ), (str(home), os.environ.pop("XDG_STATE_HOME", None))
    try:
        loader = importlib.machinery.SourceFileLoader("dms_design", str(D / "bin/dms-design")); m = importlib.util.module_from_spec(importlib.util.spec_from_loader("dms_design", loader)); loader.exec_module(m); m.KEPT = {"dock-late": "Late"}; m.dock()
    finally: os.environ.clear(); os.environ.update(env)
    return home / ".config/yotland/dock.txt"
with tempfile.TemporaryDirectory() as h:
    f = design(Path(h)); assert f.read_text() == first
    f.write_text("mine\n"); assert design(Path(h)).read_text() == "mine\n"  # yours from then on
with tempfile.TemporaryDirectory() as h:  # joined the list later: once, at the end, never twice
    f, g = design(Path(h)), Path(h) / ".local/state/yotland/given"; f.write_text("b\na # mine\n"); g.parent.mkdir(parents=True); g.write_text("dock-windows\n")
    assert design(Path(h)).read_text() == "b\na # mine\nLate\n" == design(Path(h)).read_text()
    g.write_text("dock-late\n"); f.write_text("b\n"); assert design(Path(h)).read_text() == "b\n"
with tempfile.TemporaryDirectory() as h:  # pinned before there was a list: kept
    s = Path(h) / ".local/state/DankMaterialShell"; s.mkdir(parents=True); (s / "session.json").write_text('{"pinnedApps": ["code", "spotify"]}')
    assert js(f"read({json.dumps(design(Path(h)).read_text())})") == ["code", "spotify"]
print("dock: ok")
