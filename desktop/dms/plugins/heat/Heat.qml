// Yotland: this laptop is too hot: a red tag with the degrees, first of the bar's right side. Otherwise nothing. Under it: the number, fans, whether it slows down.
// Read straight from /sys, no program running. No battery, no number (find.sh)
import QtQuick
import Quickshell
import Quickshell.Io
import qs.DankCommon.Common
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root
    readonly property int tooHotAt: 92  // a thin laptop works at 65 to 80 all day; from 95 it slows itself down
    property var at: ({ temp: "", throttled: "", fan: [] })
    property var last: []               // a processor jumps 15° for a blink: the mean of the last four readings, 8 s
    property int slowed: 0
    property int slowedBefore: -1
    property var fans: []
    readonly property int temp: last.length ? Math.round(last.reduce((a, b) => a + b, 0) / last.length) : 0
    readonly property bool tooHot: temp >= tooHotAt || slowed > 0
    visible: at.temp !== "" && tooHot

    Process {
        running: true
        command: [Qt.resolvedUrl("find.sh").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = text.trim().split("\n").map(l => [l.slice(0, l.indexOf(" ")), l.slice(l.indexOf(" ") + 1)]), one = k => all.find(x => x[0] === k)?.[1] ?? "";
                root.at = { temp: one("temp"), throttled: one("throttled"), fan: all.filter(x => x[0] === "fan").map(x => x[1]) };
            }
        }
    }
    component Reading: FileView {
        signal read(int n)
        printErrors: false
        onLoaded: { const n = parseInt(text()); if (!isNaN(n)) read(n); }
    }
    Reading { id: temps; path: root.at.temp; onRead: n => root.last = [...root.last, n / 1000].slice(-4) }
    Reading { // how often the processor was held back for heat, since the start: only a rise counts
        id: slows
        path: root.at.throttled
        onRead: n => { root.slowed = root.slowedBefore < 0 ? 0 : n - root.slowedBefore; root.slowedBefore = n; }
    }
    Instantiator { id: blades; model: root.at.fan; Reading { required property string modelData; required property int index; path: modelData; onRead: n => { const f = [...root.fans]; f[index] = n; root.fans = f; } } }
    Timer { interval: 2000; repeat: true; running: root.at.temp !== ""; onTriggered: temps.reload() }
    Timer {
        interval: 10000; repeat: true; running: root.at.temp !== ""
        onTriggered: { if (root.at.throttled) slows.reload(); for (let i = 0; i < blades.count; i++) blades.objectAt(i).reload(); }
    }

    horizontalBarPill: Component {
        Item {
            implicitWidth: said.implicitWidth
            implicitHeight: said.implicitHeight
            readonly property color ink: "#1c1c1e"
            id: pill
            Rectangle { // a solid tag, not to be missed
                anchors { fill: said; leftMargin: -5; rightMargin: -5; topMargin: -1; bottomMargin: -1 }
                radius: 6
                color: "#ff6b57"
            }
            Row {
                id: said
                spacing: 2
                DankIcon {
                    name: "device_thermostat"
                    size: root.iconSize
                    color: pill.ink
                    anchors.verticalCenter: parent.verticalCenter
                }
                NumericText {
                    isMonospace: false
                    text: `${root.temp}°`
                    reserveText: "00°"
                    width: Math.ceil(Math.max(implicitWidth, reservedWidth))
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    color: pill.ink
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
    verticalBarPill: horizontalBarPill

    popoutWidth: Tokens.panel
    popoutContent: Component {
        Column {
            property var closePopout: null
            ListRow {
                icon: "device_thermostat"
                text: root.slowed > 0 ? "Too hot: slowing itself down" : "Too hot"
                note: `${root.temp}°`
            }
            ListRow {
                visible: root.fans.length > 0
                icon: "mode_fan"
                text: root.fans.some(n => n > 0) ? "Fans" : "Fans are still"
                note: root.fans.some(n => n > 0) ? `${Math.max(...root.fans)} a minute` : ""
            }
            ListRule {}
            ListRow { icon: "monitoring"; text: "What is busy"; onClicked: { Quickshell.execDetached(["dms", "ipc", "call", "processlist", "open"]); closePopout?.(); } }
        }
    }
}
