// what is next, on the wallpaper of every empty workspace, on every screen. An empty circle and a few words: no project, no status.
// Tasks and place come from bin/yot-todo; a click opens the task in Linear
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ds" as Ds

Scope {
    id: all
    property var empty: screen => false // no window on the workspace in view there
    property var what: ({})
    property var where: ({}) // "1920x1080" → { light, dark }: the place for light letters, for dark ones
    property string look: "two" // two | now | one | all: bin/yot-todo look
    property string long: "cut" // a task longer than the list: cut | wrap | faint, bin/yot-todo long
    readonly property var parts: {
        const { now = [], next = [], later = [] } = what, first = [...now, ...next, ...later];
        if (look === "one") return first.length ? [["", first.slice(0, 1)]] : [];
        if (look === "now") return now.length ? [["", now]] : [];
        return [["Now", now], ["Next", next], ...(look === "all" ? [["Later", later]] : [])].filter(p => p[1].length);
    }
    readonly property string state: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/todo"

    // its size decides where there is room for it: one line a screen
    readonly property string boxes: [...new Set(windows.instances.map(w => w.box))].sort().join("\n")
    onBoxesChanged: settle.restart()
    Timer { id: settle; interval: 200; running: true; onTriggered: if (all.parts.length && all.boxes && boxFile.text().trim() !== all.boxes) boxFile.setText(all.boxes + "\n") }
    FileView { id: boxFile; path: all.state + "-box"; printErrors: false; blockLoading: true }
    component Json: FileView {
        signal read(var data)
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { read(JSON.parse(text())); } catch (e) { console.warn(path + ":", e); } }
    }
    Json { path: all.state + ".json"; onRead: d => all.what = d }
    Json { path: all.state + "-look.json"; onRead: d => { all.look = d.look ?? "two"; all.long = d.long ?? "cut"; } }
    Json { path: all.state + "-place.json"; onRead: d => all.where = d }

    Variants {
        id: windows
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property bool dark: Ds.Tokens.barTone("right").dark // dark letters: whatever the bar has
            readonly property var where: all.where[`${modelData.width}x${modelData.height}`]?.[dark ? "dark" : "light"] ?? ({})
            readonly property bool on: all.empty(modelData) && all.parts.length > 0 && where.side !== undefined
            readonly property color ink: dark ? "#1c1c1e" : "#f4f4f2"
            readonly property color veil: dark ? "#f4f4f2" : "#121216"
            readonly property bool left: where.side === "left"
            readonly property int size: Math.max(Ds.Tokens.text, Math.round(modelData.height / (all.look === "one" ? 50 : 90))) // read from the chair, like the clock on the lock
            readonly property int row: Math.round(size * 1.6)
            readonly property int fits: 22 // letters on one line
            function lines(t) { return all.long === "cut" ? 1 : Math.min(2, Math.ceil(t.length / fits)); }
            // counted, not measured: a hidden window lays nothing out
            readonly property int tall: all.parts.reduce((n, p) => n + (p[0] ? row : 0) + p[1].reduce((m, t) => m + row + (lines(t.t) - 1) * Math.round(size * 1.3), 0), 0) + (all.parts.length - 1) * list.spacing
            readonly property string box: [modelData.width, modelData.height, list.width, tall].map(Math.round).join(" ")

            visible: list.opacity > 0 || on
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "yotland:todo"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region { item: win.on ? zone : null }

            // shade from the edge inwards, only as much as the letters need: no patch behind the words
            Rectangle {
                width: Math.min(parent.width, (list.width + (win.where.x ?? 0)) * 1.9)
                height: parent.height
                x: win.left ? 0 : parent.width - width
                opacity: list.opacity
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: win.left ? 0 : 1; color: Qt.alpha(win.veil, win.where.shade ?? 0) }
                    GradientStop { position: .5; color: Qt.alpha(win.veil, (win.where.shade ?? 0) * .85) }
                    GradientStop { position: win.left ? 1 : 0; color: Qt.alpha(win.veil, 0) }
                }
            }

            component Words: Text {
                property bool small: false
                color: win.ink
                opacity: small ? .8 : 1
                font { family: Ds.Tokens.font; pixelSize: small ? Math.round(win.size * .8) : win.size }
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            // the list and one line above it: point at it and that line says Hide
            Item {
                id: zone
                x: list.x; y: list.y - win.row; width: list.width; height: list.height + win.row
                HoverHandler { id: near }
                Words {
                    text: "Hide"; small: true
                    anchors.right: parent.right; height: win.row
                    opacity: near.hovered || over.hovered ? (away.hovered ? 1 : .7) : 0
                    font.underline: away.hovered
                    Behavior on opacity { NumberAnimation { duration: Ds.Tokens.quick } }
                    HoverHandler { id: away; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Quickshell.execDetached([Quickshell.shellDir + "/../../bin/yot-widgets", "hide", "todo"]) }
                }
            }

            Column {
                id: list
                width: Math.round(win.size * 13)
                x: win.left ? win.where.x ?? 0 : parent.width - width - (win.where.x ?? 0)
                y: win.where.y ?? 0
                spacing: Math.round(win.row * .5)
                opacity: win.on ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Ds.Tokens.calm; easing.type: Easing.OutCubic } }
                HoverHandler { id: over }

                Repeater {
                    model: all.parts
                    Column {
                        id: part
                        required property var modelData
                        width: list.width
                        Words { text: part.modelData[0]; small: true; height: visible ? win.row : 0; visible: text !== "" }
                        Repeater {
                            model: part.modelData[1]
                            Item {
                                id: task
                                required property var modelData
                                readonly property string t: modelData.t
                                width: list.width
                                height: win.row + (words.lineCount - 1) * Math.round(win.size * 1.3)
                                opacity: hover.hovered ? 1 : .94
                                Rectangle {
                                    id: ring
                                    y: Math.round((win.row - height) / 2)
                                    width: Math.round(win.size * .8); height: width; radius: width / 2
                                    color: "transparent"
                                    border { width: 1.5; color: win.ink }
                                }
                                Words {
                                    id: words
                                    text: all.long !== "faint" || task.t.length <= win.fits ? task.t // what is too much stands there, but faint
                                        : `${esc(task.t.slice(0, much))}<font color="${Qt.alpha(win.ink, .5)}">${esc(task.t.slice(much))}</font>`
                                    readonly property int much: task.t.lastIndexOf(" ", win.fits) + 1 || win.fits
                                    function esc(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;"); }
                                    textFormat: all.long === "faint" ? Text.StyledText : Text.PlainText
                                    wrapMode: all.long === "cut" ? Text.NoWrap : Text.Wrap
                                    maximumLineCount: all.long === "cut" ? 1 : 2
                                    lineHeightMode: Text.FixedHeight; lineHeight: Math.round(win.size * 1.3)
                                    x: Math.round(win.size * 1.5); width: parent.width - x
                                    y: Math.round((win.row - lineHeight) / 2)
                                    font.underline: hover.hovered
                                }
                                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Quickshell.execDetached(["xdg-open", task.modelData.url]) }
                            }
                        }
                    }
                }
            }
        }
    }
}
