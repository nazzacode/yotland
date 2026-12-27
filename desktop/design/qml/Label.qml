import QtQuick

Text {
    property bool soft: false
    color: soft ? Ink.soft : Ink.fg
    font { family: Tokens.font; pixelSize: soft ? Tokens.small : Tokens.text }
    renderType: Text.NativeRendering
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
