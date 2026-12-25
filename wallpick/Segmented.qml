// Apple-style segmented control: neutral glass track, sliding neutral thumb under the picked option (accent = text only)
import QtQuick

Rectangle {
    id: s
    property var options: []   // [[value, label], …]
    property var counts: []
    property string value: ""
    signal picked(string v)
    readonly property int sel: Math.max(0, options.findIndex(o => o[0] === value))
    width: row.width + 6; height: 35
    radius: height / 2
    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

    Rectangle { // thumb
        readonly property Item at: rep.itemAt(s.sel)
        x: 3 + (at?.x ?? 0); y: 3
        width: at?.width ?? 0; height: s.height - 6
        radius: height / 2
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }
    Row {
        id: row
        x: 3; y: 3
        Repeater {
            id: rep
            model: s.options
            Item {
                required property var modelData
                required property int index
                width: lab.width + 28; height: s.height - 6
                Row {
                    id: lab
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: modelData[1]
                        font { family: Theme.ui; pixelSize: 14; weight: index === s.sel ? Font.DemiBold : Font.Normal }
                        color: index === s.sel ? Theme.fg : Theme.fg2
                    }
                    Text {
                        text: s.counts[index] ?? ""
                        anchors.baseline: parent.children[0].baseline
                        font { family: Theme.ui; pixelSize: 11 }
                        color: Theme.dim
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: s.picked(modelData[0]) }
            }
        }
    }
}
