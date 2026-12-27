// Yotland's mark in the bar = the system menu, one flat list: version and computer · settings · lock, sleep, log out, restart, power off.
// The mark says nothing by itself: no badge, no motion, no hover text.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.DankCommon.Common
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins
import qs.DankCommon.Ds as Ds

PluginComponent {
    id: root

    property string version: ""     // day it was built from
    property string commit: ""
    property string computer: ""    // name · memory · disk

    // CenterSection.applyJoins sets these on the plugin item; forward to our BasePills (settings "group").
    property bool joinPrev: false
    property bool joinNext: false
    Component.onCompleted: {
        for (const c of children)
            if (c.joinPrev !== undefined && c !== root) {
                c.joinPrev = Qt.binding(() => root.joinPrev);
                c.joinNext = Qt.binding(() => root.joinNext);
            }
    }

    function sh(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd]);
    }
    readonly property var rows: [
        null,
        { name: "Settings", sh: (Quickshell.env("YOTLAND_DIR") || "/etc/yotland/root") + "/bin/yot-settings" },
        null,
        ...Leaving.rows // lock, sleep, log out, restart, power off: the same in the control centre and Super+D
    ]

    FileView { // written at build (modules/base.nix): "2026.12.26 64be5ec"
        id: versionFile
        path: "/etc/yotland/version"
        printErrors: false
        onLoaded: [root.version, root.commit] = text().trim().replace("-dirty", "+").split(" ")
    }

    Process {
        id: facts // memory as it is sold: what the kernel counts, up to the next 4 GB
        command: ["sh", "-c", `
            m=$(awk '/MemTotal/{g=$2/1048576; print g<4 ? int(g+.99) : int((g+3.99)/4)*4}' /proc/meminfo)
            d=$(df -B1000000000 --output=avail / | awk 'NR==2{print $1}')
            echo "$(uname -n) · $m GB memory · $d GB free"`]
        stdout: StdioCollector { onStreamFinished: root.computer = text.trim() }
    }

    readonly property Component mark: Component {
        Ds.Knot {
            implicitWidth: size
            implicitHeight: size
            color: Theme.barInk(root.section, Theme.widgetIconColor)
            size: Math.round(root.iconSize * 1.2) // it has more in it than an icon: a fifth bigger to read as well
        }
    }
    horizontalBarPill: mark
    verticalBarPill: mark

    popoutWidth: Tokens.panel
    popoutHeight: 0

    popoutContent: Component {
        Column {
            id: pop
            property var closePopout: null
            property int at: -1     // the row under the pointer or the arrows

            function press(i) {
                const r = root.rows[i], way = r.cmd ? r : Leaving.rows.find(l => l.id === r.way);
                if (way ? Leaving.press(way) : (root.sh(r.sh), true))
                    closePopout?.();
            }
            function step(by) {
                const n = root.rows.length;
                let i = at < 0 && by < 0 ? n : at;
                do i = (i + by + n) % n; while (!root.rows[i]);
                at = i;
            }
            Component.onCompleted: { facts.running = true; versionFile.reload(); }
            onVisibleChanged: { at = -1; Leaving.forget(); }

            Keys.onPressed: e => {
                e.accepted = true;
                if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) step(1);
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) step(-1);
                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && at >= 0) press(at);
                else e.accepted = false;
            }

            Item { // what this is
                width: parent.width
                height: name.height + line.height + Tokens.pad * 1.5
                StyledText {
                    id: name
                    x: Tokens.pad; y: Tokens.pad / 2
                    text: `Yotland ${root.version}`
                    font.pixelSize: Tokens.text
                    color: Theme.surfaceText
                }
                StyledText {
                    anchors { right: parent.right; rightMargin: Tokens.pad; baseline: name.baseline }
                    text: root.commit
                    font.pixelSize: Tokens.small
                    color: Theme.surfaceVariantText
                }
                StyledText {
                    id: line
                    anchors { top: name.bottom; topMargin: Tokens.pad / 4 }
                    x: Tokens.pad
                    width: parent.width - 2 * x
                    elide: Text.ElideRight
                    text: root.computer
                    font.pixelSize: Tokens.small
                    color: Theme.surfaceVariantText
                }
            }
            Repeater {
                model: root.rows
                Loader {
                    id: slot
                    required property var modelData
                    required property int index
                    width: pop.width
                    sourceComponent: modelData ? row : rule
                    Component { id: rule; ListRule {} }
                    Component {
                        id: row
                        ListRow {
                            readonly property bool way: !!slot.modelData.cmd
                            text: way ? Leaving.name(slot.modelData) : slot.modelData.name
                            note: way ? Leaving.note(slot.modelData) : slot.modelData.note ?? ""
                            focused: pop.at === slot.index
                            single: true
                            bare: true
                            onHoveredChanged: if (hovered) pop.at = slot.index; else if (focused) pop.at = -1
                            onClicked: pop.press(slot.index)
                        }
                    }
                }
            }
        }
    }
}
