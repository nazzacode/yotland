// plain: faint fill. strong: ink fill, one per panel at most. icon only: leave text empty
import QtQuick

Rectangle {
    id: b
    property string text: ""
    property string icon: ""
    property bool strong: false
    property bool quiet: false // no fill until hovered
    property bool on: false // pressed-in state of a toggle button
    signal clicked()
    readonly property color over: strong ? Ink.base : Ink.fg
    implicitHeight: Tokens.control
    implicitWidth: text ? row.implicitWidth + 2 * Tokens.pad + 6 : implicitHeight
    radius: Tokens.inner
    color: strong ? Ink.wash(ma.pressed ? 0.75 : Tokens.ink)
         : Ink.wash((quiet && !on ? 0 : Tokens.fill) + (ma.pressed ? Tokens.press : ma.containsMouse ? Tokens.hover : 0))
    opacity: enabled ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: Tokens.quick } }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon { visible: b.icon !== ""; name: b.icon; filled: b.on; color: b.over; anchors.verticalCenter: parent.verticalCenter }
        Label { visible: b.text !== ""; text: b.text; color: b.over; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
