// the keyboard itself: each key says what it does with Super. Hold Shift, Ctrl or Alt (or click it) and the words change
import QtQuick
import "ds" as Ds
import "sheet.js" as Js

Column {
    id: b
    property var lit: e => true
    property string held: ""
    property var hits: []
    property real room: 1400
    signal hold(string mod)
    readonly property string mode: held || (hits.length ? (hits.find(e => e.sup) ?? { mod: "" }).mod : "")
    readonly property var keys: Js.board(KeyData.entries, mode)
    readonly property real unit: Math.min(Theme.size * 6, room / 15)
    readonly property int gap: 5
    readonly property var plan: [ // [name, width in keys]; a name that is in Shown words is a key to hold
        ["Escape", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "minus", "equal", ["BackSpace", 2]],
        [["Tab", 1.5], "q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "bracketleft", "bracketright", ["backslash", 1.5]],
        [["", 1.75], "a", "s", "d", "f", "g", "h", "j", "k", "l", "semicolon", "apostrophe", ["Return", 2.25]],
        [["Shift", 2.25], "z", "x", "c", "v", "b", "n", "m", "comma", "period", "slash", ["Shift", 2.75]],
        [["Ctrl", 1.25], ["Super", 1.25], ["Alt", 1.25], ["space", 6], ["Alt", 1.25], "Left", "Down", "Up", "Right"]]
    spacing: Theme.size
    Column {
        spacing: b.gap
        Repeater {
            model: b.plan
            Row {
                id: line
                required property var modelData
                spacing: b.gap
                Repeater {
                    model: line.modelData.map(k => typeof k === "string" ? { k, w: 1 } : { k: k[0], w: k[1] })
                    Rectangle {
                        id: key
                        required property var modelData
                        readonly property string k: modelData.k
                        readonly property bool mod: ["Shift", "Ctrl", "Alt", "Super"].includes(k)
                        readonly property bool down: k === "Super" || (k !== "" && k === b.mode)
                        readonly property var does: b.keys[k]
                        readonly property bool on: !does || b.lit(does.e)
                        width: b.unit * modelData.w - b.gap
                        height: Math.round(Theme.size * 4.6)
                        radius: Ds.Tokens.inner
                        color: Theme.wash(down ? 0.24 : does && on ? Ds.Tokens.fill : 0.035)
                        SheetText {
                            x: Theme.size * 0.4; y: 1
                            text: key.mod ? key.k : key.k ? Js.cap(key.k) : ""
                            font.weight: key.does || key.down ? Font.Medium : Font.Normal
                            color: key.down ? Theme.ink : Theme.quiet
                            opacity: key.does || key.mod ? (key.on ? 1 : 0.35) : 0.45
                        }
                        SheetText {
                            x: Theme.size * 0.4; width: parent.width - 2 * x
                            anchors { bottom: parent.bottom; bottomMargin: Theme.size * 0.25 }
                            height: undefined
                            visible: !!key.does
                            text: key.does?.say ?? ""
                            wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; lineHeight: 0.92
                            font.pixelSize: Theme.size - 2
                            verticalAlignment: Text.AlignBottom
                            opacity: key.on ? 1 : 0.28
                        }
                        MouseArea { anchors.fill: parent; enabled: key.mod && key.k !== "Super"; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: b.hold(key.k) }
                    }
                }
            }
        }
    }
    SheetRest { lit: b.lit; columns: 4 }
}
