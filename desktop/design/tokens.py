"""tokens.json × this machine's size (~/.local/state/yotland/size.json) → the numbers everything draws with.
size.json: {"size": 0.7..1.6, "tab": px, "bar": px, "corner": 0..20, "font": family}, all optional; tab / bar pin that one height, else it follows size.
Same four lines in hypr/design.lua; tests/tokens_test.py holds them together."""
import json, os
from pathlib import Path

HERE = Path(__file__).resolve().parent
STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "yotland"
even = lambda v: 2 * int(v / 2 + 0.5)  # even: a centred line of text or icon lands on whole pixels
clamp = lambda v, lo, hi: max(lo, min(hi, v))

CORNER = (0, 20)
NOTCH = [n / 15 for n in range(13, 22)]  # bin/ui-size 1..9: the text one pixel larger each time, bar and dock two
notch = lambda k: clamp(int(k * 15 + 0.5) - 12, 1, 9)

def chosen():
    try: d = json.loads((STATE / "size.json").read_text())
    except (OSError, ValueError): return {}
    kind = {"size": (int, float), "tab": (int, float), "bar": (int, float), "corner": (int, float), "font": str}
    return {k: v for k, v in d.items() if isinstance(v, kind.get(k, ()))}

def resolve(t=None, c=None):
    t = t or json.loads((HERE / "tokens.json").read_text())
    c = chosen() if c is None else c
    k = clamp(c.get("size", 1), 0.7, 1.6)
    text = int(t["text"] * k + 0.5)
    high = lambda n: clamp(even(c.get(n, t[n] * k)), even(text + 6), 60)  # a row never cuts its own text
    return {**t, "radius": clamp(c.get("corner", t["radius"]), *CORNER), "size": k, "text": text, "tab": high("tab"), "bar": high("bar"), "label": int(t["label"] * k + 0.5), "dock": even(t["dock"] * k), "lift": int(t["lift"] * k + 0.5), "icon": even(t["icon"] * k), "font": c.get("font", t["font"])}
