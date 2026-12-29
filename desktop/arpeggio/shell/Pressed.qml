// the keys just pressed, small, bottom right, then gone. For films: `show-keys on` (Shown.qml)
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "ds" as Ds

PanelWindow {
    id: w
    property bool above: false // one of our panels covers the screen: stand on it, not under it
    property bool lit: false
    onAboveChanged: if (visible) { visible = false; Qt.callLater(() => visible = Qt.binding(() => Shown.on && (lit || card.opacity > 0))); }
    Connections {
        target: Shown
        function onCountChanged() {
            if (!w.visible) w.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            fade.stop(); card.opacity = 1; w.lit = true; rest.restart();
        }
    }
    Timer { id: rest; interval: 1300; onTriggered: { w.lit = false; fade.start(); } }
    NumberAnimation { id: fade; target: card; property: "opacity"; to: 0; duration: 400 }

    visible: Shown.on && (lit || card.opacity > 0)
    color: "transparent"
    anchors { bottom: true; right: true }
    implicitWidth: Theme.size * 24; implicitHeight: card.height + 56 + Theme.under
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yotland:pressed"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Ds.Glass {
        id: card
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 28; bottomMargin: 28 + Theme.under }
        tint: Theme.card
        width: row.width + 2 * (Theme.size - 2); height: row.height + 2 * (Ds.Tokens.pad - 1)
        opacity: 0
        Row {
            id: row
            x: Theme.size - 2; y: Ds.Tokens.pad - 1
            spacing: Math.round(Theme.size * 0.6)
            Repeater {
                model: Shown.words
                Text {
                    required property string modelData
                    required property int index
                    height: Fit.line; verticalAlignment: Text.AlignVCenter
                    text: modelData
                    font { family: Theme.ui; pixelSize: Theme.size; weight: index === Shown.words.length - 1 ? Font.Medium : Font.Normal }
                    color: index === Shown.words.length - 1 ? Theme.ink : Theme.quiet
                }
            }
        }
    }
}
