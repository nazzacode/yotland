// a small switch on the card you face (snowflake, star); pressed in = on
import QtQuick

Rectangle {
    id: b
    property string glyph // Lucide
    property bool checked: false
    signal toggled()
    width: Theme.px(26); height: width
    radius: Math.max(2, Theme.radius - 3)
    color: checked ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(0, 0, 0, ma.containsMouse ? 0.62 : 0.42)
    Behavior on color { ColorAnimation { duration: 120 } }
    Label {
        anchors.centerIn: parent
        text: b.glyph
        font { family: "lucide"; pixelSize: Theme.px(15) }
        color: b.checked ? "#1d1d1f" : "white"
    }
    MouseArea { id: ma; anchors.fill: parent; anchors.margins: -Theme.px(4); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.toggled() }
}
