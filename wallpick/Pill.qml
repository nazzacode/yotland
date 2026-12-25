// glass pill in its own small overlay layer (yotland: → Hyprland blur), so blur costs only its own area.
// Follows the shelf's fade: content opacity tracks `stage`, the layer unmaps once faded.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: w
    default property alias content: glass.data
    property real top: 0
    screen: win.screen
    visible: stage.opacity > 0
    color: "transparent"
    anchors.top: true
    margins.top: top
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yotland:wallpick"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    Glass {
        id: glass
        anchors.fill: parent
        tint: 0.55
        radius: height / 2
        opacity: stage.opacity
    }
}
