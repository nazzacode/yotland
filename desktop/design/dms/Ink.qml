pragma Singleton
// Ink.qml inside DMS: straight from the shell's own theme
import QtQuick
import Quickshell
import qs.DankCommon.Common

Singleton {
    readonly property bool light: Style.isLightMode
    readonly property string mode: light ? "light" : "dark"
    readonly property color fg: Style.surfaceText
    readonly property color soft: Style.surfaceVariantText
    readonly property color base: Style.surfaceContainer
    readonly property color accent: Style.theme?.accent ?? Style.primary
    readonly property color bad: Style.error
    function wash(a) { return Qt.rgba(fg.r, fg.g, fg.b, a); }
}
