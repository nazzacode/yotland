// Yotland: how hot this laptop is: only the degrees, first of the bar's right side, there from 70° and gone again below 66°.
// The letters say it: pale yellow, apricot, red at 95°, each turning slowly into the next. Under it: the number, fans, whether it slows down.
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
    readonly property int warmAt: 70
    // the same three colours for light and for dark letters: as light, or as dark, as the bar's own, so they belong to it
    readonly property var steps: Theme.barRightInk.hslLightness < 0.5 ? [[70, "#6a5310"], [82, "#824512"], [95, "#9a2a1c"]] : [[70, "#f5e6b0"], [82, "#f8c08c"], [95, "#f57a66"]]
    property var at: ({ temp: "", throttled: "", fan: [] })
    property var last: []               // a processor jumps 15° for a blink: the mean of the last four readings, 8 s
    property int slowed: 0
    property int slowedBefore: -1
    property var fans: []
    readonly property int temp: last.length ? Math.round(last.reduce((a, b) => a + b, 0) / last.length) : 0
    readonly property bool tooHot: temp >= tooHotAt
    property bool warm: false
    onTempChanged: warm = temp >= (warm ? warmAt - 4 : warmAt)  // it must not come and go at the edge
    property real here: warm ? 1 : 0
    Behavior on here { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
    visible: at.temp !== "" && here > 0
    property color tint: tintAt(temp)
    Behavior on tint { ColorAnimation { duration: 2000 } }  // as long as from one reading to the next: it never jumps
    function tintAt(t) {
        const i = t < steps[1][0] ? 0 : 1, [a, b] = [steps[i], steps[i + 1]], k = Math.max(0, Math.min(1, (t - a[0]) / (b[0] - a[0]))), x = Qt.color(a[1]), y = Qt.color(b[1]);
        return Qt.rgba(x.r + (y.r - x.r) * k, x.g + (y.g - x.g) * k, x.b + (y.b - x.b) * k, 1);
    }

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
        NumericText {
            isMonospace: false
            text: `${root.temp}°`
            reserveText: "00°"
            width: Math.ceil(Math.max(implicitWidth, reservedWidth))
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
            color: root.tint
            opacity: root.here
        }
    }
    verticalBarPill: horizontalBarPill

    popoutWidth: Tokens.panel
    popoutContent: Component {
        Column {
            property var closePopout: null
            ListRow {
                icon: "device_thermostat"
                text: root.slowed > 0 ? "Slowing itself down to cool" : root.tooHot ? "Too hot" : "Warm"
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
