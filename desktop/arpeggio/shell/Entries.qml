// the lines of the menu, column by column
import QtQuick

Row {
    id: g
    property var items: []
    property int rows: 4
    property int size: Theme.size
    property bool searching: false
    property bool direct: true
    property int sel: -1
    signal picked(var node)
    spacing: Math.round(size * 1.7)
    Repeater {
        model: Math.ceil(g.items.length / g.rows)
        Column {
            id: col
            required property int index
            function widest(what) { return Math.ceil(Math.max(0, ...Array.from(children).map(c => c[what] ?? 0))); }
            readonly property real keys: widest("keyNeeds")
            readonly property real lines: widest("needs")
            Repeater {
                model: g.items.slice(col.index * g.rows, (col.index + 1) * g.rows)
                Entry {
                    required property var modelData
                    required property int index
                    node: modelData
                    size: g.size
                    keyWidth: col.keys
                    width: col.lines
                    hot: g.searching && col.index * g.rows + index === g.sel
                    found: g.searching; direct: g.direct
                    keyText: (g.searching ? ["SPC", ...modelData.p.split("/")] : [modelData.k]).map(KeyData.word).join(" ")
                    onPicked: g.picked(modelData)
                }
            }
        }
    }
}
