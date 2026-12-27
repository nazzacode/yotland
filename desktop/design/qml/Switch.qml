// on = ink, off = faint. No accent colour. `clicked` is yours to answer: it does not flip itself
import QtQuick

Rectangle {
    id: s
    property bool on: false
    property bool live: true // false: drawn only, the owner handles the mouse
    signal clicked()
    implicitWidth: 2 * Math.round(15 * Tokens.k)
    implicitHeight: 2 * Math.round(9 * Tokens.k)
    radius: Math.min(height / 2, Tokens.radius * 0.75)
    color: Ink.wash(on ? Tokens.ink : ma.containsMouse ? Tokens.press + Tokens.hover : Tokens.press)
    opacity: enabled ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: Tokens.quick } }
    Rectangle {
        readonly property int inset: 3
        width: parent.height - 2 * inset; height: width
        radius: Math.max(2, parent.radius - inset + 0.5)
        x: s.on ? parent.width - width - inset : inset
        anchors.verticalCenter: parent.verticalCenter
        color: s.on ? Ink.base : Ink.wash(0.7)
        Behavior on x { NumberAnimation { duration: Tokens.quick; easing.type: Easing.OutCubic } }
    }
    MouseArea { id: ma; anchors.fill: parent; anchors.margins: -6; enabled: s.live; visible: s.live; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.clicked() }
}
