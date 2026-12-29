"""glass-level in a scratch home: the line from light to dark, and that the older calls still mean the same. python3 glass_level_test.py"""
import json, os, subprocess, sys, tempfile
from pathlib import Path
D = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(D / "design"))
import legibility as g

H = Path(tempfile.mkdtemp(prefix="glass-test-"))
state, cache, conf, zen = H / ".local/state", H / ".cache/DankMaterialShell", H / ".config/DankMaterialShell", H / ".var/app/app.zen_browser.zen/.zen/t/chrome"
for d in (state / "yotland", state / "DankMaterialShell", cache, conf, zen, H / ".config/ghostty/themes", state / "wallpick"): d.mkdir(parents=True)
(conf / "settings.json").write_text(json.dumps({"barConfigs": [{}], "keep": 1}))
(H / ".config/ghostty/themes/yotland-dark").write_text("background = #000000\nbackground-opacity = 0.5\n")
session = state / "DankMaterialShell/session.json"
fake = H / "dms"  # stands in for DMS: notes the call and does what the real one does to session.json
fake.write_text(f"""#!{sys.executable}
import json, sys
open({str(H / 'calls')!r}, "a").write(sys.argv[-1] + "\\n")
open({str(session)!r}, "w").write(json.dumps({{"isLightMode": True}} if sys.argv[-1] == "light" else {{}}))
""")
fake.chmod(0o755)

def run(*a):
    r = subprocess.run([sys.executable, D / "bin/glass-level", *a], env={**os.environ, "GLASS_HOME": str(H), "GLASS_DMS": str(fake)}, capture_output=True, text=True, check=True)
    return r.stdout.strip()
calls = lambda: (H / "calls").read_text().split() if (H / "calls").exists() else []
ink = lambda dark: (state / "yotland/ink.json").write_text(json.dumps({"dark": dark, "shade": 0}))
solved = lambda: json.loads((state / "yotland/glass.json").read_text())
mode = lambda m: session.write_text(json.dumps({"isLightMode": True} if m == "light" else {}))
def eq(a, b): assert a == b, (a, b)

mode("dark")
eq(run(), "0.5"); eq(run("0.43"), "0.43"); eq(run("+0.1"), "0.53"); eq(run("-0.1"), "0.43"); eq(run("+9"), "1.0"); eq(run("default"), "0.5")
eq(calls(), [])  # a level never switches light/dark
eq(run("pos"), "0.5"); mode("light"); eq(run("pos"), "-0.5")  # the Dark switch and M-S-t mirror P
eq(run("+0.1"), "0.6"); eq(run("pos"), "-0.6")  # keys stay on their side
eq(run("at", "-0.3"), "-0.3"); eq(calls(), [])  # same side: nothing heavy
eq(run("at", "0.3"), "0.3"); eq(calls(), ["dark"]); eq(run("pos"), "0.3"); eq(run(), "0.3")
eq(run("at", "-2"), "-1.0"); eq(calls(), ["dark", "light"])
ink(False); eq(run("at", "-0.03"), "0.0"); eq(calls()[-1], "dark")  # sticks to clear, light letters on a dark picture
ink(True); run("sync"); eq(len(calls()), 3)  # sync never switches
run("follow"); eq(calls()[3:], ["light"]); eq(solved()["zero"], "light")
run("at", "0.4"); ink(False); n = len(calls()); run("follow"); run("follow"); eq(len(calls()), n)  # off the middle the wallpaper has no say
s = json.loads((conf / "settings.json").read_text()); eq(s["keep"], 1); assert 0 < s["popupTransparency"] <= 1
s = solved(); eq(s["level"], 0.4)
for m in ("light", "dark"):
    eq({k: s[m][k] for k in ("window", "sidebar", "content", "popover")}, g.tiers(m, 0.4)); eq(s[m]["tint"], g.TINT[m]); eq(len(s[m]["popup"]), 21)
run("at", "0.4"); pdf = (H / ".config/zathura/glass").read_text()  # PDF pages: Files' alpha and ink, so Files' 4.5:1 holds for them
s = solved(); assert ',%.3f)"' % s["dark"]["files"] in pdf and g.FILES_INK["dark"] in pdf, pdf
run("at", "-0.4"); pdf = (H / ".config/zathura/glass").read_text()
assert ',%.3f)"' % solved()["light"]["files"] in pdf and g.FILES_INK["light"] in pdf, pdf
run("at", "0.4")
(state / "wallpick/current").write_text("/x/earth-iss.mp4\n"); run("at", "0"); s = solved()
assert all(s[m][k] == 0 for m in ("light", "dark") for k in ("window", "sidebar", "content", "files")), s  # clear = only blur, on any picture
assert "background-opacity = 0.00" in (H / ".config/ghostty/themes/yotland-dark").read_text()
for m in ("light", "dark"):  # Files: readable on every picture on tinted glass
    for pic in (None, *json.loads((D / "design/backdrop.json").read_text())["walls"]):
        e = g.envelope(pic)
        for L in (0, 0.25, 0.5, 0.75, 1):
            a = g.files(m, L, e)
            assert a >= g.tiers(m, L, e)["content"] and (L < 0.75 or g.files_worst(m, a, e) >= 4.5), (m, pic, L, a, g.files_worst(m, a, e))

# which terminals are told: those that listen, by name or by path. One that is still starting would die of the signal
import importlib.machinery, importlib.util, signal, time
load = importlib.machinery.SourceFileLoader("glass_level", str(D / "bin/glass-level")); sys.dont_write_bytecode = True; G = importlib.util.module_from_spec(importlib.util.spec_from_loader("glass_level", load)); load.exec_module(G)
EAR = "import signal, time; signal.signal(signal.SIGUSR2, lambda *a: None); time.sleep(20)"
there = [subprocess.Popen([n, "-c", c], executable=sys.executable) for n, c in (("ghostty", EAR), ("/nix/store/x/bin/ghostty", EAR), ("ghostty", "import time; time.sleep(20)"), ("ghostty-notes", EAR))]
time.sleep(1); told = set(G.ghosttys()); [p.kill() for p in there]
assert [p.pid in told for p in there] == [True, True, False, False], told
print("ok")
