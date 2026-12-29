// the inside of a menu: rows (MenuRow) under each other, the edge round them. Its implicit size is the menu's size: as wide as the longest
// row, at least Tokens.menuWide, at most `most`; higher than `tallest` → it scrolls
import QtQuick

Item {
    id: m
    default property alias rows: col.data
    property real most: Infinity
    property real tallest: Infinity
    readonly property real widest: Math.max(0, ...Array.from(col.children, c => c.visible ? c.implicitWidth : 0))
    implicitWidth: Math.min(most, Math.max(Tokens.menuWide, widest + 2 * Tokens.menuEdge))
    implicitHeight: Math.min(tallest, col.implicitHeight + 2 * Tokens.menuEdge)
    function top() { view.contentY = 0; }
    function reach(row) { // the row under the keyboard, scrolled into sight
        if (row) view.contentY = Math.max(0, Math.min(row.y, Math.max(view.contentY, row.y + row.height - view.height)));
    }
    Flickable {
        id: view
        anchors { fill: parent; margins: Tokens.menuEdge }
        contentHeight: col.implicitHeight
        interactive: contentHeight > height + 0.5
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            readonly property bool icons: Array.from(children).some(c => c.visible && c.drawn) // rows without one leave its place free
            width: view.width
        }
    }
}
