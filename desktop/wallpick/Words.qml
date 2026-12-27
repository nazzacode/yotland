// the groups as plain words; the chosen one is brighter
import QtQuick

Row {
    id: s
    property var options: []   // [[value, label], …]
    property string value: ""
    signal picked(string v)
    spacing: Theme.px(18)
    Repeater {
        model: s.options
        Label {
            id: one
            required property var modelData
            readonly property bool chosen: modelData[0] === s.value
            text: modelData[1]
            font.pixelSize: Theme.px(16)
            color: Theme.ink(chosen ? 1 : ma.containsMouse ? 0.9 : 0.8)
            font.weight: chosen ? Font.DemiBold : Font.Normal
            Behavior on color { ColorAnimation { duration: 120 } }
            MouseArea { id: ma; anchors.fill: parent; anchors.margins: -Theme.px(6); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.picked(one.modelData[0]) }
        }
    }
}
