// lines on glass. model: [{ icon, text, note, on }] or null for a separator
import QtQuick

Glass {
    id: m
    property var model: []
    signal picked(int index)
    implicitWidth: 240
    implicitHeight: col.implicitHeight + 2 * Tokens.gap
    Column {
        id: col
        x: Tokens.gap; y: Tokens.gap
        width: parent.width - 2 * x
        Repeater {
            model: m.model
            Loader {
                id: l
                required property var modelData
                required property int index
                width: col.width
                sourceComponent: modelData ? line : rule
                Component { id: line; Line { icon: l.modelData.icon ?? ""; text: l.modelData.text; note: l.modelData.note ?? ""; chosen: !!l.modelData.on; onClicked: m.picked(l.index) } }
                Component { id: rule; Item { implicitHeight: 9; Rectangle { width: parent.width; height: 1; y: 4; color: Ink.wash(Tokens.fill) } } }
            }
        }
    }
}
