// a word with a switch behind it, drawn as Yotland's own (design/qml/Switch.qml): on = ink, off = faint
import QtQuick

Row {
    id: s
    property string text
    property bool on: false
    signal clicked()
    spacing: Theme.px(9)
    Label { anchors.verticalCenter: parent.verticalCenter; text: s.text; font.pixelSize: Theme.px(16); color: Theme.ink(s.on || ma.containsMouse ? 1 : 0.8) }
    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: 2 * Theme.px(15); height: 2 * Theme.px(9)
        radius: Math.min(height / 2, Theme.radius * 0.75)
        color: Theme.ink(s.on ? 0.88 : ma.containsMouse ? 0.32 : 0.24)
        Behavior on color { ColorAnimation { duration: 120 } }
        Rectangle {
            width: parent.height - 6; height: width
            radius: Math.max(2, parent.radius - 2.5)
            x: s.on ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            color: s.on ? Theme.base : Theme.ink(0.85)
            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
        MouseArea { id: ma; x: -track.x - 6; y: -9; width: s.width + 12; height: parent.height + 18; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.clicked() }
    }
}
