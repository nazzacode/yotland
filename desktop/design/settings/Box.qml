// a group of rows on one faint ground, its name above
import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Ds

Column {
    id: b
    property string name: ""
    default property alias rows: col.data
    width: parent?.width ?? 400
    spacing: Tokens.pad
    Label { visible: b.name !== ""; x: Tokens.rim; topPadding: Tokens.pad; text: b.name; soft: true }
    Rectangle {
        width: parent.width
        height: col.implicitHeight + 2 * Tokens.gap
        radius: Tokens.radius
        color: Ink.wash(Tokens.hover)
        Column { id: col; x: Tokens.gap; y: Tokens.gap; width: parent.width - 2 * Tokens.gap }
    }
}
