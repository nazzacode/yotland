// keycap: quiet fill, mono glyph. dim = a modifier, not the key itself
import QtQuick

Rectangle {
    id: cap
    property string text
    property bool dim: false
    property real u: 1
    implicitWidth: Math.max(implicitHeight, t.implicitWidth + 9 * u)
    implicitHeight: Math.round(20 * u)
    radius: 4 * u
    color: Theme.wash(dim ? 0.04 : 0.09)
    Text {
        id: t
        anchors.centerIn: parent
        text: cap.text
        font { family: Theme.mono; pixelSize: Math.round(12.5 * cap.u); features: ({ "zero": 1 }) }
        color: cap.dim ? Theme.soft : Theme.fg
    }
}
