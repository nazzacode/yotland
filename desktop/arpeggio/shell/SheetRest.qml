// the few that need no Super, side by side
import QtQuick

Column {
    id: r
    property var lit: e => true
    property int columns: 3
    readonly property var list: KeyData.entries.filter(e => !e.sup)
    readonly property int rows: Math.ceil(list.length / columns)
    SheetText { text: "Or just"; color: Theme.quiet; opacity: r.list.some(r.lit) ? 1 : 0.28 }
    Row {
        spacing: Theme.size * 1.6
        Repeater {
            model: r.columns
            Column {
                id: col
                required property int index
                property real keys: 0
                function measure() { keys = Math.ceil(Math.max(0, ...Array.from(children).map(c => c.needs ?? 0))); }
                Component.onCompleted: measure()
                Repeater {
                    model: r.list.slice(col.index * r.rows, (col.index + 1) * r.rows)
                    SheetLine { required property var modelData; entry: modelData; lit: r.lit(modelData); keyWidth: col.keys; onNeedsChanged: col.measure() }
                }
            }
        }
    }
}
