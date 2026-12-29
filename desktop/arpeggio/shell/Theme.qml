pragma Singleton
// colours = DMS theme (dms-colors.json, regenerated on theme change) → apgo follows DMS live
import QtQuick
import Quickshell
import Quickshell.Io
import "ink.js" as Ink
import "ds" as Ds // the shared tokens (design/)

Singleton {
    id: root
    property var c: ({})
    property string mode: ""
    // text colours are nudged until they read on the card over anything: ink.js
    property real glass: 0.5 // bin/glass-level: 0 clear … 1 solid
    readonly property real tint: Ink.tint(glass)
    readonly property var grounds: Ink.grounds(base, tint, rawFg)
    function read(c) { const x = Ink.legible(c, grounds); return Qt.rgba(x.r, x.g, x.b, 1); }
    readonly property color rawFg: c.on_surface ?? "#e0e2e8"
    readonly property color rawAccent: c.primary ?? "#42a5f5"
    readonly property color rawFg2: c.on_surface_variant ?? "#c2c7cf"
    readonly property color rawDim: c.outline ?? "#8c9199"
    readonly property color rawBad: c.error ?? "#f2b8b5"
    readonly property color accent: read(rawAccent)
    readonly property color base: c.surface_container ?? "#101418"
    readonly property color fg: read(rawFg)
    readonly property color fg2: read(rawFg2)
    readonly property color dim: read(rawDim)
    readonly property color edge: c.outline_variant ?? "#42474e"
    readonly property color bad: read(rawBad)
    readonly property string mono: Ds.Tokens.mono
    readonly property string ui: Ds.Tokens.font
    readonly property int size: Ds.Tokens.text
    readonly property int radius: Ds.Tokens.radius
    readonly property color soft: Qt.tint(fg2, Qt.rgba(fg.r, fg.g, fg.b, 0.5)) // second voice on text-heavy cards: APCA >= 60 there, fg2 is 45-68
    // the letter menu stands on the same glass as every popup: solved per level in design/legibility.py › POPUP, read off here
    property var solved: ({})
    readonly property var now: solved[mode] ?? ({})
    function along(list) { const x = Math.max(0, Math.min(1, glass)) * (list.length - 1), i = Math.floor(x); return list[i] + ((list[i + 1] ?? list[i]) - list[i]) * (x - i); }
    readonly property real card: now.popup ? along(now.popup) : tint
    readonly property color ink: now.popup ? rawFg : fg
    readonly property color quiet: now.soft ? Qt.tint(rawFg2, Qt.rgba(rawFg.r, rawFg.g, rawFg.b, along(now.soft))) : fg2
    property var hint: ({}) // accent.json, bin/accent: the one colour for a hint
    readonly property color letter: hint[mode] ? Qt.color(hint[mode]) : ink // the letters to press
    function wash(a) { return Qt.rgba(fg.r, fg.g, fg.b, a); } // neutral fill, right way round in both modes

    // a still of a wallpaper: wallpick's thumbnail of a film, the one beside a shader, or the picture itself
    function still(f) {
        if (!f) return "";
        const film = /\.(mp4|webm|mkv|mov)$/i.test(f), cache = (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/wallpick/";
        return "file://" + encodeURI(film ? cache + Qt.md5(f).slice(0, 16) + ".jpg" : f.replace(/\.glsl$/, ".jpg")).replace(/[?#]/g, encodeURIComponent);
    }

    // the bottom edge (the shell's own settings): room the bar takes there (`bars edge bottom`), and a dock that never goes
    property int under: 0
    property bool dockStays: false
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/DankMaterialShell/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const s = JSON.parse(text()), b = s.barConfigs?.[0];
                root.under = Qt.binding(() => b?.position === 1 && (b.visible ?? true) ? Ds.Tokens.bar + Ds.Tokens.edge : 0);
                root.dockStays = (s.showDock ?? false) && !(s.dockSmartAutoHide ?? false) && !(s.dockAutoHide ?? false);
            } catch (e) { console.warn("settings.json:", e); } // half written: the next change brings the rest
        }
    }
    FileView { // no file = never changed → 0.5
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/glass-level"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { const l = parseFloat(text()); root.glass = isNaN(l) ? 0.5 : l; }
    }
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/glass.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.solved = JSON.parse(text()); } catch (e) { console.warn("glass.json:", e); } }
    }
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/accent.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.hint = JSON.parse(text()); } catch (e) { console.warn("accent.json:", e); } }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.cache/DankMaterialShell/dms-colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const j = JSON.parse(text());
                root.mode = j.mode;
                root.c = j.colors[j.mode] ?? j.colors.dark;
            } catch (e) { console.warn("apgo: bad dms-colors.json", e); }
        }
    }
}
