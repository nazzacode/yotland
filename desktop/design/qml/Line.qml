// one row of a list or menu: icon · text · note · whatever you put inside (right side)
import QtQuick

Rectangle {
    id: r
    property string icon: ""
    property string text: ""
    property string note: ""
    property bool chosen: false
    default property alias side: slot.data
    signal clicked()
    implicitWidth: 260
    implicitHeight: Tokens.row
    radius: Tokens.inner
    color: Ink.wash(chosen ? Tokens.fill : ma.containsMouse ? Tokens.hover : 0)
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: r.clicked() }
    Icon { id: ic; visible: r.icon !== ""; x: Tokens.pad; name: r.icon; filled: r.chosen; anchors.verticalCenter: parent.verticalCenter }
    Label {
        id: main
        anchors { left: r.icon ? ic.right : parent.left; leftMargin: Tokens.pad; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, slot.x - x - Tokens.pad)
        text: r.text
    }
    Label { anchors { left: main.right; leftMargin: Tokens.pad; right: slot.left; rightMargin: Tokens.pad; baseline: main.baseline } text: r.note; soft: true }
    Row { id: slot; anchors { right: parent.right; rightMargin: Tokens.pad; verticalCenter: parent.verticalCenter } spacing: Tokens.pad }
}
