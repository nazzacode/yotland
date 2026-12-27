pragma Singleton
// colours, font and sizes: ~/.config/wallpick/theme.json { "base", "fg", "fg2": "#…", "ui": font, "size": text px, "radius" } →
// Yotland's sizes → DankMaterialShell's colours → defaults. Files are followed live. Controls are one ink, no accent colour.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var own: ({})
    property var desk: ({}) // Yotland
    property var c: ({})    // DankMaterialShell
    readonly property color base: own.base ?? c.surface_container ?? "#1d1d1f"
    readonly property color fg: own.fg ?? c.on_surface ?? "#f2f2f5"
    readonly property color fg2: own.fg2 ?? c.on_surface_variant ?? "#b4b4bb"
    readonly property string ui: own.ui ?? desk.font ?? "Inter"
    readonly property int size: own.size ?? desk.text ?? 15
    readonly property int radius: own.radius ?? desk.radius ?? 8
    property real level: 0.5 // the glass slider: 0 clear … 1 solid
    readonly property real tint: 0.6 + 0.4 * Math.max(0, Math.min(1, level)) // never so clear that a word is lost
    readonly property real u: size / 15 // every other length grows with the text
    function px(n) { return Math.round(n * u); }
    function ink(a) { return Qt.rgba(fg.r, fg.g, fg.b, a); } // hover .05 · chosen .16 · on .88

    function parse(text, use) { try { use(JSON.parse(text)); } catch (e) { console.warn("wallpick: bad theme file", e); } }
    component File: FileView { watchChanges: true; printErrors: false; onFileChanged: reload() }
    File {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/wallpick/theme.json"
        onLoaded: root.parse(text(), j => root.own = j)
    }
    File {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/design.json"
        onLoaded: root.parse(text(), j => root.desk = j)
    }
    File {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/glass-level"
        onLoaded: { const l = parseFloat(text()); root.level = isNaN(l) ? 0.5 : l; }
    }
    File {
        path: Quickshell.env("HOME") + "/.cache/DankMaterialShell/dms-colors.json"
        onLoaded: root.parse(text(), j => root.c = j.colors[j.mode] ?? j.colors.dark)
    }
}
