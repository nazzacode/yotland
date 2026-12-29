// what is chosen, and a list of the others
import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Ds

Rectangle {
    id: p
    required property var win
    property var words: []
    property int at: -1
    property string said: "" // when it is none of them
    signal picked(int i)
    function open() { win.pop(p, words, at, i => p.picked(i)); }
    anchors.verticalCenter: parent?.verticalCenter
    implicitWidth: row.implicitWidth + 2 * Tokens.pad
    implicitHeight: Tokens.control
    radius: Tokens.inner
    color: Ink.wash(ma.containsMouse ? Tokens.fill : 0)
    Row {
        id: row
        anchors.centerIn: parent
        spacing: Tokens.gap
        Label { anchors.verticalCenter: parent.verticalCenter; text: p.words[p.at] ?? p.said; color: ma.containsMouse ? Ink.fg : Ink.soft }
        Icon { anchors.verticalCenter: parent.verticalCenter; name: "keyboard_arrow_down"; size: Tokens.small; color: Ink.soft }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.open() }
}
