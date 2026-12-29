// one setting: its name, and what sets it on the right
import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Ds

Rectangle {
    id: r
    property string text: ""
    property string note: ""
    property string icon: ""
    property bool lit: false // under the keyboard
    property bool live: false // the whole row can be pressed
    default property alias side: slot.data
    signal clicked()
    width: parent?.width ?? 400
    height: Math.round(40 * Tokens.k)
    radius: Tokens.inner
    color: Ink.wash(lit ? Tokens.fill : live && ma.containsMouse ? Tokens.hover : 0)
    MouseArea { id: ma; anchors.fill: parent; enabled: r.live; hoverEnabled: r.live; cursorShape: r.live ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: r.clicked() }
    Icon { id: ic; visible: r.icon !== ""; x: Tokens.pad; name: r.icon; anchors.verticalCenter: parent.verticalCenter }
    Label { id: name; x: r.icon ? ic.x + ic.width + Tokens.pad : Tokens.pad; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, slot.x - x - Tokens.pad); elide: Text.ElideRight; text: r.text }
    Label { anchors { left: name.right; leftMargin: Tokens.pad; right: slot.left; rightMargin: Tokens.pad; baseline: name.baseline } elide: Text.ElideRight; text: r.note; soft: true }
    Row { id: slot; anchors { right: parent.right; rightMargin: Tokens.pad; verticalCenter: parent.verticalCenter } spacing: Tokens.pad }
}
