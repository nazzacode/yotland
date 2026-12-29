"""python3 yotland_test.py: what each kind of terminal gets, that a pipe gets plain text, and that the star has the wallpaper's own colours"""
import fcntl, importlib.machinery, importlib.util, json, os, pty, re, struct, subprocess, sys, tempfile, termios, time
from pathlib import Path

sys.dont_write_bytecode = True
CMD = str(Path(__file__).resolve().parent.parent / "yotland"); H = Path(tempfile.mkdtemp(prefix="yotland-test-")); (H / "yotland").mkdir()
os.environ |= {"XDG_STATE_HOME": str(H), "XDG_CACHE_HOME": str(H / "cache")}
load = importlib.machinery.SourceFileLoader("yotland", CMD); Y = importlib.util.module_from_spec(importlib.util.spec_from_loader("yotland", load)); load.exec_module(Y)
def wall(hues, much=.6): (H / "yotland/wall.json").write_text(json.dumps({"hues": hues, "colourful": much}))
def hue(c): return Y.tc.oklch(c)

for light in (False, True):
    for hues in ([125, 55, 264], [250], [120], [20, 60], []):  # two blues of the terminal, by turns; its number means the same here as in termcolours.py
        wall(hues, .6 if hues else .05); arms = Y.tones(light); L = [hue(two[0])[0] for two in arms]; want = min(288, max(222, Y.tc.accents(hues)[4][0])) if hues else 250
        assert len(arms) == 6 and arms[0] == arms[2] == arms[4] and arms[1] == arms[3] == arms[5] and L[0] - L[1] > .12, (hues, L)
        assert all(Y.tc.apart(hue(c)[2], want) < 16 and hue(c)[1] > .03 for two in arms for c in two), (hues, arms)
(H / "yotland/wall.json").unlink(); assert Y.tc.apart(hue(Y.tones(False)[0][0])[2], 240) < 12  # nothing measured yet
data = Y.png(132, Y.tones(False)); assert data[:4] == b"\x89PNG" and len(data) < 6000, len(data)

wall([125, 55, 264]); t = time.monotonic(); piped = subprocess.run([sys.executable, CMD], capture_output=True, text=True); secs = time.monotonic() - t
assert "\x1b" not in piped.stdout and "Yotland" in piped.stdout and "memory" in piped.stdout and not piped.stderr, piped
a, b = pty.openpty(); fcntl.ioctl(b, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 100, 0, 0))
subprocess.run([sys.executable, CMD, "--dots"], stdin=b, stdout=b, stderr=b, env=os.environ | {"TERM": "xterm-ghostty"}, check=True); os.close(b); out = b""
try:
    while more := os.read(a, 65536): out += more
except OSError: pass  # Linux says so at the end
dots = out.decode(); assert re.search("[\u2801-\u28ff]", dots) and "38;2;" in dots and "Yotland" in dots, dots
assert secs < .4, secs
print(f"ok, {secs:.2f} s")
