// Yotland's mark in the bar = the system menu, one flat list: an update, if there is one · every program (the way in without a Super key) · about Yotland · settings · lock, sleep, log out, restart, power off.
// The mark is glass and turns once when its menu opens. It says nothing by itself: no badge, no hover text; updates (nix-sync = scripts/yotland-update.sh, $XDG_RUNTIME_DIR/nix-sync/state) are in the menu.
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

    property string syncState: ""   // ok | due | updating | failed | logout | reboot | "" (not checked yet)
    property string syncCount: ""   // how many changes wait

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

    property int turns: 0
    property double turnedAt: 0
    function whirl() {
        if (Date.now() - turnedAt < 900) return;
        turnedAt = Date.now();
        turns++;
    }

    function sh(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd]);
    }
    function sync(verb) {
        return `systemctl --user stop nix-sync-${verb}; systemd-run --user --quiet --collect --unit=nix-sync-${verb} "$(command -v nix-sync)" ${verb}`;
    }

    // An update shows only while there is something to do or see
    readonly property var updates: ({
        "due": [{ name: "Update", sh: sync("apply"), note: syncCount }],
        "updating": [{ name: "Updating…", sh: "nix-sync log" }],
        "failed": [{ name: "Update failed, try again", sh: sync("apply") }, { name: "Show what went wrong", sh: "nix-sync log" }],
        "logout": [{ name: "Log out to finish the update", way: "logout" }],
        "reboot": [{ name: "Restart to finish the update", way: "restart" }]
    })[syncState] ?? []
    readonly property var rows: [
        ...(updates.length && Tokens.signs !== false ? [...updates, null] : []),
        { name: "Programs", sh: "dms ipc call spotlight open" }, // by mouse alone, for the day the Super key does nothing
        null,
        { name: "About Yotland", sh: (Quickshell.env("YOTLAND_DIR") || "/etc/yotland/root") + "/bin/yot-settings version" }, // version, computer, memory, disk stand there
        { name: "Settings", sh: (Quickshell.env("YOTLAND_DIR") || "/etc/yotland/root") + "/bin/yot-settings" },
        null,
        ...Leaving.rows // lock, sleep, log out, restart, power off: the same in the control centre and Super+D
    ]

    FileView {
        id: stateFile
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/nix-sync/state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const [state, n] = text().trim().split(" ");
            root.syncState = state;
            root.syncCount = n > 0 ? `${n} ${n === "1" ? "change" : "changes"}` : "";
        }
        onLoadFailed: if (root.syncState === "") root.sh("systemctl --user -q cat nix-sync > /dev/null 2>&1 && systemctl --user start --no-block nix-sync") // no state yet: check now
    }

    Timer { // watch misses a file created after load (fresh login)
        interval: 30000; repeat: true; running: true
        onTriggered: stateFile.reload()
    }

    readonly property Component mark: Component {
        Ds.Knot {
            implicitWidth: size
            implicitHeight: size
            color: Theme.barInk(root.section, Theme.widgetIconColor)
            glass: true
            angle: root.turns * 360
            Behavior on angle { NumberAnimation { duration: 800; easing.type: Easing.OutCubic } }
            size: Math.round(root.iconSize * .95) // it fills its box, an icon leaves air: so as large as the bell
        }
    }
    horizontalBarPill: mark
    verticalBarPill: mark

    popoutWidth: Tokens.menuWide // until it is drawn: then as wide as its longest row
    popoutHeight: 0

    popoutContent: Component {
        Ds.MenuList {
            id: pop
            readonly property bool isMenu: true // it brings its own edge (PluginPopout.qml)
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
            onVisibleChanged: { at = -1; Leaving.forget(); if (visible) root.whirl(); }
            Component.onCompleted: if (visible) root.whirl()

            Keys.onPressed: e => {
                e.accepted = true;
                if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) step(1);
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) step(-1);
                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && at >= 0) press(at);
                else e.accepted = false;
            }

            Repeater {
                model: root.rows
                Ds.MenuRow {
                    required property var modelData
                    required property int index
                    readonly property bool way: !!modelData?.cmd
                    rule: !modelData
                    text: way ? Leaving.name(modelData) : modelData?.name ?? ""
                    note: way ? Leaving.note(modelData) : modelData?.note ?? ""
                    lit: pop.at === index
                    still: true // one lit row, wherever the pointer rests
                    onHoveredChanged: if (rule) return; else if (hovered) pop.at = index; else if (lit) pop.at = -1
                    onClicked: pop.press(index)
                }
            }
        }
    }
}
