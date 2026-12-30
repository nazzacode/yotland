// scrolling loudness meter (newest right): one sample per tick while `active`; `busy` = flat pulse (cleaning / asking)
// silent bars are dots (height = width), loud ones stretch into pills, as Spokenly / Handy
import QtQuick

Item {
    id: w
    property real level: 0
    property bool active: false
    property bool busy: false
    property color color: Ink.fg
    property int bars: 14
    property int barWidth: 3
    property int gap: 1
    property var hist: []

    implicitWidth: bars * (barWidth + gap) - gap
    width: implicitWidth
    implicitHeight: 20
    onActiveChanged: if (active) hist = []

    Timer {
        interval: 45; repeat: true; running: w.active || w.busy
        onTriggered: { const h = w.hist.slice(-(w.bars - 1)); h.push(w.busy ? 0 : w.level); w.hist = h; }
    }

    Row {
        id: row
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: w.gap
        Repeater {
            model: w.bars
            Rectangle {
                required property int index
                readonly property real v: Math.min(1, w.hist[index - (w.bars - w.hist.length)] ?? 0)
                anchors.verticalCenter: parent.verticalCenter
                width: w.barWidth; radius: w.barWidth / 2
                height: Math.max(w.barWidth, v * w.height)
                Behavior on height { NumberAnimation { duration: 60 } }
                color: w.color
                opacity: 0.35 + 0.65 * v
            }
        }
        SequentialAnimation on opacity {
            running: w.busy; loops: Animation.Infinite
            NumberAnimation { to: 0.3; duration: 450 }
            NumberAnimation { to: 1; duration: 450 }
            onRunningChanged: if (!running) row.opacity = 1
        }
    }
}
