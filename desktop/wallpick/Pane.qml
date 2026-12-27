// the glass under a few words: its own small layer, so the compositor blurs only this much. It is mapped before the cards'
// window and lies under it; the words themselves and their clicks belong to that window (place: an item there)
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: w
    property Item place
    property Item stage // fades with it
    color: "transparent"
    anchors { top: true; left: true }
    margins { top: place?.y ?? 0; left: place?.x ?? 0 }
    implicitWidth: place?.width ?? 1; implicitHeight: place?.height ?? 1
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yotland:wallpick" // Hyprland's blur rule
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    Rectangle {
        anchors.fill: parent
        opacity: w.stage?.opacity ?? 0
        radius: Theme.radius
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Theme.tint)
        Rectangle { x: Theme.radius * 0.7; width: parent.width - 2 * x; height: 1; color: Qt.rgba(1, 1, 1, 0.16) } // the light along the top
    }
}
