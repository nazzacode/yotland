"""Yotland glass for Files (Nautilus), and only Files: a nautilus-python extension, so no other GTK app is touched.
Linked to ~/.local/share/nautilus-python/extensions/ (modules/desktops/hyprland.nix). Under Hyprland only: GNOME has no blur
behind windows, so there it stays stock. Hyprland blurs; this makes libadwaita's backgrounds transparent over one grey.
Follows, without a restart: ~/.local/state/yotland/glass.json (bin/glass-level: slider, wallpaper) · design.json (font, size,
corner) · accent.json (the wallpaper's one colour, bin/accent: folders, the sidebar's icons) · light/dark (libadwaita).
GNOME's own symbolic icons, sizes and spacing stay; folders are icons/Yotland-folders* (grey), dyed. `accent none` = grey."""
import json, os, re, shutil
from pathlib import Path

import gi
gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gdk, Gio, GLib, Gtk

STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "yotland"
TINT = {"light": "#f8f8fa", "dark": "#1c1c1e"}  # = design/legibility.py TINT
INK = {"light": ("#1c1c1e", "#333338"), "dark": ("#f2f2f5", "#dfdfe3")}  # text, second text = legibility.py FILES_INK
CALM = {"light": 0.22, "dark": 0.18}  # the colour was solved for thin letters; a folder is a large field: this much nearer to the glass
SOLID = 0.92  # no glass.json yet (first login): readable over anything


def read(name):
    try: return json.loads((STATE / name).read_text())
    except (OSError, ValueError): return {}


def dye(mode, colour, to=STATE / "files-icons", source=Path(GLib.get_user_data_dir()) / "icons"):
    """the folders in this colour, as an icon theme → its name. A name per colour: GTK reads a theme again only under a new one"""
    grey = "Yotland-folders" + ("-light" if mode == "light" else "")
    if not re.fullmatch("#[0-9a-fA-F]{6}", colour or ""): return grey
    part = lambda c: (int(c[i:i + 2], 16) for i in (1, 3, 5))
    colour = "#" + "".join(f"{round(a + (b - a) * CALM[mode]):02x}" for a, b in zip(part(colour), part(TINT[mode])))
    name = f"{grey}-{colour[1:]}"
    if not (to / name).exists():
        try:
            for old in to.glob(grey + "-[0-9a-f]*"): shutil.rmtree(old, ignore_errors=True)
            shutil.copytree(source / grey, to / (name + ".new"), dirs_exist_ok=True)
            for f in (to / (name + ".new")).rglob("*.svg"): f.write_text(re.sub('fill="#[0-9a-f]{6}"', f'fill="{colour}"', f.read_text()))
            (to / (name + ".new")).rename(to / name)
        except OSError: return grey
    return name


def css(mode, glass, design, accent=None):
    tier = glass.get(mode, {})
    tint = tier.get("tint", TINT[mode])
    r, g, b = (int(tint[i:i + 2], 16) for i in (1, 3, 5))
    a = max(0.0, min(1.0, float(tier.get("files", SOLID))))
    ink, soft = INK[mode]
    radius = int(design.get("radius", 8))
    font = str(design.get("font", "Inter")).replace('"', "")
    size = int(design.get("text", 15))
    colour = f"""
:root {{ --accent-bg-color: {accent}; --accent-color: {accent}; --accent-fg-color: {TINT["light" if mode == "light" else "dark"]}; }}
.sidebar-pane row image {{ color: {accent}; }}
""" if accent else ""
    return colour + f"""
:root {{
  --window-radius: {radius}px;
  --window-fg-color: {ink}; --view-fg-color: {ink}; --headerbar-fg-color: {ink}; --sidebar-fg-color: {ink};
  --view-bg-color: transparent;
  --headerbar-bg-color: transparent; --headerbar-backdrop-color: transparent;
  --headerbar-shade-color: transparent; --headerbar-darker-shade-color: transparent; --headerbar-border-color: transparent;
  --sidebar-bg-color: transparent; --sidebar-backdrop-color: transparent;
  --sidebar-shade-color: transparent; --sidebar-border-color: transparent;
  --dim-opacity: 100%;
}}
window, popover, tooltip {{ font-family: "{font}"; font-size: {size}px; }}
window.background {{ background-color: rgba({r}, {g}, {b}, {a:.3f}); color: {ink}; }}
window.csd {{ box-shadow: none; outline: none; }}  /* Hyprland draws the shadow and the rim; GTK's own would be blurred too */
.dim-label, .dimmed, columnview > header > button > box, columnview > header > button:hover > box {{ color: {soft}; opacity: 1; }}
editablelabel > stack > text {{ background-color: {tint}; }}  /* renaming in place: solid, not --view-bg-color */
/* no boxes, no lines. These two are Files' and GTK's own names: a GNOME update may rename them (the box comes back, no harm) */
.nautilus-pathbar {{ background-color: transparent; }}
.sidebar-pane separator {{ background: transparent; }}
"""


class Glass:
    def __init__(self):
        self.style = Adw.StyleManager.get_default()
        self.provider = Gtk.CssProvider()
        Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), self.provider, Gtk.STYLE_PROVIDER_PRIORITY_USER + 1)
        Gtk.IconTheme.get_for_display(Gdk.Display.get_default()).add_search_path(str(STATE / "files-icons"))
        self.style.connect("notify::dark", self.paint)
        STATE.mkdir(parents=True, exist_ok=True)
        self.watch = Gio.File.new_for_path(str(STATE)).monitor_directory(Gio.FileMonitorFlags.WATCH_MOVES, None)
        self.watch.connect("changed", self.changed)  # the folder: the files are replaced, not rewritten
        self.paint()

    def changed(self, _monitor, file, other, _event):
        if {f.get_basename() for f in (file, other) if f} & {"glass.json", "design.json", "accent.json"}: self.paint()

    def paint(self, *_):
        mode = "dark" if self.style.get_dark() else "light"
        self.provider.load_from_string(css(mode, read("glass.json"), read("design.json"), read("accent.json").get(mode)))
        # this process only: GTK ranks an app's own setting over the desktop's
        Gtk.Settings.get_default().props.gtk_icon_theme_name = dye(mode, read("accent.json").get(mode))


def start():
    global glass
    if Gdk.Display.get_default(): glass = Glass()
    return GLib.SOURCE_REMOVE


if "Hyprland" in os.environ.get("XDG_CURRENT_DESKTOP", ""):
    GLib.idle_add(start)
