// one page of the letter menu: three rows, in the middle (Fit.qml). In search: the hits
import QtQuick
import "ds" as Ds

Ds.Glass {
    id: m
    property var node // the page
    property bool first: true // the page Super opens
    property var items: []
    property bool searching: false
    property string query: ""
    property int sel: 0
    property real room: 1000 // how wide it may be
    readonly property var exits: searching ? [] : Fit.exits(node, first)
    readonly property int rows: Fit.rows(items, exits, room - 2 * side, searching)
    readonly property int side: Theme.size - 2
    readonly property int rim: Ds.Tokens.pad - 1 // above and below
    signal picked(var node)
    signal out(string key)
    tint: Theme.card
    width: body.width + 2 * side
    height: body.height + 2 * rim
    Row {
        id: body
        x: m.side; y: m.rim
        spacing: Fit.gap
        Entries {
            visible: m.items.length > 0
            items: m.items; rows: m.rows
            searching: m.searching; sel: m.sel
            onPicked: n => m.picked(n)
        }
        Text {
            visible: m.searching && m.items.length === 0
            height: Fit.line
            verticalAlignment: Text.AlignVCenter
            text: m.query ? "no match" : "type to search every action"
            font { family: Theme.ui; pixelSize: Theme.size }
            color: Theme.quiet
        }
        Hints {
            visible: m.exits.length > 0
            exits: m.exits; rows: m.rows
            onPicked: k => m.out(k)
        }
    }
}
