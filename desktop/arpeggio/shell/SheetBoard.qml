// keyboard view: what each key does in one layer. Hold Shift / Ctrl → that layer's legends
// ANSI (us) or ISO (gb). Rows = [xkb name, width in keys]
import QtQuick

Column {
    id: b
    property real u: 1
    property string role: "" // "" = plain Super
    readonly property string live: role || "M"
    readonly property real gap: 6 * u
    readonly property real unit: (width + gap) / 15 // every row is 15 keys wide
    property real room: 0 // height on offer; keys stretch into it, up to a quarter taller than wide
    readonly property real keyH: Math.max(unit, Math.min(1.25 * unit, (room + gap) / 5)) - gap
    readonly property var map: KeyData.board[live] ?? ({})
    spacing: gap

    readonly property var run: s => s.split("").map(c => [c, 1])
    readonly property var ansi: [
        [["Escape", 1], ...run("1234567890"), ["minus", 1], ["equal", 1], ["BackSpace", 2]],
        [["Tab", 1.5], ...run("qwertyuiop"), ["bracketleft", 1], ["bracketright", 1], ["backslash", 1.5]],
        [["", 1.75], ...run("asdfghjkl"), ["semicolon", 1], ["apostrophe", 1], ["Return", 2.25]],
        [["Shift", 2.25], ...run("zxcvbnm"), ["comma", 1], ["period", 1], ["slash", 1], ["Up", 1], ["", 1.75]],
        [["Ctrl", 1.5], ["Super", 1.5], ["Alt", 1.25], ["space", 5.75], ["", 1.25], ["Left", 1], ["Down", 1], ["Right", 1], ["", 0.75]]
    ]
    readonly property var iso: [
        ansi[0],
        [["Tab", 1.5], ...run("qwertyuiop"), ["bracketleft", 1], ["bracketright", 1], ["Return", 1.5]],
        [["", 1.75], ...run("asdfghjkl"), ["semicolon", 1], ["apostrophe", 1], ["numbersign", 1], ["", 1.25]],
        [["Shift", 1.25], ["backslash", 1], ...run("zxcvbnm"), ["comma", 1], ["period", 1], ["slash", 1], ["Up", 1], ["", 1.75]],
        ansi[4]
    ]

    Repeater {
        model: KeyData.data.kb === "gb" ? b.iso : b.ansi
        Row {
            required property var modelData
            spacing: b.gap
            Repeater {
                model: modelData
                Rectangle {
                    id: key
                    required property var modelData
                    readonly property string name: modelData[0]
                    readonly property var hit: b.map[name] ?? null
                    readonly property bool mod: ["Super", "Shift", "Ctrl"].includes(name)
                    readonly property bool down: name === "Super" || (name === "Shift" && b.live === "M-S") || (name === "Ctrl" && b.live === "M-C")
                    width: modelData[1] * b.unit - b.gap
                    height: b.keyH
                    radius: 7 * b.u
                    color: down ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22) : Theme.wash(hit ? 0.09 : 0.025)
                    Text {
                        x: 8 * b.u; y: 6 * b.u
                        text: key.mod || key.name === "Alt" ? key.name : KeyData.glyph(key.name)
                        font { family: Theme.mono; pixelSize: Math.round((key.mod || key.name === "Alt" ? 13 : 15) * b.u); weight: Font.Medium }
                        color: key.hit || key.down ? Theme.fg : key.mod ? Theme.soft : Theme.dim
                    }
                    Text {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8 * b.u; rightMargin: 4 * b.u; bottomMargin: 6 * b.u }
                        text: key.hit?.label ?? ""
                        wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; lineHeight: 0.95
                        font { family: Theme.ui; pixelSize: Math.round(12 * b.u) }
                        color: key.hit?.tier === 1 ? Theme.fg : Theme.soft
                    }
                }
            }
        }
    }
}
