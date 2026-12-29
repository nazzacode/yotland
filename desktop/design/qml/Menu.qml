// a menu on glass. model: [{ icon, text, note, on, bad }] or null for the line between two groups
import QtQuick

Glass {
    id: m
    property var model: []
    signal picked(int index)
    implicitWidth: list.implicitWidth
    implicitHeight: list.implicitHeight
    MenuList {
        id: list
        anchors.fill: parent
        Repeater {
            model: m.model
            MenuRow {
                required property var modelData
                required property int index
                rule: !modelData
                icon: modelData?.icon ?? ""
                text: modelData?.text ?? ""
                note: modelData?.note ?? ""
                lit: !!modelData?.on
                bad: !!modelData?.bad
                onClicked: m.picked(index)
            }
        }
    }
}
