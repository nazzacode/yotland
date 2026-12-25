// small frosted pill on a card: "● Live" (moving) and/or "Current" (what livewall shows now)
import QtQuick

Rectangle {
    id: b
    property bool live: false
    property bool current: false
    width: row.width + 16; height: 22
    radius: height / 2
    color: Qt.rgba(0, 0, 0, 0.42)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.16)
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Rectangle {
            visible: b.live
            anchors.verticalCenter: parent.verticalCenter
            width: 6; height: 6; radius: 3
            color: "#ff6b5e"
        }
        Text {
            text: [b.live ? "Live" : "", b.current ? "Current" : ""].filter(s => s).join("  ·  ")
            font { family: Theme.ui; pixelSize: 11; weight: Font.DemiBold }
            color: "white"
        }
    }
}
