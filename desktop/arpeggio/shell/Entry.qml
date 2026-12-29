// one line: the letter, then its word right next to it; "+" before a word = a page of its own, as in Emacs. Click = same as typing the letter.
import QtQuick
import "ds" as Ds

Item {
    id: e
    property var node
    property bool hot: false // search: the hit Enter runs
    property bool found: false // in search: the whole path as key
    property string keyText: KeyData.word(node.k)
    property real keyWidth: keyNeeds // the widest letter of the column (Entries.qml): letters end at one line, words start at one
    readonly property real keyNeeds: key.implicitWidth
    readonly property int near: Fit.near
    readonly property real needs: desc.x + desc.implicitWidth + (chord.visible ? 2 * near + chord.implicitWidth : 0)
    signal picked()
    implicitWidth: needs
    implicitHeight: Fit.line

    Rectangle {
        anchors { fill: parent; leftMargin: -e.near; rightMargin: -e.near }
        radius: Ds.Tokens.inner
        color: Theme.wash(e.hot ? Ds.Tokens.fill : ma.containsMouse ? Ds.Tokens.hover : 0)
    }
    component Word: Text {
        anchors.verticalCenter: parent.verticalCenter
        font { family: Theme.ui; pixelSize: Theme.size }
        color: Theme.ink
    }
    Word {
        id: key
        x: e.found ? 0 : e.keyWidth - implicitWidth
        text: e.keyText
        color: Theme.letter
        font { weight: Font.Medium; family: Theme.mono }
    }
    Word {
        id: plus
        x: e.keyWidth + e.near
        text: e.node.kids ? "+" : ""
        color: Theme.quiet
    }
    Word {
        id: desc
        x: plus.x + (e.node.kids ? plus.implicitWidth : 0)
        text: e.node.d
    }
    Word { // the direct key: the menu is where you learn it
        id: chord
        visible: !!e.node.chord
        anchors.right: parent.right
        text: e.node.chord ?? ""
        font.pixelSize: Theme.size - 3
        color: Theme.quiet
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: e.picked() }
}
