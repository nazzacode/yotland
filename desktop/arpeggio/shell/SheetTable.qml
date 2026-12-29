// one line per key: alone, with Shift, with Ctrl, with Alt. Below: the few that need no Super
import QtQuick
import "ds" as Ds
import "sheet.js" as Js

Column {
    id: t
    property var lit: e => true
    readonly property var rows: Js.table(KeyData.entries)
    readonly property int gap: Math.round(Theme.size * 1.4)
    FontMetrics { id: bold; font { family: Theme.ui; pixelSize: Theme.size; weight: Font.Medium } }
    FontMetrics { id: plain; font { family: Theme.ui; pixelSize: Theme.size } }
    readonly property var stops: { // where each column begins
        const cell = es => es.reduce((n, e) => n + (e.part.length ? bold.advanceWidth(e.part.join(" ")) + Theme.size * 0.4 : 0) + plain.advanceWidth(e.say), 0) + Math.max(0, es.length - 1) * Theme.size * 0.9;
        const w = [Math.max(...rows.map(r => bold.advanceWidth(r.keys.join(" "))), 0), ...[0, 1, 2, 3].map(i => Math.max(plain.advanceWidth("Super Shift"), ...rows.map(r => cell(r.cells[i]))))];
        const out = [0, w[0] + Theme.size * 0.8];
        for (let i = 1; i < 5; i++) out.push(out[i] + w[i] + gap);
        return out.map(Math.ceil);
    }
    width: stops[5] - gap

    Item {
        width: parent.width; height: Fit.line
        Repeater {
            model: ["Super", "Super Shift", "Super Ctrl", "Super Alt"]
            SheetText { required property string modelData; required property int index; x: t.stops[index + 1]; text: modelData; color: Theme.quiet }
        }
    }
    Repeater {
        model: t.rows
        Item {
            id: row
            required property var modelData
            required property int index
            width: t.width; height: Fit.line
            Rectangle { anchors { fill: parent; leftMargin: -8; rightMargin: -8 } radius: Ds.Tokens.inner; color: Theme.wash(row.index % 2 ? 0 : Ds.Tokens.hover * 0.8) }
            SheetText { x: t.stops[1] - Theme.size * 0.8 - implicitWidth; text: row.modelData.keys.join(" "); font.weight: Font.Medium; opacity: row.modelData.cells.some(c => c.some(e => t.lit(e))) ? 1 : 0.28 }
            Repeater {
                model: row.modelData.cells
                Row {
                    id: cell
                    required property var modelData
                    required property int index
                    x: t.stops[index + 1]
                    spacing: Theme.size * 0.9
                    Repeater {
                        model: cell.modelData
                        Row {
                            id: one
                            required property var modelData
                            spacing: Theme.size * 0.4
                            opacity: t.lit(modelData) ? 1 : 0.28
                            SheetText { visible: text !== ""; text: one.modelData.part.join(" "); font.weight: Font.Medium }
                            SheetText { text: one.modelData.say }
                        }
                    }
                }
            }
        }
    }
    Item { width: 1; height: Fit.line * 0.5 }
    SheetRest { lit: t.lit }
}
