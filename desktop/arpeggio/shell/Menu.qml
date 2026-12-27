// one page of the letter menu: its lines in two columns, under them the keys that lead out. In search: the hits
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
    property bool direct: true
    property int size: Theme.size
    property int rows: searching ? Math.max(1, Math.min(6, items.length)) : Math.max(1, Math.ceil(items.length / 2))
    property int pad: Math.round(size * 0.8) // the same on all four sides
    signal picked(var node)
    signal out(string key)
    tint: Theme.card
    width: body.width + 2 * pad
    height: body.height + 2 * pad
    Column {
        id: body
        x: m.pad; y: m.pad
        spacing: Math.round(m.size * 0.6)
        Entries {
            visible: m.items.length > 0
            items: m.items; rows: m.rows; size: m.size
            searching: m.searching; sel: m.sel; direct: m.direct
            onPicked: n => m.picked(n)
        }
        Text {
            visible: m.searching && m.items.length === 0
            text: m.query ? "no match" : "type to search every action"
            font { family: Theme.ui; pixelSize: m.size }
            color: Theme.quiet
        }
        Hints {
            visible: !m.searching
            node: m.node; first: m.first; size: Math.round(m.size * 0.8)
            onPicked: k => m.out(k)
        }
    }
}
