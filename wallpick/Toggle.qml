// label + iOS-style switch; accent fill when on
import QtQuick

Row {
    id: t
    property string label: ""
    property bool checked: false
    signal toggled()
    spacing: 10
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: t.label
        font { family: Theme.ui; pixelSize: 14 }
        color: Theme.fg2
    }
    Rectangle {
        width: 44; height: 26; radius: 13
        color: t.checked ? Theme.accent : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
        Behavior on color { ColorAnimation { duration: 160 } }
        Rectangle {
            width: 22; height: 22; radius: 11
            y: 2; x: t.checked ? parent.width - width - 2 : 2
            color: "white"
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: t.toggled() }
    }
}
