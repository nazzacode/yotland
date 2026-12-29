// a key, drawn as a key
import QtQuick
import "ds" as Ds

Rectangle {
    property alias text: word.text
    property real size: Theme.size
    implicitWidth: Math.max(height, word.implicitWidth + size * 0.9)
    implicitHeight: Math.round(size * 1.55)
    radius: Ds.Tokens.inner
    color: Theme.wash(Ds.Tokens.fill)
    SheetText { id: word; anchors.centerIn: parent; height: parent.height; font { weight: Font.Medium; pixelSize: parent.size } }
}
