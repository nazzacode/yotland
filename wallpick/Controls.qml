// filter segments · freeze switch. Drawn in the bar pill; a transparent twin in the main card layer takes the clicks
// (Hyprland routes the pointer only to the exclusive-keyboard layer, so the pill itself never gets them).
import QtQuick

Row {
    id: c
    property var filters: []
    property var walls: []
    property string filter: ""
    property bool frozen: false
    signal picked(string v)
    signal froze()
    spacing: 6
    Segmented {
        color: "transparent"; border.width: 0
        options: c.filters
        value: c.filter
        counts: c.filters.map(f => f[0] === "all" ? c.walls.length : c.walls.filter(w => w.kind === f[0]).length)
        onPicked: v => c.picked(v)
    }
    Rectangle { width: 1; height: 20; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.15) }
    Toggle {
        anchors.verticalCenter: parent.verticalCenter
        rightPadding: 6
        label: "Freeze"
        checked: c.frozen
        onToggled: c.froze()
    }
}
