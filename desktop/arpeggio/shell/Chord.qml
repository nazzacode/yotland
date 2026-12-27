// row of caps from KeyData.caps / rowCaps; empty text = gap between alternatives
import QtQuick

Row {
    id: c
    property var caps: []
    property real u: 1
    spacing: 3 * u
    Repeater {
        model: c.caps
        Cap { required property var modelData; u: c.u; text: modelData.text; dim: modelData.dim; opacity: text ? 1 : 0; width: text ? implicitWidth : 6 * u }
    }
}
