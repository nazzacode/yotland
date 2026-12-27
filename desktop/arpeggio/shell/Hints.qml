// the last line of the menu: the keys that lead out of this page, only those that do something here
import QtQuick

Row {
    id: h
    property var node // the page
    property bool first: true // the page Super opens
    property int size: Math.round(Theme.size * 0.8)
    signal picked(string key)
    readonly property var keys: {
        const has = k => (node?.kids ?? []).some(n => n.k === k);
        return [
            first && has("space") && ["space", "apps"],
            !first && ["⌫", "back"],
            node?.sticky && ["↵", "done"], // a page that stays open
            !has("/") && ["/", "search"],
            ["esc", ""],
        ].filter(Boolean);
    }
    spacing: Math.round(size * 1.1)
    Repeater {
        model: h.keys
        Text {
            required property var modelData
            text: modelData.join(" ").trim()
            font { family: Theme.ui; pixelSize: h.size }
            color: ma.containsMouse ? Theme.ink : Theme.quiet
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: h.picked(parent.modelData[0]) }
        }
    }
}
