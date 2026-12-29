// Yotland Control Center tile: one Liquid Glass level, like Apple's iOS/macOS 27 slider (left clearer, right more tinted).
// State lives in ~/.local/state/yotland/glass-level; bin/glass-level applies it.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string script: (Quickshell.env("YOTLAND_DIR") || "/etc/yotland/root") + "/bin/glass-level"
    property real level: 0.5
    property real wanted: -1 // level still to apply; slider moves faster than the script runs

    function setLevel(v) {
        level = Math.max(0, Math.min(1, v));
        wanted = level;
        if (!later.running)
            later.start(); // while it moves, not once it stops
    }

    function apply() {
        if (wanted < 0 || runner.running)
            return;
        runner.command = [script, wanted.toFixed(2)];
        wanted = -1;
        runner.running = true;
    }

    FileView {
        path: root.home + "/.local/state/yotland/glass-level"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const v = parseFloat(text());
            if (!isNaN(v) && root.wanted < 0)
                root.level = v;
        }
    }

    Process {
        id: runner
        onExited: root.apply() // a newer value arrived while running
    }

    Timer {
        id: later
        interval: 60
        onTriggered: root.apply()
    }

    ccWidgetIcon: "blur_on"
    ccWidgetPrimaryText: "Desktop glass"
    ccWidgetSecondaryText: level < 0.15 ? "Clear" : level > 0.85 ? "Tinted" : Math.abs(level - 0.5) < 0.01 ? "Default" : Math.round(level * 100) + "%"
    ccWidgetIsActive: Math.abs(level - 0.5) >= 0.01

    onCcWidgetToggled: setLevel(0.5) // icon = back to default

    ccDetailContent: Component {
        Rectangle {
            implicitHeight: col.implicitHeight + Theme.spacingM * 2
            radius: Theme.cornerRadius
            color: Theme.surfaceContainerHigh

            Column {
                id: col
                anchors.fill: parent
                anchors.margins: Theme.spacingM
                spacing: Theme.spacingS

                Item {
                    width: parent.width
                    height: clearLabel.implicitHeight

                    StyledText {
                        id: clearLabel
                        text: "Clear"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                    }

                    StyledText {
                        anchors.right: parent.right
                        text: "Tinted"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                    }
                }

                DankSlider {
                    id: slider
                    width: parent.width
                    minimum: 0
                    maximum: 100
                    showValue: false
                    thumbOutlineColor: Theme.surfaceContainer
                    onSliderValueChanged: function (newValue) {
                        root.setLevel(newValue / 100);
                    }

                    Binding on value {
                        value: Math.round(root.level * 100)
                        when: !slider.isDragging
                    }
                }
            }
        }
    }
}
