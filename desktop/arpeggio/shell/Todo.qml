// what is next, on the wallpaper of an empty workspace. Tasks and place come from bin/yot-todo; a click opens the task in Linear
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ds" as Ds

PanelWindow {
    id: win
    property bool empty: false // no window on the workspace in view
    property var what: ({})
    property var where: ({})
    property string look: "two" // two | now | one | all: bin/yot-todo look
    readonly property var parts: {
        const { now = [], next = [], later = [] } = what, first = [...now, ...next, ...later];
        if (look === "one") return first.length ? [["", first.slice(0, 1)]] : [];
        if (look === "now") return now.length ? [["", now]] : [];
        return [["Now", now], ["Next", next], ...(look === "all" ? [["Later", later]] : [])].filter(p => p[1].length);
    }
    readonly property bool on: empty && parts.length > 0 && where.side !== undefined
    readonly property bool dark: where.dark ?? false // dark letters
    readonly property color ink: dark ? "#1c1c1e" : "#f4f4f2"
    readonly property color veil: dark ? "#f4f4f2" : "#121216"
    readonly property bool left: where.side === "left"
    readonly property int size: Math.max(Ds.Tokens.title, Math.round((screen?.height ?? 1080) / (look === "one" ? 38 : 66))) // read from the chair, like the clock on the lock
    readonly property int row: Math.round(size * 1.6)
    readonly property string state: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/todo"

    visible: list.opacity > 0 || on
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "yotland:todo"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: win.on ? list : null }

    // its size decides where there is room for it. Counted, not measured: a hidden window lays nothing out
    readonly property int tall: parts.reduce((n, p) => n + (p[1].length + (p[0] ? 1 : 0)) * row, 0) + (parts.length - 1) * list.spacing
    readonly property string box: [win.screen?.width ?? 0, win.screen?.height ?? 0, list.width, tall].map(Math.round).join(" ")
    onBoxChanged: settle.restart()
    Component.onCompleted: settle.restart()
    Timer { id: settle; interval: 200; onTriggered: if (win.screen && parts.length && boxFile.text().trim() !== win.box) boxFile.setText(win.box + "\n") }
    FileView { id: boxFile; path: win.state + "-box"; printErrors: false; blockLoading: true }
    component Json: FileView {
        signal read(var data)
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { read(JSON.parse(text())); } catch (e) { console.warn(path + ":", e); } }
    }
    Json { path: win.state + ".json"; onRead: d => win.what = d }
    Json { path: win.state + "-look.json"; onRead: d => win.look = d.look ?? "two" }
    Json { path: win.state + "-place.json"; onRead: d => win.where = d }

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

    Column {
        id: list
        width: size * (look === "one" ? 18 : 20)
        x: win.left ? win.where.x ?? 0 : parent.width - width - (win.where.x ?? 0)
        y: win.where.y ?? 0
        spacing: Math.round(win.row * .5)
        opacity: win.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Ds.Tokens.calm; easing.type: Easing.OutCubic } }

        Repeater {
            model: win.parts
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
                        width: list.width
                        height: win.row
                        opacity: hover.hovered ? 1 : .94
                        Rectangle { // ring; half full = you are on it
                            id: ring
                            width: Math.round(win.size * .8); height: width; radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: "transparent"
                            border { width: 1.5; color: win.ink }
                            Item {
                                visible: task.modelData.on
                                clip: true
                                width: parent.width / 2 - 3; height: parent.height - 6
                                x: parent.width / 2; y: 3
                                Rectangle { x: -width / 2; width: parent.height; height: width; radius: width / 2; color: win.ink }
                            }
                        }
                        Words {
                            text: task.modelData.t
                            anchors { left: ring.right; leftMargin: win.size * .7; right: project.left; rightMargin: win.size }
                            height: parent.height
                            font.underline: hover.hovered
                        }
                        Words { id: project; text: task.modelData.p; small: true; anchors.right: parent.right; height: parent.height }
                        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Quickshell.execDetached(["xdg-open", task.modelData.url]) }
                    }
                }
            }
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
}
