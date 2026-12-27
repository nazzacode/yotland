pragma Singleton
// the numbers: ~/.local/state/yotland/design.json, written by bin/design from tokens.json × your size. Missing → defaults below
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: t
    property var d: ({})
    readonly property real k: d.size ?? 1
    readonly property int text: d.text ?? 15
    readonly property int label: d.label ?? 17 // the bar is read from further away than a menu
    readonly property int small: Math.round(text * 0.85)
    readonly property int title: Math.round(text * 1.25)
    readonly property int icon: d.icon ?? 18
    readonly property int bar: d.bar ?? 28
    readonly property int tab: d.tab ?? 28
    readonly property int row: 2 * Math.round(15 * k) // one line in a list or menu
    readonly property int panel: Math.round(text * 17) // width of every small panel under the bar
    readonly property int control: 2 * Math.round(14 * k) // button, field, tab strip
    readonly property int pad: d.pad ?? 8
    readonly property int rim: Math.round(pad * 1.4) // a card's edge to its ink, the same on all four sides
    readonly property int gap: d.gap ?? 4
    readonly property int edge: d.edge ?? 4 // bar and dock to the screen edge
    readonly property int dock: d.dock ?? 36 // an icon in the dock
    readonly property int lift: d.lift ?? 12 // air under the dock, and around its icons
    readonly property real rest: d.rest ?? 0.88 // how strong a dock icon is while its program is not running; its colour follows
    readonly property int radius: d.radius ?? 8
    readonly property int inner: Math.max(2, radius - 3) // inside a card or strip
    // one ink over glass, by strength
    readonly property real hover: d.hover ?? 0.05
    readonly property real fill: d.fill ?? 0.10 // selected row, plain button, slider track
    readonly property real press: d.press ?? 0.16 // pressed, switch that is off
    readonly property real ink: d.ink ?? 0.88 // slider fill, switch that is on
    readonly property string font: d.font ?? "Radio Canada"
    readonly property string mono: d.mono ?? "JetBrainsMono Nerd Font"
    readonly property int quick: 120 // ms
    readonly property int calm: 220 // light to dark, one page to the next
    // what the bar shows: ~/.local/state/yotland/bar.json, set by `bars set ws|shade …`
    property var bar_: ({})
    readonly property string ws: bar_.ws ?? "words" // words | strip | boxes | outlines
    readonly property string back: bar_.shade ?? "fade" // behind the plain bar: none | fade | glass | islands

    // letters of the plain bar, measured on the wallpaper by bin/bar-ink
    property var ink_: ({})
    readonly property bool barDark: ink_.dark ?? false
    readonly property real barShade: back === "fade" ? ink_.shade ?? 0 : 0 // the strip behind the bar, 0 … 0.5
    readonly property color barTint: { const [r, g, b] = ink_.tint ?? [16, 16, 20]; return Qt.rgba(r / 255, g / 255, b / 255, 1); }
    readonly property real dockShade: ink_.dock?.shade ?? 0.2 // its sister under the dock, never none
    readonly property real dockSoft: ink_.dock?.soft ?? 0 // more of it in the shape of the icons
    readonly property real dockTone: ink_.dock?.tone ?? 0 // light (+) or ink (-) in the icons themselves
    readonly property var dockBright: ink_.dock?.bright // a white picture; undefined = not measured yet
    readonly property color dockEven: { const [r, g, b, a] = ink_.dock?.even ? [...ink_.dock.even, 255] : [0, 0, 0, 0]; return Qt.rgba(r / 255, g / 255, b / 255, a / 255); } // the picture there, strip and all, as one colour
    readonly property color dockTint: { const [r, g, b] = ink_.dock?.tint ?? [16, 16, 20]; return Qt.rgba(r / 255, g / 255, b / 255, 1); }
    readonly property var word_: back === "none" ? ink_.bare ?? {} : plate ? {} : ink_ // the shade in the shape of the workspace letters
    readonly property real barSoft: word_.soft ?? 0
    readonly property color barHalo: { const [r, g, b] = word_.halo ?? word_.tint ?? [16, 16, 20]; return Qt.rgba(r / 255, g / 255, b / 255, 1); }
    readonly property bool plate: back === "glass" || back === "islands" // grey glass: light letters in dark mode, dark ones in light
    readonly property var barPlate: ink_.plate ?? ({ dark: 0.6, light: 0.56 }) // how thick, by mode
    function barTone(part) { return (back === "none" ? ink_.bare?.[part] : ink_[part]) ?? { dark: barDark }; } // left | mid | right

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/ink.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { t.ink_ = JSON.parse(text()); } catch (e) { console.warn("ink.json:", e); } }
    }

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/bar.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { t.bar_ = JSON.parse(text()); } catch (e) { console.warn("bar.json:", e); } }
    }

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/design.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { t.d = JSON.parse(text()); } catch (e) { console.warn("design.json:", e); } }
    }
}
