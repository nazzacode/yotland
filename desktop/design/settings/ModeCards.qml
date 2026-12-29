// light or dark, as they would look on this wallpaper
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.DankCommon.Common
import qs.DankCommon.Ds

Row {
    id: m
    required property var win
    required property var row
    readonly property string now: String(win.value(row) ?? "")
    property string wall: ""
    spacing: Tokens.rim * 2
    // wallpick's thumbnail of a film, the still beside a shader, or the picture itself (as arpeggio/shell/Theme.qml)
    function still(f) {
        if (!f) return "";
        const film = /\.(mp4|webm|mkv|mov)$/i.test(f), cache = (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/wallpick/";
        return "file://" + encodeURI(film ? cache + Qt.md5(f).slice(0, 16) + ".jpg" : f.replace(/\.glsl$/, ".jpg")).replace(/[?#]/g, encodeURIComponent);
    }
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/wallpick/current"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { const f = text().trim(); m.wall = still(f); }
    }
    Repeater {
        model: m.row.options
        Column {
            id: c
            required property var modelData
            readonly property bool light: modelData[0] === "light"
            readonly property bool on: m.now === modelData[0]
            readonly property color ground: light ? "#f2f2f7" : "#1c1c1e"
            readonly property color ink: light ? "#1c1c1e" : "#f2f2f5"
            width: (m.width - m.spacing) / 2
            spacing: Tokens.pad
            Item {
                width: parent.width; height: Math.round(width * 0.56)
                ClippingRectangle {
                    anchors { fill: parent; margins: 4 }
                    radius: Tokens.radius; color: c.ground
                    Image { anchors.fill: parent; source: m.wall; sourceSize.width: 640; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    Rectangle {
                        anchors { fill: parent; leftMargin: parent.width * 0.16; rightMargin: parent.width * 0.16; topMargin: parent.height * 0.2; bottomMargin: parent.height * 0.2 }
                        radius: Tokens.inner; color: Qt.rgba(c.ground.r, c.ground.g, c.ground.b, 0.82)
                        Column {
                            x: parent.width * 0.08; y: parent.height * 0.15; spacing: parent.height * 0.09
                            Repeater { model: [0.34, 0.78, 0.7, 0.5]; Rectangle { required property real modelData; required property int index; width: c.width * 0.56 * modelData; height: index ? 4 : 7; radius: 2; color: c.ink; opacity: index ? 0.35 : 0.85 } }
                        }
                    }
                }
                Rectangle { anchors.fill: parent; radius: Tokens.radius + 4; color: "transparent"; border { width: 2; color: Ink.wash(c.on ? Tokens.ink : ma.containsMouse ? Tokens.press : 0) } }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: m.win.put(m.row, c.modelData[0]) }
            }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: c.modelData[1]; color: c.on ? Ink.fg : Ink.soft }
        }
    }
}
