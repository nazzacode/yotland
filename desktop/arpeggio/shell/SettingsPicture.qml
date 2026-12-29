// a small desktop, drawn from the settings themselves: values = { id: value } (settings.json), view = what to look at.
// Drawn, not photographed: it is never out of date and shows a value before you choose it
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "ds" as Ds

Item {
    id: p
    property string view: "all"
    property var values: ({})
    readonly property int radius: Ds.Tokens.inner
    readonly property var v: values
    readonly property bool light: v.mode === "light"
    readonly property color ground: light ? "#f2f2f4" : "#1c1c1e"
    readonly property color ink: light ? "#1d1d1f" : "#e4e4e6"
    readonly property real thick: .3 + .65 * Number(v.glass ?? .5)
    readonly property real size: Number(v.size ?? 1)
    readonly property real corner: Number(v.corner ?? 8)
    readonly property bool todos: view === "todo"
    readonly property bool lock: view === "lock"
    readonly property bool window: ["window", "all", "right", "middle", "terminal", "note", "keys"].includes(view) || view === "docked" && v.docked === "always" // else an empty desktop
    readonly property var close: ({ right: [1, 0, 2.3], middle: [.5, 0, 1.6], note: [1, 0, 1.7], todo: [1, 0, 1.6], dock: [.5, 1, 1.9], terminal: [.5, .5, 1.3], window: [.5, .5, 1.25] })[view] ?? [.5, .5, 1] // x, y, how near

    component T: Text { font { family: p.v.font ?? Ds.Tokens.font; pixelSize: 15 * p.size } color: p.ink; renderType: Text.CurveRendering }
    component Wall: T { // letters on the wallpaper, as bin/bar-ink measured them
        property string part: "mid"
        color: Ds.Tokens.barTone(part).dark ? "#1c1c1e" : "#f4f4f2"
        font.pixelSize: 16 * p.size
    }
    component Glass: ClippingRectangle { // frosted: the wallpaper under it, out of focus
        id: glass
        property real thick: p.thick
        radius: p.corner
        color: "transparent"
        MultiEffect { x: -glass.x; y: -glass.y; width: wall.width; height: wall.height; source: wall; autoPaddingEnabled: false; blurEnabled: true; blur: 1; blurMax: 48 }
        Rectangle { anchors.fill: parent; radius: glass.radius; color: Qt.alpha(p.ground, glass.thick); border { width: 1; color: Qt.alpha(p.ink, .15) } }
    }
    component Bars: Row { // text one does not read
        id: bars
        property var widths: []
        property real h: 6
        spacing: 8
        Repeater { model: bars.widths; Rectangle { required property var modelData; width: modelData; height: bars.h; radius: h / 2; color: Qt.alpha(p.ink, .28) } }
    }

    Rectangle { anchors.fill: parent; radius: p.radius; color: p.ground }
    ClippingRectangle {
        id: clipped
        anchors.fill: parent
        radius: p.radius
        color: "transparent"

        Item {
            id: desk
            width: 960; height: 540
            readonly property real near: clipped.width / width * p.close[2]
            scale: near
            transformOrigin: Item.TopLeft
            x: (clipped.width - width * near) * p.close[0]
            y: (clipped.height - height * near) * p.close[1]

            Image {
                id: wall
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(960, 600)
                source: Theme.still(String(p.v.wallpaper ?? ""))
            }

            // ---- top bar
            Item {
                id: bar
                visible: p.v.top !== "hide" && !p.lock && p.view !== "about"
                readonly property bool pills: p.v.style === "pills"
                readonly property bool low: p.v.place === "bottom"
                readonly property string back: pills ? "" : p.v.back ?? "fade"
                readonly property bool plate: pills || back === "glass" || back === "islands"
                width: parent.width; height: Number(p.v.bar ?? 28); y: low ? 540 - height - 4 : 4
                component Pill: Rectangle {
                    default property alias parts: inside.data
                    height: bar.height; width: inside.width + 20
                    radius: Math.min(p.corner, height / 2)
                    color: bar.pills || bar.back === "islands" ? Qt.alpha(p.ground, p.thick) : "transparent"
                    Row { id: inside; x: 10; height: parent.height; spacing: 12 }
                }
                component Say: Wall { anchors.verticalCenter: parent?.verticalCenter; Binding on color { when: bar.plate; value: p.ink } }
                Rectangle { // the shade behind plain letters
                    visible: bar.back === "fade"
                    y: bar.low ? -10 : -4; width: parent.width; height: parent.height + 14
                    rotation: bar.low ? 180 : 0
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.alpha(Ds.Tokens.barTint, Ds.Tokens.barShade) }
                        GradientStop { position: 1; color: Qt.alpha(Ds.Tokens.barTint, 0) }
                    }
                }
                Rectangle { visible: bar.back === "glass"; y: bar.low ? 0 : -4; width: parent.width; height: parent.height + 4; color: Qt.alpha(p.ground, p.thick) }
                Pill { x: 4; Ds.Knot { anchors.verticalCenter: parent?.verticalCenter; size: 19 * p.size; color: clock.color } Say { id: clock; part: "left"; text: "07:42" } Say { part: "left"; text: "Sat 26 Dec" } }
                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    readonly property bool cells: p.v.ws === "strip" || p.v.ws === "boxes"
                    Row {
                        visible: parent.parent.cells
                        anchors.verticalCenter: parent?.verticalCenter
                        spacing: p.v.ws === "boxes" ? 5 : -1
                        Repeater {
                            model: parent.visible ? Number(p.v.spaces ?? 12) : 0
                            Rectangle {
                                required property int index
                                width: Math.max(cell.width + 12, 26); height: bar.height - 6; radius: p.v.ws === "boxes" ? 5 : 0
                                color: Qt.alpha(clock.color, index === 1 ? .25 : 0)
                                border { width: 1; color: Qt.alpha(clock.color, .4) }
                                Say { id: cell; anchors.horizontalCenter: parent.horizontalCenter; text: parent.index.toString(16) + ["", " code", " web", " mail"].concat(Array(12).fill(""))[parent.index] }
                            }
                        }
                    }
                    Repeater {
                        model: (p.v.ws ?? "words") === "words" ? Number(p.v.spaces ?? 12) : 0
                        Say { required property int index; text: index.toString(16) + ["", " code", " web", " mail"].concat(Array(12).fill(""))[index]; opacity: index === 1 ? 1 : .62; font.weight: index === 1 ? Font.DemiBold : Font.Normal }
                    }
                    Repeater {
                        model: p.v.ws === "outlines" ? Number(p.v.spaces ?? 12) : 0
                        Rectangle {
                            id: mini
                            required property int index
                            readonly property int n: [1, 2, 1, 1, 2, 0][index % 6]
                            anchors.verticalCenter: parent?.verticalCenter
                            width: 26 * p.size; height: 16 * p.size; radius: 3; color: "transparent"
                            border { width: 1; color: Qt.alpha(clock.color, index === 1 ? .95 : .45) }
                            Row { x: 3; y: 3; spacing: 2; Repeater { model: mini.n; Rectangle { width: (mini.width - 6 - 2 * (mini.n - 1)) / mini.n; height: mini.height - 6; radius: 1; color: Qt.alpha(clock.color, mini.index === 1 ? .8 : .35) } } }
                        }
                    }
                }
                Pill {
                    anchors { right: parent.right; rightMargin: 4 }
                    Row { anchors.verticalCenter: parent?.verticalCenter; spacing: 2; Repeater { model: [9, 14, 7, 11]; Rectangle { required property var modelData; anchors.verticalCenter: parent?.verticalCenter; width: 3; height: modelData * p.size; radius: 1.5; color: clock.color } } }
                    Say { part: "right"; text: "64%" }
                }
            }

            // ---- a window with its tabs
            Glass {
                visible: p.window
                x: 130; y: 74; width: 700; height: 390
                Row {
                    id: tabs
                    x: 6; y: 6; spacing: 4
                    visible: p.view !== "terminal"
                    Repeater {
                        model: ["Letter", "Reading list", "Map"]
                        Rectangle {
                            required property string modelData
                            required property int index
                            width: (700 - 20) / 3; height: Number(p.v.tab ?? 28)
                            radius: Math.max(0, p.corner - 3)
                            color: Qt.alpha(p.ink, index ? .04 : .13)
                            T { anchors.centerIn: parent; text: parent.modelData; opacity: parent.index ? .65 : 1 }
                        }
                    }
                }
                Column {
                    visible: p.view !== "terminal"
                    x: 34; y: tabs.y + tabs.height + 26; spacing: 15
                    T { text: "The harbour in winter"; font.pixelSize: 25 * p.size }
                    T { width: 610; wrapMode: Text.WordWrap; lineHeight: 1.35; text: "We walked out along the pier before breakfast. The ice had come in overnight and the boats stood quite still in it, 14 of them, each with a little snow on the rail." }
                    Bars { widths: [180, 260, 120] }
                    Bars { widths: [240, 90, 190] }
                    Bars { widths: [130, 210] }
                }
                Column { // a terminal
                    visible: p.view === "terminal"
                    x: 30; y: 28; spacing: 12
                    component M: Text { font { family: Ds.Tokens.mono; pixelSize: 15 * p.size } color: p.ink; renderType: Text.CurveRendering }
                    Row { spacing: 18; Ds.Knot { size: 62; color: p.ink } Column { anchors.verticalCenter: parent.verticalCenter; spacing: 6; M { text: "Yotland"; font.weight: Font.Bold } M { text: "Year of the Linux and NixOS Desktop"; opacity: .7 } } }
                    M { visible: p.v.quote === "on"; width: 620; wrapMode: Text.WordWrap; text: "\n“The mind is its own place.”\n  John Milton, Paradise Lost" }
                    M { text: "\n~ ❯ " }
                }
            }

            // ---- a message
            Glass {
                visible: p.view === "note" && p.v.quiet !== "enableDoNotDisturbIndefinitely"
                x: 960 - width - 10; y: 44; width: 330; height: 74
                thick: Math.max(.75, p.thick)
                Column { x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 5; T { text: "Calendar"; font.weight: Font.DemiBold } T { text: "Lunch at one"; opacity: .8 } }
            }

            // ---- to-dos
            Column {
                visible: p.todos && p.v.todo !== "off"
                anchors { right: parent.right; rightMargin: 34 }
                y: 58; spacing: 9
                readonly property var parts: ({ one: [["", ["Send the invoice"]]], now: [["", ["Send the invoice", "Call the carpenter"]]],
                    all: [["Now", ["Send the invoice", "Call the carpenter"]], ["Next", ["Book the ferry"]], ["Later", ["Sort the photographs"]]] })[p.v.todolook] ?? [["Now", ["Send the invoice", "Call the carpenter"]], ["Next", ["Book the ferry"]]]
                Repeater {
                    model: parent.parts
                    Column {
                        id: part
                        required property var modelData
                        spacing: 5
                        Wall { visible: !!text; part: "right"; text: part.modelData[0]; opacity: .65; font.pixelSize: 14 }
                        Repeater { model: part.modelData[1]; Wall { required property string modelData; part: "right"; text: modelData; font.pixelSize: p.v.todolook === "one" ? 28 : 18 } }
                    }
                }
            }

            // ---- dock: on an empty desktop
            Item {
                id: dock
                visible: (!p.window || p.view === "docked") && p.v.docked !== "never" && !["lock", "icons", "about"].includes(p.view)
                readonly property real s: 40 * p.size
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 + (bar.low ? bar.height + 4 : 0) }
                width: icons.width; height: s
                Row {
                    id: icons
                    spacing: 13
                    Repeater {
                        model: p.v.dock === "apps" ? [0, 1, 2, 3] : [0, 1, 1, 1, 2, 3]
                        Item {
                            required property int modelData
                            width: dock.s; height: dock.s
                            Image { anchors.fill: parent; sourceSize: Qt.size(128, 128); source: p.logo(p.known[parent.modelData]); opacity: parent.modelData < 3 ? 1 : Ds.Tokens.rest }
                        }
                    }
                }
            }
            Grid { // the app icons by themselves
                visible: p.view === "icons"
                anchors.centerIn: parent
                columns: 6; spacing: 46
                Repeater { model: p.view === "icons" ? p.known.slice(0, 12) : []; Image { required property string modelData; width: 84; height: 84; sourceSize: Qt.size(256, 256); source: p.logo(modelData) } }
            }

            // ---- lock
            Item { // Modules/Lock: time high in the middle, password low, what plays bottom left
                id: locked
                visible: p.lock
                anchors.fill: parent
                readonly property real u: width / 100
                readonly property var clock: p.locks.clock ?? { dark: false, veil: .2 }
                readonly property color letters: clock.dark ? "#1a1a1a" : "#f2f2f2"
                readonly property color corner: p.locks.corner?.dark ? "#1a1a1a" : "#f2f2f2"
                Rectangle { anchors.fill: parent; color: Qt.alpha(locked.clock.dark ? "white" : "black", locked.clock.veil) }
                T {
                    id: time
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: locked.u * 8.3 - (fm.ascent - fm.capitalHeight)
                    text: "07:42"; color: locked.letters
                    font { pixelSize: locked.u * 14.5; weight: Font.Light; letterSpacing: -locked.u * .5 }
                    FontMetrics { id: fm; font: time.font }
                }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: locked.u * 21.6; text: "Saturday 26 December"; color: locked.letters; font.pixelSize: locked.u * 1.5 }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - locked.u * 5.4 - height; width: 190; height: 27
                    radius: Math.min(p.corner, height / 2)
                    color: Qt.rgba(.11, .11, .118, p.locks.box ?? .66)
                    border { width: 1; color: Qt.rgba(1, 1, 1, .13) }
                    T { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "Password"; color: "#f2f2f2"; opacity: .7; font.pixelSize: 13 }
                }
                Row {
                    visible: p.v.lockmusic === "true"
                    x: locked.u * 3.4; anchors { bottom: parent.bottom; bottomMargin: locked.u * 3.2 }
                    spacing: 10
                    Rectangle { width: 38; height: 38; radius: p.radius; color: Qt.alpha(locked.corner, .25); anchors.verticalCenter: parent.verticalCenter }
                    Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2; T { text: "Clair de lune"; color: locked.corner; font.pixelSize: 14 } T { text: "Claude Debussy"; color: locked.corner; opacity: .8; font.pixelSize: 14 } }
                }
            }

            // ---- keys, about
            Glass { visible: p.view === "keys"; x: 190; y: 94; width: 580; height: keys.height + 68; thick: .95 }
            Column {
                id: keys
                visible: p.view === "keys"
                x: 230; y: 128; spacing: 14
                Repeater {
                    model: [["Super D", "launcher"], ["Super O", "overview"], ["Super H J K L", "to the next window"], ["Super W", "wallpaper"], ["Super /", "all keys"]]
                    Row { id: key; required property var modelData; spacing: 20; Rectangle { width: 170; height: 28; radius: 4; color: Qt.alpha(p.ink, .09); T { anchors.centerIn: parent; text: key.modelData[0] } } T { anchors.verticalCenter: parent.verticalCenter; text: key.modelData[1] } }
                }
            }
            Rectangle { anchors.fill: parent; visible: p.view === "about"; color: Qt.alpha(p.ground, .8) }
            Column {
                visible: p.view === "about"
                anchors.centerIn: parent; spacing: 22
                Ds.Knot { anchors.horizontalCenter: parent.horizontalCenter; size: 170; color: p.ink }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: "Yotland " + (p.v.version ?? ""); font.pixelSize: 26 }
                Grid { // what the logo menu used to say in one line
                    anchors.horizontalCenter: parent.horizontalCenter; columns: 2; columnSpacing: 28; rowSpacing: 8
                    Repeater {
                        model: ["Computer", p.v.computer ?? "", "Memory", p.v.memory ?? "", "Free space", p.v.disk ?? ""]
                        T { required property string modelData; required property int index; text: modelData; opacity: index % 2 ? 1 : .6; font.pixelSize: 18 }
                    }
                }
            }
        }
    }
    Rectangle { anchors.fill: parent; radius: p.radius; color: "transparent"; border { width: 1; color: Ds.Ink.wash(.1) } }

    // which letters read on this wallpaper when locked (bin/lock-picture)
    property var locks: ({})
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/lock.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { p.locks = JSON.parse(text()); } catch (e) { console.warn("lock.json:", e); } }
    }
    // logos as the dock shows them (yot-logos), for a bright or a dark wallpaper; or the apps' own
    property var map: ({})
    readonly property var known: ["firefox", "com.mitchellh.ghostty", "spotify-client", "org.gnome.Nautilus", "vscode", "obsidian", "gimp", "blender", "org.gnome.Calculator", "vlc", "chromium", "btop", "Alacritty", "htop"].filter(n => n in (map.dark ?? {})).concat(Array(4).fill("application-x-executable"))
    function logo(name) {
        const f = v.icons === "off" ? "" : map[Ds.Tokens.dockBright ? "light" : "dark"]?.[name];
        return f ? "file://" + f : Quickshell.iconPath(name, "application-x-executable");
    }
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/icons/map.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { p.map = JSON.parse(text()); } catch (e) { console.warn("icons:", e); } }
    }
}
