pragma Singleton
// the colours: DMS theme (dms-colors.json), live. Inside DMS this file is replaced by ../dms/Ink.qml (same names, no file in between)
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: i
    property string force: "" // "dark" | "light": the design sheet's own preview
    property string live: "dark"
    property var all: ({})
    readonly property string mode: force || live
    readonly property var c: all[mode] ?? ({})
    readonly property bool light: mode === "light"
    readonly property color fg: c.on_surface ?? (light ? "#1d1d1f" : "#d4d6db")
    readonly property color soft: Qt.tint(c.on_surface_variant ?? (light ? "#6e6e73" : "#a1a1a6"), Qt.rgba(fg.r, fg.g, fg.b, 0.35)) // second voice
    readonly property color base: c.surface_container ?? (light ? "#f2f2f7" : "#1c1c1e")
    readonly property color accent: c.primary ?? (light ? "#4a76a8" : "#8fb1d9") // focus only
    readonly property color bad: c.error ?? (light ? "#c06a5a" : "#e09080")
    function wash(a) { return Qt.rgba(fg.r, fg.g, fg.b, a); }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/DankMaterialShell/dms-colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const j = JSON.parse(text());
                i.all = j.colors ?? {};
                i.live = j.mode ?? "dark";
            } catch (e) { console.warn("dms-colors.json:", e); }
        }
    }
}
