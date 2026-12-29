import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Widgets as Widgets

// Label.qml inside DMS: the shell's own text (drawn as the rest of it), at the design's sizes
Widgets.StyledText {
    property bool soft: false
    color: soft ? Ink.soft : Ink.fg
    font.pixelSize: soft ? Tokens.small : Tokens.text
    wrapMode: Text.NoWrap
}
