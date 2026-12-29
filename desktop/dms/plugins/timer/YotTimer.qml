// Yotland: a timer beside the clock. Nothing until one runs: Super t m, or `yot-timer 25`. A press: hold or go on, again, stop. bin/yot-timer keeps the time and rings.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.DankCommon.Common
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root
    property var at: ({})
    property real now: Date.now() / 1000
    readonly property bool held: at.left > 0
    readonly property int rest: held ? at.left : at.end ? Math.max(0, Math.round(at.end - now)) : 0
    readonly property string said: `${Math.floor(rest / 60)}:${String(rest % 60).padStart(2, "0")}`
    function tell(...a) { Quickshell.execDetached([(Quickshell.env("YOTLAND_DIR") || "/etc/yotland/root") + "/bin/yot-timer", ...a]); }
    visible: rest > 0

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yotland/timer.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { root.now = Date.now() / 1000; try { root.at = JSON.parse(text()); } catch (e) { root.at = {}; } }
        onLoadFailed: root.at = {}
    }
    Timer { interval: 1000; repeat: true; running: !!root.at.end && root.rest > 0; onTriggered: root.now = Date.now() / 1000 }

    horizontalBarPill: Component {
        Row {
            spacing: 4
            opacity: root.held ? 0.6 : 1
            DankIcon { name: root.held ? "pause" : "timer"; size: root.iconSize; color: Theme.widgetTextColor; anchors.verticalCenter: parent.verticalCenter }
            NumericText {
                isMonospace: false
                text: root.said
                reserveText: root.rest >= 6000 ? "000:00" : "00:00"
                width: Math.ceil(Math.max(implicitWidth, reservedWidth))
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                color: Theme.widgetTextColor
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    verticalBarPill: horizontalBarPill

    popoutWidth: Tokens.panel
    popoutContent: Component {
        Column {
            property var closePopout: null
            ListRow { icon: root.held ? "play_arrow" : "pause"; text: root.held ? "Go on" : "Hold"; note: root.said; onClicked: { root.tell(); closePopout?.(); } }
            ListRow { icon: "restart_alt"; text: "25 minutes again"; onClicked: { root.tell("25"); closePopout?.(); } }
            ListRow { icon: "close"; text: "Stop"; onClicked: { root.tell("stop"); closePopout?.(); } }
        }
    }
}
