// one row of a menu: icon · words · note · whatever you put inside (right side); or the line between two groups. Every menu is these in a MenuList; a list in a panel is Line.qml
import QtQuick

Rectangle {
    id: r
    property string icon: ""
    property string picture: "" // a program's own icon instead
    property string text: ""
    property string note: ""
    property bool rule: false // a line, not a row
    property bool lit: false // under the keyboard
    property bool still: false // the keyboard leads: a resting pointer lights nothing
    property bool bad: false // ends or deletes something: on red once lit
    property bool soft: false // second voice, for a title
    property int cut: Text.ElideRight
    default property alias side: slot.data
    readonly property bool drawn: !rule && (icon !== "" || picture !== "")
    readonly property int from: Tokens.menuPad + (drawn || (parent?.icons ?? false) ? Tokens.menuIcon + Tokens.menuGap : 0) // one icon in the menu: all its words stand in one line
    readonly property int air: Tokens.menuPad + Tokens.menuEdge // words to note
    readonly property bool hovered: over.hovered
    readonly property bool on: enabled && !rule && (lit || hovered && !still)
    readonly property color wash: Ink.wash(ma.pressed ? Tokens.press : Tokens.fill)
    readonly property color ink: soft ? Ink.soft : Ink.fg
    signal clicked()
    signal entered()
    implicitWidth: rule ? 0 : Math.ceil(from + words.implicitWidth + (note ? air + extra.implicitWidth : 0) + (slot.width ? Tokens.menuPad + slot.width : 0) + Tokens.menuPad)
    implicitHeight: rule ? Tokens.menuLine : Tokens.menuRow
    width: parent?.width ?? implicitWidth
    radius: Tokens.menuCorner
    color: !on ? Ink.wash(0) : bad ? Qt.tint(wash, Qt.rgba(Ink.bad.r, Ink.bad.g, Ink.bad.b, 0.2)) : wash
    opacity: enabled || rule ? 1 : 0.4
    Rectangle { visible: r.rule; x: Tokens.menuPad; y: (parent.height - 1) / 2; width: parent.width - 2 * x; height: 1; color: Ink.wash(Tokens.fill) }
    HoverHandler { id: over; onHoveredChanged: if (hovered && !r.rule) r.entered() } // the row stays lit under a button inside it
    MouseArea { id: ma; visible: !r.rule; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.clicked() }
    Icon { visible: r.icon !== ""; x: Tokens.menuPad; anchors.verticalCenter: parent.verticalCenter; name: r.icon; size: Tokens.menuIcon; color: r.ink }
    Image { visible: r.picture !== ""; x: Tokens.menuPad; anchors.verticalCenter: parent.verticalCenter; width: Tokens.menuIcon; height: width; source: r.picture; sourceSize: Qt.size(2 * width, 2 * width); fillMode: Image.PreserveAspectFit; asynchronous: true; mipmap: true }
    Label {
        id: words
        visible: !r.rule
        x: r.from
        anchors.verticalCenter: parent.verticalCenter
        width: slot.x - x - (slot.width ? Tokens.menuPad : 0) - (r.note ? extra.implicitWidth + air : 0)
        text: r.text
        color: r.ink
        elide: r.cut
        textFormat: Text.PlainText
        maximumLineCount: 1
    }
    Label { id: extra; soft: true; anchors { right: slot.left; rightMargin: slot.width ? Tokens.menuPad : 0; baseline: words.baseline } text: r.note }
    Row { id: slot; anchors { right: parent.right; rightMargin: Tokens.menuPad; verticalCenter: parent.verticalCenter } spacing: Tokens.menuGap }
}
