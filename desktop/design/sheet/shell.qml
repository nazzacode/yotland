// the design sheet (bin/design sheet): every number, colour and control, live, and where each is used. L = the other mode
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ds"

ShellRoot {
    id: root
    property bool open: true
    IpcHandler {
        target: "design"
        function toggle(): void { root.open = !root.open; }
        function mode(m: string): void { Ink.force = m; }
    }
    LazyLoader {
        active: root.open
        PanelWindow {
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "yotland:design"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            MouseArea { anchors.fill: parent; onClicked: root.open = false }
            Item {
                focus: true
                Keys.onEscapePressed: root.open = false
                Keys.onPressed: e => { if (e.key === Qt.Key_L) page.flip(); }
            }
            Page { id: page; anchors.centerIn: parent }
        }
    }
}
