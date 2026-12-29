// all of them, by what they are about, in as few columns as the height allows
import QtQuick
import "sheet.js" as Js

Row {
    id: c
    property var lit: e => true
    property real room: 1000
    property real tall: 600
    readonly property real air: 0.6 // between groups, in lines
    readonly property int most: tall / Fit.line
    readonly property var cols: {
        const high = c => c.reduce((n, g) => n + g.list.length + 1 + air, -air);
        let out = [];
        for (let n = 4; n <= 6; n++) { out = Js.columns(KeyData.groups, n, air); if (Math.max(...out.map(high)) <= most) break; }
        return out;
    }
    spacing: Theme.size * 2.2
    Repeater {
        model: c.cols
        Column {
            id: col
            required property var modelData
            property real keys: 0
            function measure() { let k = 0; for (const g of children) for (const l of g.children) k = Math.max(k, l.needs ?? 0); keys = Math.ceil(k); }
            Component.onCompleted: measure()
            spacing: c.air * Fit.line
            Repeater {
                model: col.modelData
                Column {
                    id: group
                    required property var modelData
                    SheetText { text: group.modelData.title; color: Theme.quiet; opacity: group.modelData.list.some(c.lit) ? 1 : 0.28; leftPadding: col.keys + Math.round(Theme.size * 0.7) }
                    Repeater {
                        model: group.modelData.list
                        SheetLine { required property var modelData; entry: modelData; lit: c.lit(modelData); keyWidth: col.keys; onNeedsChanged: col.measure() }
                    }
                }
            }
        }
    }
}
