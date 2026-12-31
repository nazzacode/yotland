"""zen-webapp: web apps as Zen (Flatpak) windows via Firefox Taskbar Tabs (browser.taskbarTabs.enabled).

They share Zen's main profile: logins, extensions, glass. Each app = registry entry with a stable id; its
shortcutRelativePath "webapp-<slug>.desktop" makes Zen set window class webapp-<slug> (= desktop id).
Zen reads the registry once, at start (startUrl is immutable in memory) → an entry changed under a running Zen
waits on disk for Zen's next start; until then the launcher says so instead of silently opening the old page.
An entry Zen has never seen, or one that moved to another address (host), opens as an ordinary window till then: given an unknown id,
Zen would make a second app of its own; given a moved one, it opens the old address, which may be gone.

  zen-webapp <slug>   sync, launch
  zen-webapp --sync   seed registry and pref (any time; Zen reads them at its next start)
  zen-webapp --pending  slugs that wait for a Zen restart
"""
import configparser
import json
import os
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlsplit

sys.path.insert(0, "@lib@")
from applist import apps

APP = "app.zen_browser.zen"
ROOT = Path.home() / ".var/app" / APP / ".zen"
PREF = 'user_pref("browser.taskbarTabs.enabled", true); // web apps (zen-webapp)\n'
STALE = "taskbartabs/zen-webapp-stale.json"  # {"zen": <run>, "ids": [...], "new": [...]}: entries changed / new or moved on disk under that Zen run


def profile():
    ini = configparser.ConfigParser(interpolation=None)
    ini.optionxform = str
    ini.read(ROOT / "profiles.ini")
    return next((ROOT / ini[s]["Default"] for s in ini.sections() if s.startswith("Install") and "Default" in ini[s]), None)


def zen():
    """Running main Zen as "pid:starttime" (names this run), else None. One started with --no-remote (a test, another profile) doesn't count."""
    # anchored: unanchored app id matches profile paths in other argv (ssh, editors)
    out = subprocess.run(["@pgrep@", "-af", f"^/app/zen/zen --name {APP}"], capture_output=True, text=True).stdout
    pid = next((ln.split()[0] for ln in out.splitlines() if "--no-remote" not in ln), None)
    try:
        return pid and f"{pid}:{Path(f'/proc/{pid}/stat').read_text().rsplit(')', 1)[1].split()[19]}"
    except OSError:
        return None


def host(url):
    return urlsplit(url).hostname


def entry(a):
    return {"id": a["id"], "scopes": [{"hostname": host(a["url"])}], "userContextId": 0,
            "startUrl": a["url"], "name": a["name"], "shortcutRelativePath": f"webapp-{a['slug']}.desktop"}


def merged(old, ours):
    """Keep the user's own taskbar tabs; drop old managed ones + unpinned strays shadowing our hosts."""
    hosts = {host(a["url"]) for a in ours}
    keep = lambda t: not t.get("shortcutRelativePath", "").startswith("webapp-") and not (
        "shortcutRelativePath" not in t and {s["hostname"] for s in t["scopes"]} & hosts)
    return [t for t in old if keep(t)] + [entry(a) for a in ours]


def read_json(path, default):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return default


def write_if_changed(path, text):
    if not path.exists() or path.read_text() != text:
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_name(path.name + ".tmp")
        tmp.write_text(text)
        os.replace(tmp, path)
        return True
    return False


def stale(prof, live, kind="ids"):
    """ids of our entries the running Zen (live) loaded in an older form, or not at all; kind "new": not at all, or at another host."""
    s = read_json(prof / STALE, {})
    return set(s.get(kind, [])) if live and s.get("zen") == live else set()


def sync(prof, live=None):
    reg = prof / "taskbartabs/taskbartabs.json"
    old = json.loads(reg.read_text())["taskbarTabs"] if reg.exists() else []
    ours = sorted(apps().values(), key=lambda a: a["slug"])
    tabs = merged(old, ours)
    was = {t["id"]: t for t in old}
    moved = {e["id"] for e in map(entry, ours) if was.get(e["id"]) != e}
    write_if_changed(prof / STALE, json.dumps({
        "zen": live, "ids": sorted(stale(prof, live) | moved) if live else [],
        "new": sorted(stale(prof, live, "new") | {e["id"] for e in map(entry, ours) if was.get(e["id"], {}).get("scopes") != e["scopes"]}) if live else []}) + "\n")
    changed = [n for n, c in [
        ("registry", write_if_changed(reg, json.dumps({"version": 1, "taskbarTabs": tabs}, indent=1) + "\n")),
    ] if c]
    userjs = prof / "user.js"
    if "browser.taskbarTabs.enabled" not in (userjs.read_text() if userjs.exists() else ""):
        with userjs.open("a") as f:
            f.write(PREF)
        changed.append("user.js")
    return changed


def notify(msg):
    subprocess.run(["@notify@", "-a", "Zen web apps", msg], check=False)


def main(argv):
    prof = profile()
    if prof is None:
        if not argv[1:2] or not argv[1].startswith("--"):
            notify("Zen is not here yet. Install it, open it once, then try again: flatpak install --user flathub app.zen_browser.zen")
        sys.exit("zen-webapp: no Zen profile (run Zen once)")
    live = zen()
    if argv[1:] == ["--sync"]:
        print("zen-webapp: synced", ", ".join(sync(prof, live)) or "nothing", "(Zen running: applies at its next start)" if live else "")
        return
    if argv[1:] == ["--pending"]:
        print(*(s for s, a in apps().items() if a["id"] in stale(prof, live)), sep="\n")
        return
    a = apps().get(argv[1]) if len(argv) == 2 else None
    if a is None:
        sys.exit("zen-webapp: no such web app (webapp list)")
    try:
        sync(prof, live)
    except Exception as e:  # never block the launch
        notify(f"sync failed: {e}")
    if a["id"] in stale(prof, live, "new"):
        notify(f"{a['name']}: an ordinary window for now → restart Zen once to make it an app")
        os.execvp("flatpak", ["flatpak", "run", APP, "-new-window", a["url"]])
    if a["id"] in stale(prof, live):
        notify(f"{a['name']}: added/changed since Zen started → restart Zen once to apply")
    os.execvp("flatpak", ["flatpak", "run", APP, "-taskbar-tab", a["id"], "-new-window", a["url"], "-container", "0"])


if __name__ == "__main__":
    main(sys.argv)
