// one shortcut: Shift, the key, and right beside it what it does. Keys end at one line, words start at one
import QtQuick

Item {
    id: l
    property var entry
    property bool lit: true
    property real keyWidth: needs
    readonly property real needs: key.implicitWidth
    readonly property real words: say.implicitWidth
    implicitWidth: say.x + say.implicitWidth
    implicitHeight: Fit.line
    opacity: lit ? 1 : 0.28
    Behavior on opacity { NumberAnimation { duration: 90 } }
    Row {
        id: key
        x: l.keyWidth - implicitWidth
        spacing: Theme.size * 0.35
        SheetText { visible: text !== ""; text: l.entry.mod; color: Theme.quiet }
        SheetText { text: l.entry.keys.join(" "); font.weight: Font.Medium }
    }
    SheetText { id: say; x: l.keyWidth + Math.round(Theme.size * 0.7); text: l.entry.say }
}
