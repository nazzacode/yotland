"""The list of web apps: declared (Nix) + added (`webapp add`). Same slug twice → declared wins."""
import hashlib
import json
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit

DECLARED = Path("@manifest@")
ADDED = Path.home() / ".config/yotland/webapps.json"  # {slug: {"name": …, "url": …}}
SLUG = re.compile(r"[a-z0-9]+(-[a-z0-9]+)*")


def uuid(slug):
    """the id Zen knows an app by. Never change it: Zen would forget them all"""
    h = hashlib.sha1(f"yotland-webapp-{slug}".encode()).hexdigest()
    return f"{h[:8]}-{h[8:12]}-5{h[13:16]}-8{h[17:20]}-{h[20:32]}"


def is_url(url):
    try:
        u = urlsplit(url)
        return u.scheme in ("http", "https") and bool(u.hostname) and url.isprintable() and " " not in url and (u.port or 1) > 0
    except (ValueError, TypeError, AttributeError):
        return False


def declared():
    return {a["slug"]: a for a in json.loads(DECLARED.read_text())}


def added():
    """ValueError: someone broke the file. Never read that as an empty list: the next save would lose it."""
    if not ADDED.exists():
        return {}
    raw = json.loads(ADDED.read_text())
    if not isinstance(raw, dict):
        raise ValueError("not a list of web apps")
    for slug, a in raw.items():
        if not (SLUG.fullmatch(slug) and isinstance(a, dict) and is_url(a.get("url")) and isinstance(a.get("name"), str) and a["name"].isprintable()):
            raise ValueError(f"cannot use the entry {slug!r}")
    return {slug: {"slug": slug, "id": uuid(slug), "name": a["name"], "url": a["url"]} for slug, a in raw.items()}


def apps():
    try:
        return {**added(), **declared()}
    except (OSError, ValueError) as e:
        print(f"{ADDED}: {e}; only the declared web apps count", file=sys.stderr)
        return declared()
