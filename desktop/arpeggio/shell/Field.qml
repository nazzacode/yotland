// one line to type in, on the menu's glass: search, and the name of a workspace
import QtQuick
import "ds" as Ds

Ds.Glass {
    id: f
    property string mark: ""  // before the text
    property string blank: "" // while there is no text
    property string note: ""  // after it
    property int least: 2     // width of an empty line
    property alias text: input.text
    signal key(var ev)
    function begin(text) { input.text = text; input.selectAll(); input.forceActiveFocus(); }
    tint: Theme.card
    width: line.width + 2 * (Theme.size - 2)
    height: line.height + 2 * (Ds.Tokens.pad - 1)
    Ear { id: ear }
    component Quiet: Text {
        height: Fit.line; verticalAlignment: Text.AlignVCenter
        font { family: Theme.ui; pixelSize: Theme.size }
        color: Theme.quiet
    }
    Row {
        id: line
        x: Theme.size - 2; y: Ds.Tokens.pad - 1
        spacing: 8
        Quiet { visible: text !== ""; text: f.mark }
        TextInput {
            id: input
            width: Math.max(contentWidth + 2, f.least)
            height: Fit.line; verticalAlignment: Text.AlignVCenter
            maximumLength: 60
            font { family: Theme.ui; pixelSize: Theme.size; weight: Font.Medium }
            color: Theme.ink
            selectionColor: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.22); selectedTextColor: Theme.ink
            Keys.forwardTo: [ear]
            Keys.onPressed: ev => f.key(ev)
            Quiet { visible: !input.text; text: f.blank }
        }
        Quiet { visible: text !== ""; text: f.note; font.pixelSize: Theme.size - 1; leftPadding: 6 }
    }
}
