// the ground of a card, menu or pill: tint over the compositor's blur, a light line along the top, no outline
import QtQuick

Rectangle {
    property real tint: 0.8
    radius: Tokens.radius
    color: Qt.rgba(Ink.base.r, Ink.base.g, Ink.base.b, tint)
    Rectangle {
        x: parent.radius * 0.7; width: parent.width - 2 * x; height: 1
        color: Qt.rgba(1, 1, 1, Ink.light ? 0.7 : 0.16)
    }
}
