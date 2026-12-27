// one strip, one choice. The chosen one is a lighter tile. model: ["All", "Videos"] or [{ text, note }]
import QtQuick

Rectangle {
    id: t
    property var model: []
    property int current: 0
    signal picked(int index)
    implicitHeight: Tokens.control
    implicitWidth: row.implicitWidth + 4
    radius: Tokens.inner + 2
    color: Ink.wash(Tokens.hover)
    Row {
        id: row
        x: 2; y: 2
        height: parent.height - 4
        Repeater {
            model: t.model
            Rectangle {
                id: one
                required property var modelData
                required property int index
                readonly property bool chosen: index === t.current
                height: row.height
                width: words.implicitWidth + 2 * Tokens.pad + 6
                radius: Tokens.inner
                color: Ink.wash(chosen ? Tokens.press : ma.containsMouse ? Tokens.hover : 0)
                Behavior on color { ColorAnimation { duration: Tokens.quick } }
                Row {
                    id: words
                    anchors.centerIn: parent
                    spacing: 6
                    Label { text: one.modelData.text ?? one.modelData; color: one.chosen ? Ink.fg : Ink.soft; font.weight: one.chosen ? Font.Medium : Font.Normal }
                    Label { visible: text !== ""; text: one.modelData.note ?? ""; soft: true; height: parent.height }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.picked(one.index) }
            }
        }
    }
}
