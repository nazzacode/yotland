"""The terminal's 16 colours from the wallpaper. Spec: SPEC.md § Terminal colours. bin/glass-level writes them; print only: termcolours.py <picture> [L]

  picture → its main colours (hue, by how much of it is coloured how strongly) + greys behind the glass, blurred as Hyprland does
  red, green, yellow keep their hue (errors, diffs, warnings), only as strong as the picture is colourful; the picture's own green, if it has one
  blue, magenta, cyan take the picture's own colours; each goes where it changes the least, none comes near red or green
  a picture without colour: greys, and a pale red, green, yellow
  every colour but black reads 4.5:1 and a little more on the glass over the hardest spot: first lighter (darker), then the glass gets thicker"""
import itertools, math, shutil, subprocess, sys
import legibility as lg

WANT = 4.9  # asked for 4.5: the blur also strengthens colours, which costs up to .3 (measured on the drawn window, 2026-12-27)
FRAME = (16, 9)  # samples of a frame: about what the blur leaves
FINE = (96, 54)  # for the hues: trees, a roof and a strip of sky each count by themselves
READS = {"dark": 0.76, "light": 0.47}  # OKLab lightness a colour must be able to have; the glass is made thick enough for it
hexc = lg.rgbhex

# OKLab (Ottosson): equal steps look equal, which sRGB and HSL do not give
def oklch(rgb):
    r, g, b = ((v / 255 / 12.92 if v <= 10.31 else ((v / 255 + .055) / 1.055) ** 2.4) for v in rgb)
    l, m, s = (max(0, x) ** (1 / 3) for x in (.4122214708 * r + .5363325363 * g + .0514459929 * b, .2119034982 * r + .6806995451 * g + .1073969566 * b, .0883024619 * r + .2817188376 * g + .6299787005 * b))
    a, b = 1.9779984951 * l - 2.428592205 * m + .4505937099 * s, .0259040371 * l + .7827717662 * m - .8086757660 * s
    return .2104542553 * l + .793617785 * m - .0040720468 * s, math.hypot(a, b), math.degrees(math.atan2(b, a)) % 360

def rgb(L, C, h):
    """the colour, a little paler if a screen cannot show it that strong"""
    while True:
        a, b = C * math.cos(math.radians(h)), C * math.sin(math.radians(h))
        l, m, s = ((L + x * a + y * b) ** 3 for x, y in ((.3963377774, .2158037573), (-.1055613458, -.0638541728), (-.0894841775, -1.291485548)))
        c = (4.0767416621 * l - 3.3077115913 * m + .2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - .3413193965 * s, -.0041960863 * l - .7034186147 * m + 1.707614701 * s)
        if C < .002 or all(-.0005 <= v <= 1.0005 for v in c): break
        C *= .96
    return tuple(255 * (12.92 * v if v <= .0031308 else 1.055 * v ** (1 / 2.4) - .055) for v in (min(1, max(0, v)) for v in c))

def apart(a, b): return abs((a - b + 180) % 360 - 180)

# ---- the picture ----------------------------------------------------------------------------------------------------
def samples(path, size=FRAME):
    """a still, a clip (its first frame), or the wallpaper program's sheet of 40 frames (….strip.jpg): the picture, this coarse, as a list of colours"""
    w, h = FRAME if path.endswith(".strip.jpg") else size
    grid = f"crop=iw:ih,scale={w * 8}:{h * 5}" if path.endswith(".strip.jpg") else f"scale={w}:{h}"
    # ffmpeg stands on the wallpaper service's path only; the slider and a terminal have ImageMagick (stills)
    if shutil.which("ffmpeg"): cmd = ["ffmpeg", "-v", "error", "-i", path, "-frames:v", "1", "-vf", grid + ":flags=area,format=rgb24", "-f", "rawvideo", "-"]
    else: cmd = ["magick", path + "[0]", "-alpha", "off", "-colorspace", "sRGB", "-scale", grid.split("scale=")[1].replace(":", "x") + "!", "-depth", "8", "rgb:-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return list(zip(raw[::3], raw[1::3], raw[2::3]))

EYE = .7  # how far the eye takes a picture's average for grey: under a violet evening sky brown leaves look green, and grey hills blue

def named(L, h):
    """a dark yellow is called olive, so green. Made light by its number alone it would come out as sand"""
    return h + 40 * min(1, (h - 62) / 12) * min(1, (.5 - L) / .15) if 62 < h < 105 and L < .5 else h

def hues(px):
    """→ (how colourful 0…1, [main hues, first the one that covers most]), as the eye names them, not as the numbers have them"""
    lch = [oklch(p) for p in px]
    colourful = min(1, sum(c for _, c, _ in lch) / len(lch) / .045)
    ab = [(L, c * math.cos(math.radians(h)), c * math.sin(math.radians(h))) for L, c, h in lch]
    mid = [sum(p[i] for p in ab) / len(ab) for i in (1, 2)]
    def count(much):
        bins = [0.] * 36
        for L, a, b in ab:
            a, b = a - much * mid[0], b - much * mid[1]; c = math.hypot(a, b)
            if .12 < L < .97 and c > .012: bins[int(named(L, math.degrees(math.atan2(b, a)) % 360) / 10) % 36] += c ** .5  # area first, strength second
        return bins
    bins, plain = count(EYE), count(0)
    if sum(bins) < .35 * sum(plain): bins = plain  # one colour all over: nothing for the eye to set it against
    soft = [sum(bins[(i + d) % 36] * w for d, w in ((-2, .3), (-1, .8), (0, 1), (1, .8), (2, .3))) for i in range(36)]
    found = []
    for i in sorted(range(36), key=lambda i: -soft[i]):
        near = [(bins[(i + d) % 36], d) for d in (-1, 0, 1)]
        h = (i * 10 + 5 + 10 * sum(b * d for b, d in near) / (sum(b for b, _ in near) or 1)) % 360
        if soft[i] >= .12 * max(soft) > 0 and all(apart(h, f) >= 40 for f in found): found.append(h)
    return colourful, found[:3]

# ---- the glass ------------------------------------------------------------------------------------------------------
def worst(px, mode, but=50):
    """the hardest grey behind the letters: brightest for light ones, darkest for dark ones, but for one part in fifty (but)"""
    y = sorted(255 * (sum(k * (v / 255) ** 2.4 for k, v in zip((.2126, .7152, .0722), p))) ** (1 / 2.4) for p in px)
    return round(y[len(y) * (but - 1) // but] if mode == "dark" else y[len(y) // but], 1)

def look(px, fine=None):
    """all the terminal needs to know of a picture (glass-level keeps it, so the slider does not measure again). usual: behind four letters in five"""
    k, found = hues(fine or px)
    return {"colourful": round(k, 3), "hues": [round(h) for h in found], **{m: worst(px, m) for m in ("dark", "light")}, "usual": {m: worst(px, m, 5) for m in ("dark", "light")}}

grey = lambda v: (v, v, v)

def glass(pic, mode, tint, least, held=1.0):
    """→ (alpha, grey seen at the hardest spot). least = what the glass level asks for; thicker if a colour of READS lightness would not read,
    by as much as `held` says (legibility.held: under the default the glass stays as clear as you asked)"""
    B, T, ink = pic[mode], lg.hexrgb(tint)[1], rgb(READS[mode], 0, 0)
    seen = lambda a: a * T + (1 - a) * B
    a = next(a for a in (min(1, least + i / 100) for i in range(102)) if a >= 1 or lg.wcag(ink, grey(seen(a))) >= WANT + .05)
    a = least + (a - least) * held
    return a, seen(a)

# ---- the colours ----------------------------------------------------------------------------------------------------
OWN = {4: 250, 6: 200, 5: 325}  # blue, cyan, magenta: where programs expect them
FREE = ((48, 62), (188, 352))  # hues left for them: clear of red (25), yellow (90), green (150)

def free(h): return min((min(max(h, a), b) if a <= h <= b else min(a, b, key=lambda e: apart(h, e)) for a, b in FREE), key=lambda f: apart(f, h))

def accents(found):
    """slot → (hue, how strong). The picture's colours, moved clear of red and green; too few of them → the quiet opposite, then a pale one of the first"""
    got = []
    for h in map(free, found):
        if all(apart(h, g) >= 28 for g, _ in got): got.append((h, 1))
    first = got[0][0] if got else 250
    for h, k in ((free(first + 180), .5), (free(first + 60), .45), (free(first - 60), .45), (250, .4), (325, .4), (200, .4)):
        if len(got) < 3 and all(apart(h, g) >= 28 for g, _ in got): got.append((h, k))
    best = min(itertools.permutations(OWN), key=lambda p: sum(apart(OWN[s], h) for s, (h, _) in zip(p, got)))
    return dict(zip(best, got))

FEW = 3.4  # what a word in colour gets on clear glass
STRETCH = .05  # on clear glass a colour goes this far to be read, no further: all of them white is no terminal

def palette(pic, mode, tint, least, held=1.0):
    """look() → {alpha, seen, colours: {name or number: #hex}}"""
    dark = mode == "dark"
    k, found = min(1, 1.4 * pic["colourful"]), pic["hues"]
    a, E = glass(pic, mode, tint, least, held)
    first = found[0] if found else 250
    T = lg.hexrgb(tint)[1]; usual = E + (a * T + (1 - a) * pic.get("usual", pic)[mode] - E) * (1 - held)
    def reads(L, C, h, E=E, far=.12, want=WANT):
        end = (min(1, L + far) if dark else max(0, L - far)) if held < 1 else 1 if dark else 0
        while lg.wcag(lg.hexrgb(hexc(rgb(L, C, h))), grey(E)) < want and (L < end if dark else L > end): L += .004 if dark else -.004
        return hexc(rgb(L, C, h))
    few = WANT - (WANT - FEW) * (1 - held)
    mix = lambda quiet, full: quiet + (full - quiet) * k
    own = accents(found)
    lean = lambda h, by: next((f for f in found if apart(f, h) <= by), h)  # the picture's own red, green or yellow, if it has one there
    plain = {1: (lean(25, 14), mix(.085, .125)), 2: (max(134, lean(145, 28)), mix(.075, .11)), 3: (min(95, lean(90, 14)), mix(.065, .088)), **{s: (h, mix(.006, .09) * w if k > .15 else .006) for s, (h, w) in own.items()}}
    base, up = ({1: .77, 2: .80, 3: .85, 4: .79, 5: .79, 6: .83}, .075) if dark else ({1: .47, 2: .46, 3: .46, 4: .46, 5: .45, 6: .44}, .05)
    pale = mix(.002, .012)
    # words in colour are few: on clear glass they are solved for what is usually behind them, plain text still for the hardest spot
    out = {n: reads(base[n], c, h, usual, STRETCH, few) for n, (h, c) in plain.items()}
    out |= {n + 8: reads(base[n] + up, c * .85, h, usual, STRETCH, few) for n, (h, c) in plain.items()}
    out |= ({0: hexc(rgb(.35, pale, first)), 7: reads(.86, pale, first), 8: reads(.64, pale, first), 15: reads(.98, pale / 2, first)} if dark else
            {0: reads(.24, pale, first), 7: reads(.40, pale, first), 8: reads(.52, pale, first), 15: reads(.30, pale, first)})
    out |= {"foreground": reads(.92 if dark else .20, pale, first), "cursor": reads(base[4], mix(.006, .1), first, usual, STRETCH, few),
            "selection": hexc(rgb(.40 if dark else .84, mix(.004, .045), first)), "selected": hexc(rgb(.96 if dark else .20, 0, 0)), "line": hexc(rgb(.35 if dark else .82, pale, first))}
    return {"alpha": round(a, 3), "seen": E, "colours": out}

def lead(found):
    """the picture's one colour: what covers most of it. Red only if there is nothing else (29 December: rather bluer than red)"""
    return next((h for h in found if apart(h, 20) > 32), found[0] if found else 250)

def accent(pic, mode, level, glass=True):
    """the one colour, for hints, folders and what is chosen in the shell; a grey picture gives grey.
    On a popup's glass over THIS picture's hardest spot it reads 3:1, no more: the letter is large and firm, and 4.5 would leave it white"""
    dark, h = mode == "dark", lead(pic["hues"])
    fill, tint = lg.popup(mode, level, glass)["fill"], lg.hexrgb(lg.TINT[mode])
    seen = lg.popup_seen(mode, level, 0, pic[mode], glass)
    back = tuple(t * fill + seen * (1 - fill) for t in tint)
    L, C = .78 if dark else .50, .012 + .108 * pic["colourful"]
    while lg.wcag(lg.hexrgb(hexc(rgb(L, C, h))), back) < 3 and .1 < L < .97: L += .005 if dark else -.005
    return hexc(rgb(L, C, h))

GREY = "#b4b4b8"  # `accent quiet`: focus and what is chosen, without a colour

def shell(one, mode):
    """the shell's few colours that are not grey, from the one colour: focus and what is chosen. Calmer than the hint, as they fill more"""
    dark, (L, C, h) = mode == "dark", oklch(lg.hexrgb(one)); C = min(C, .085)
    main = hexc(rgb(.75 if dark else .52, C, h))
    return {"primary": main, "surfaceTint": main, "info": main, "primaryText": hexc(rgb(.24, C / 3, h)) if dark else "#ffffff",
            "primaryContainer": hexc(rgb(.345 if dark else .92, C * .45 if dark else C * .25, h)), "secondary": hexc(rgb(.76 if dark else .56, C * .5, h))}

def vim(pic, mode):
    """Neovim's few tints (nvim/colors/mono.lua): words in quotes, comments, what is chosen, notes. The rest there is grey, and red, amber, green mean something"""
    dark, found, k = mode == "dark", pic["hues"], pic["colourful"]
    one = lead(found); two = next((h for h in found if h != one), one); C = lambda c: .004 + (c - .004) * k
    tone = lambda L, c, h: hexc(rgb(L, C(c), h))
    return {"str": tone(.84, .055, one), "com": tone(.68, .04, two), "sel": tone(.36, .03, one), "blue": tone(.79, .05, two)} if dark else \
           {"str": tone(.42, .065, one), "com": tone(.50, .04, two), "sel": tone(.84, .025, one), "blue": tone(.44, .065, two)}

def theme(p, tint):
    """a ghostty theme"""
    c = p["colours"]
    return "\n".join(["# GENERATED from the wallpaper by bin/glass-level (design/termcolours.py). Fixed colours instead: term-colours fixed",
                      f"background = {lg.paint(tint, p['alpha'], linear=True)}", f"foreground = {c['foreground']}", f"background-opacity = {p['alpha']:.2f}",
                      f"cursor-color = {c['cursor']}", f"cursor-text = {tint}", f"selection-background = {c['selection']}", f"selection-foreground = {c['selected']}",
                      *(f"palette = {n}={c[n]}" for n in range(16)), f"split-divider-color = {c['line']}"]) + "\n"

if __name__ == "__main__":
    pic = look(samples(sys.argv[1]), samples(sys.argv[1], FINE)); print(pic)
    for mode, tint in (("dark", "#101012"), ("light", lg.TINT["light"])):
        p = palette(pic, mode, tint, float(sys.argv[2]) if len(sys.argv) > 2 else .1)
        print(mode, {k: v for k, v in p.items() if k != "colours"})
        print(" ".join("\x1b[38;2;%d;%d;%dm%s %s\x1b[0m" % (*lg.hexrgb(v), k, v) for k, v in p["colours"].items()))
