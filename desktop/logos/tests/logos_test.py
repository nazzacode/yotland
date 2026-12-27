"""yot-logos against a throwaway HOME with three made-up apps: python3 desktop/logos/tests/logos_test.py (pillow, numpy, rsvg-convert, potrace)"""
import io, json, os, shutil, subprocess, sys, tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT, PROGRAM, TMP = Path(__file__).resolve().parents[1], Path(__file__).resolve().parents[3] / "pkgs/yot-logos.py", Path(tempfile.mkdtemp(prefix="logos-test-"))
HOME, DATA = TMP / "home", TMP / "share"
MINE, STATE = HOME / ".config/yotland/logos", HOME / ".local/state/yotland/icons"
(DATA / "applications").mkdir(parents=True), HOME.mkdir()
env = {**os.environ, "HOME": str(HOME), "XDG_DATA_DIRS": str(DATA), "YOTLAND_DIR": str(ROOT.parent)}
for k in ("XDG_STATE_HOME", "XDG_CONFIG_HOME"):
    env.pop(k, None)

def run(*a, raw=b"", rc=0):
    r = subprocess.run([sys.executable, PROGRAM, *map(str, a)], input=raw, capture_output=True, env=env)
    assert r.returncode == rc and b"Traceback" not in r.stderr, (a, r.returncode, r.stderr.decode())
    return r.stdout

def app(name, colour, shape):
    im = Image.new("RGBA", (256, 256), colour)
    getattr(ImageDraw.Draw(im), shape)((70, 70, 186, 186), fill="white")
    im.save(DATA / f"{name}.png")
    (DATA / f"applications/{name}.desktop").write_text(f"[Desktop Entry]\nType=Application\nName={name}\nIcon={DATA}/{name}.png\n")

app("webapp-chatgpt", "#208060", "ellipse"), app("org.made.Up-Thing", "#3050c0", "ellipse"), app("square", "#c03030", "rectangle")
maps = lambda: json.loads((STATE / "map.json").read_text())
seen = lambda f: np.asarray(Image.open(f).convert("RGBA"))[..., 3] > 127
assert b"3 drawn" in run() and b"0 drawn" in run()  # only what is new
m = maps()
assert len(m["dark"]) == len(m["light"]) == 3 and set(m) == {"dark", "light", "ink"}
assert {"webapp-chatgpt", "chatgpt", "square", "org.made.Up-Thing"} <= set(m["ink"])
assert b"openai.svg" in run("find", "chatgpt") and b"names.json" in run("find", "chatgpt") and b"no logo" in run("find", "org.made.Up-Thing")

before = m["ink"]["org.made.Up-Thing"]
disc = seen(before)
to = Path(run("add", "org.made.Up-Thing", DATA / "org.made.Up-Thing.png").decode().splitlines()[0])
assert to == MINE / "upthing.svg" and b"upthing.svg" in run("find", "org.made.Up-Thing")  # spelled as the tab strip looks for it
after = maps()["ink"]["org.made.Up-Thing"]
assert after != before and (seen(after) == disc).mean() > 0.98 and not Path(before).exists()  # redrawn, the same disc
shutil.copy(ROOT / "own/luma.svg", TMP / "star.svg")
assert Path(run("add", "chatgpt", TMP / "star.svg").decode().splitlines()[0]).read_bytes() == (ROOT / "own/luma.svg").read_bytes()  # a bare shape stays as it is; names.json says openai
assert not (MINE / "chatgpt.svg").exists()

size = lambda b: Image.open(io.BytesIO(b)).size
assert size(run("letter", "foo")) == (512, 512) and b">F</text>" in run("letter", "foo", "--svg")
assert size(run("png", raw=(DATA / "square.png").read_bytes())) == (256, 256) and size(run("png", raw=(ROOT / "own/luma.svg").read_bytes())) == (512, 512)
run("png", raw=b"no picture", rc=1), run("png", raw=b"\x89PNG\r\n\x1a\nnot really", rc=1), run("nonsense", rc=2), run(rc=0)
run("off")
assert set(maps()["dark"]) == set() and maps()["ink"] and b"off" in run()  # remembered
# a web app without an icon of its own: the brand's logo, else a letter
(DATA / "applications/webapp-luma.desktop").write_text("[Desktop Entry]\nType=Application\nName=Luma\nIcon=webapp-luma\n")
(DATA / "applications/webapp-zebra-club.desktop").write_text("[Desktop Entry]\nType=Application\nName=Zebra\nIcon=webapp-zebra-club\n")
run("soft")
assert {"webapp-luma", "webapp-zebra-club"} <= set(maps()["dark"]) and (STATE / "letters/webapp-zebra-club.svg").exists() and not (STATE / "letters/webapp-luma.svg").exists()
run("sheet", TMP / "sheet.png", "square")
shutil.rmtree(TMP)
print("logos: ok")
