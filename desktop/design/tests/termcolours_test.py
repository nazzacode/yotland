"""the terminal's colours from the wallpaper: readable, red red, green green, grey on grey pictures; and bin/term-colours. python3 termcolours_test.py (needs ffmpeg)"""
import hashlib, itertools, json, math, os, random, subprocess, sys, tempfile
from pathlib import Path
D = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(D / "design"))
import legibility as g, termcolours as tc

TINT = {"dark": "#101012", "light": "#f8f8fa"}
lch = lambda c: tc.oklch(g.hexrgb(c))
def lab(c): L, C, h = lch(c); return L, C * math.cos(math.radians(h)), C * math.sin(math.radians(h))
gap = lambda a, b: math.dist(lab(a), lab(b))
for c in ("#f48771", "#4ec9a0", "#101012", "#ffffff"): assert max(abs(a - b) for a, b in zip(tc.rgb(*lch(c)), g.hexrgb(c))) < 1, c  # there and back

random.seed(1)
def picture(hues, C, lights): return [tc.rgb(random.uniform(*lights), C * random.uniform(.6, 1.2), random.choice(hues) + random.gauss(0, 6)) for _ in range(700)]
LIGHTS = {"night": (.05, .3), "day": (.25, .95), "snow": (.85, 1), "even": (.5, .52)}
def every(mode, pic, name):
    for L in (.1, .4, .74, 1):
        p = tc.palette(pic, mode, TINT[mode], L); c = p["colours"]
        E = p["alpha"] * g.hexrgb(TINT[mode])[1] + (1 - p["alpha"]) * pic[mode]
        assert p["alpha"] >= L and abs(E - p["seen"]) < .01
        for n in [*range(1, 16), "foreground", "cursor"]: assert g.wcag(g.hexrgb(c[n]), (E,) * 3) >= 4.5, (name, mode, L, n, c[n], g.wcag(g.hexrgb(c[n]), (E,) * 3))
        assert g.wcag(g.hexrgb(c["selected"]), g.hexrgb(c["selection"])) >= 4.5, (name, mode, c["selected"], c["selection"])
        for n, (h, by) in {1: (25, 18), 9: (25, 18), 2: (145, 32), 10: (145, 32), 3: (90, 18)}.items(): assert tc.apart(lch(c[n])[2], h) < by and lch(c[n])[1] > .025, (name, mode, n, c[n], lch(c[n]))
        for a, b in itertools.combinations((1, 2, 3), 2): assert gap(c[a], c[b]) > .055, (name, mode, L, a, b)
        for n in (4, 5, 6):  # never to be taken for an error or a new line
            C, h = lch(c[n])[1:]
            assert C < .015 or tc.apart(h, 25) > 17 and tc.apart(h, 150) > 32, (name, mode, n, c[n], h)
        if pic["colourful"] < .15:
            assert max(lch(c[n])[1] for n in (4, 5, 6, 7, 8, 12, 13, 14, 15, "foreground", "cursor", "selection")) < .015, (name, mode, c)
        yield c
for h in range(0, 360, 20):
    for name, lights in LIGHTS.items():
        for hues in ([h], [h, h + 120], [h, h + 60, h + 200]):
            pic = tc.look(picture(hues, .1, lights))
            for mode in TINT: list(every(mode, pic, (hues, name)))
grey = tc.look(picture([0], 0, LIGHTS["day"])); assert grey["colourful"] < .05 and grey["hues"] == [] or grey["colourful"] < .05, grey
for mode in TINT: list(every(mode, grey, "black and white"))
roof = tc.look(picture([250], .08, LIGHTS["day"]) + picture([30], .2, (.4, .6))[:15]); assert tc.apart(roof["hues"][0], 250) < 15, roof  # a little red roof under a blue sky

# clear glass: exactly as clear as asked, and red, green and yellow are still that
for h in range(0, 360, 40):
    for lights in LIGHTS.values():
        pic = tc.look(picture([h], .1, lights))
        for mode in TINT:
            p = tc.palette(pic, mode, TINT[mode], 0, 0); c = p["colours"]; assert p["alpha"] == 0
            for n, (w, by) in {1: (25, 20), 2: (145, 34), 3: (90, 20)}.items(): assert tc.apart(lch(c[n])[2], w) < by and lch(c[n])[1] > .025, (mode, h, n, c[n], lch(c[n]))

# two pictures give two terminals; the picture's own colour is in it
def near(pic, h): c = next(every("dark", pic, "own")); return min(tc.apart(lch(c[n])[2], h) for n in (4, 5, 6) if lch(c[n])[1] > .05)
for h in (55, 200, 250, 300, 340): assert near(tc.look(picture([h], .1, LIGHTS["day"])), h) < 12, h

# as the eye names it, not as the numbers have it
wood = [tc.rgb(random.uniform(.15, .35), .035, random.gauss(78, 8)) for _ in range(600)] + [tc.rgb(random.uniform(.6, .85), .03, random.gauss(320, 15)) for _ in range(350)]
seen = tc.look(wood); assert 100 < seen["hues"][0] < 150, seen  # brown leaves under a violet sky: green first
sand = tc.look([tc.rgb(random.uniform(.6, .9), .06, random.gauss(75, 6)) for _ in range(700)]); assert tc.apart(sand["hues"][0], 75) < 12, sand  # light sand stays sand
assert tc.apart(tc.lead([20, 250]), 250) < 1 and tc.lead([20]) == 20 and tc.lead([]) == 250
for mode in TINT:
    t = tc.shell(tc.accent(seen, mode, .3), mode); assert set(t) < set(json.loads((D / "dms/yotland-theme.json").read_text())[mode]), t
    assert g.wcag(g.hexrgb(t["primary"]), g.hexrgb(t["primaryText"])) >= 4.5, (mode, t)
    v = tc.vim(seen, mode); ground = {"dark": (40,) * 3, "light": (235,) * 3}[mode]
    assert all(g.wcag(g.hexrgb(v[k]), ground) >= 4 for k in ("str", "com", "blue")), (mode, v)

# the files, in a scratch home
H = Path(tempfile.mkdtemp(prefix="colours-test-")); state = H / ".local/state"
for d in (state / "yotland", state / "DankMaterialShell", H / ".cache/wallpick", state / "wallpick", H / ".config/ghostty/themes"): d.mkdir(parents=True)
env = {**os.environ, "GLASS_HOME": str(H), "GLASS_DMS": "true", "XDG_STATE_HOME": str(state)}
def run(cmd, *a): return subprocess.run([str(D / "bin" / cmd), *a], env=env, capture_output=True, text=True, check=True).stdout.strip()
def thumb(name, h, C):
    w, t = 960, 600; px = [bytes(round(v) for v in tc.rgb(.3 + .6 * y / t, C, h)) * w for y in range(t)]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{t}", "-i", "-", str(H / ".cache/wallpick" / (hashlib.md5(f"/x/{name}".encode()).hexdigest()[:16] + ".jpg"))], input=b"".join(px), check=True)
def wall(name): (state / "wallpick/current").write_text(f"/x/{name}\n"); run("glass-level", "follow"); return (H / ".config/ghostty/themes/wall-dark").read_text() if (H / ".config/ghostty/themes/wall-dark").exists() else None
now = lambda: (H / ".config/ghostty/now").read_text()
assert wall("not-there.mp4") is None and not (H / ".config/ghostty/now").exists()  # no thumbnail yet: the fixed colours
thumb("sea.mp4", 250, .1); thumb("rock.jpg", 0, 0)
sea = wall("sea.mp4"); assert "palette = 15=" in sea and now() == "theme = light:wall-light,dark:wall-dark\n" and (H / ".config/ghostty/themes/wall-light").exists()
rock = wall("rock.jpg"); assert rock != sea and wall("not-there.mp4") == rock and wall("sea.mp4") == sea
assert run("term-colours") == "wall"; run("term-colours", "fixed"); assert run("term-colours") == "fixed" and "theme" not in now().replace("term-", "")
assert wall("rock.jpg") == sea; run("term-colours", "wall"); assert (H / ".config/ghostty/themes/wall-dark").read_text() == rock and "theme = " in now()
run("glass-level", "0.9"); assert "background-opacity = 1.00" in (H / ".config/ghostty/themes/wall-dark").read_text() or (H / ".config/ghostty/themes/wall-dark").read_text() != rock
run("accent", "wall")
own = lambda: json.loads((H / ".local/state/yotland/dms-theme.json").read_text())["dark"]["primary"]; drawn = json.loads((D / "dms/yotland-theme.json").read_text())["dark"]["primary"]
wall("sea.mp4"); blue = own(); thumb("wood.jpg", 130, .1); wall("wood.jpg"); assert own() != blue and tc.apart(lch(own())[2], 130) < 10, own()
assert set(json.loads((H / ".local/state/yotland/vim.json").read_text())) == {"dark", "light"}
run("term-colours", "fixed"); assert own() == drawn and not (H / ".local/state/yotland/vim.json").exists(); run("term-colours", "wall"); assert own() != drawn; wall("rock.jpg")
# a wallpaper nobody has drawn a thumbnail of yet: the file itself is measured
(H / ".cache/wallpick" / (hashlib.md5(b"/x/wood.jpg").hexdigest()[:16] + ".jpg")).replace(H / "new.jpg"); (state / "wallpick/current").write_text(f"{H}/new.jpg\n"); run("glass-level", "follow"); assert json.loads((H / ".local/state/yotland/wall.json").read_text())["of"][0] == "new.jpg"; wall("rock.jpg")
hint = lambda: json.loads((H / ".local/state/yotland/accent.json").read_text())
mine = hint(); assert set(mine) == {"dark", "light"}
run("accent", "none"); assert hint() == {}; run("accent", "#8fb1d9"); assert hint() == {"dark": "#8fb1d9", "light": "#8fb1d9"}; run("accent", "wall"); assert hint() == mine
chroma = lambda k: max(lch(json.loads((H / ".local/state/yotland/dms-theme.json").read_text())[m][k])[1] for m in ("dark", "light"))
assert chroma("primary") > .01; run("accent", "quiet"); assert hint() == {"quiet": True, "touch": mine} and chroma("primary") < .01 and chroma("primaryContainer") < .01
(H / ".local/state/yotland/accent").unlink(); assert run("accent") == "quiet"
assert subprocess.run([str(D / "bin/accent"), "blue"], env=env, capture_output=True).returncode == 2
assert subprocess.run([str(D / "bin/term-colours"), "blue"], env=env, capture_output=True).returncode == 2
print("termcolours: ok")

# without ffmpeg (a terminal, the slider) ImageMagick measures, and finds the same
import os, shutil as _sh, tempfile
if (im := _sh.which("magick")):
    with tempfile.TemporaryDirectory() as d:
        os.symlink(im, f"{d}/magick"); keep = os.environ["PATH"]; os.environ["PATH"] = d
        try:
            pic = f"{d}/p.png"; __import__("subprocess").run([im, "-size", "64x36", "xc:#3a6ea5", pic], check=True)
            px = tc.samples(pic); assert len(px) == tc.FRAME[0] * tc.FRAME[1] and px[0] == (0x3a, 0x6e, 0xa5), px[:2]
        finally: os.environ["PATH"] = keep
