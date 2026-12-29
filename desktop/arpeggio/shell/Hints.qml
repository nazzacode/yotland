// at the right end of the menu, small and quiet: the keys that lead out of this page
import QtQuick
import "ds" as Ds

Grid {
    id: h
    property var exits: []
    readonly property int keys: Fit.exitKey(exits)
    signal picked(string key)
    flow: Grid.TopToBottom
    columnSpacing: Fit.gap
    Repeater {
        model: h.exits
        Item {
            id: x
            required property var modelData
            readonly property bool drawn: !!modelData[2]
            readonly property color ink: ma.containsMouse ? Theme.ink : Theme.quiet
            width: word.x + word.implicitWidth; height: Fit.line
            Ds.Icon { visible: x.drawn; name: x.modelData[2] ?? ""; size: Fit.icon; x: h.keys - width; height: parent.height; color: x.ink }
            Text {
                visible: !x.drawn
                x: h.keys - width; height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: x.modelData[0]
                font: word.font
                color: x.ink
            }
            Text {
                id: word
                x: h.keys + Fit.near
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: x.modelData[1]
                font { family: Theme.ui; pixelSize: Theme.size - 3 }
                color: x.ink
            }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: h.picked(x.modelData[0]) }
        }
    }
}
