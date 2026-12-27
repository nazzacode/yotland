// Lucide (ISC), named by the Material names DMS uses (icons.js). One line weight; on or off is said by the ink. Unknown name → Material, thin
import QtQuick
import "icons.js" as Icons

Text {
    property string name: ""
    property bool filled: false
    property int size: Tokens.icon
    readonly property string glyph: Icons.glyph(name)
    text: glyph || name
    color: Ink.fg
    font { family: glyph ? "lucide" : "Material Symbols Rounded"; pixelSize: size }
    renderType: Text.NativeRendering
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    width: size; height: size
}
