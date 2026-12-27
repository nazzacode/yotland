// apgo popup · draws the leader menu; Hyprland submaps (apgo.lua) own the keys.
// Follows `submap>>arp/w/…` events: the panel after Tree.delay ms, a pill under it for search and messages. Bottom-centre frosted float.
// IPC (qs ipc -p <this dir> call apgo …): ran <path> · fail <desc> <msg> · search · hide · sheet (M-/ key sheet toggle) · settings [row] · overview · colors (debug: mode + palette)
// Run: qs -p /etc/yotland/root/arpeggio/shell -d  (hypr/hyprland.lua starts it)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "ds" as Ds

ShellRoot {
    id: root
    property bool open: false     // in an arp submap or searching
    property bool shown: false    // panel visible (after delay)
    property var path: []
    property string query: ""
    property bool searching: false
    property int sel: 0
    property string toast: ""
    property bool bad: false
    property bool sheetOpen: false // M-/ key sheet (Sheet.qml)

    readonly property var node: Tree.at(path)
    readonly property var items: searching ? Tree.find(query) : Tree.sorted(node?.kids)

    function hypr(src) { Quickshell.execDetached(["hyprctl", "dispatch", src]); }
    function lstr(s) { return "[==[" + s + "]==]"; }
    function run(p) { hypr("function() apgo.run(" + lstr(p) + ") end"); }
    function enter(p) { hypr("hl.dsp.submap(" + lstr(p ? "arp/" + p : "arp") + ")"); }
    function enterNormal() { root.searching = false; hypr("hl.dsp.submap([[reset]])"); }
    function pick(n) {
        if (n.kids) enter(n.p);
        else { root.searching = false; run(n.p); }
    }
    function leave(key) { // the hints: same as their keys
        if (key === "⌫") enter(path.slice(0, -1).join("/"));
        else if (key === "space") pick(Tree.at(["space"]));
        else { enterNormal(); if (key === "/") search(); }
    }
    function search() { root.searching = true; root.query = ""; root.sel = 0; root.shown = true; root.open = true; root.toFocused(); }
    function toFocused() {
        const mon = Hyprland.focusedMonitor?.name;
        win.screen = Quickshell.screens.find(s => s.name === mon) ?? Quickshell.screens[0];
    }
    function follow(submap) { root.path = submap.split("/").slice(1); root.begin(); }
    function begin() {
        root.sheetOpen = settings.open = false; // leader takes over from the sheet
        if (overview.open) overview.leave();
        if (!root.open) { root.shown = Tree.delay <= 0; delay.restart(); toFocused(); }
        root.open = true;
    }
    function close() { root.open = false; root.shown = false; root.searching = false; root.path = []; overview.left = false; }
    function flash(msg, isBad) { root.toast = msg; root.bad = isBad; toastTimer.interval = isBad ? 4000 : 1800; toastTimer.restart(); }

    Timer { id: delay; interval: Math.max(1, Tree.delay); onTriggered: root.shown = true }
    Timer { id: toastTimer; onTriggered: root.toast = "" }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "custom") { if (ev.data.startsWith("ov ")) overview.event(ev.data.slice(3)); return; } // hypr/gestures.lua
            if (ev.name === "workspacev2") { root.sheetOpen = settings.open = false; return; }
            if (ev.name !== "submap") return;
            const s = ev.data;
            if (s === "arp" || s.startsWith("arp/")) root.follow(s);
            else if (!root.searching) root.close();
        }
    }

    Process { // started by the key press that should open the menu (it had crashed, or never ran): that event is gone, so ask
        running: true
        command: ["hyprctl", "submap"]
        stdout: StdioCollector { onStreamFinished: { const s = text.trim(); if (!root.open && (s === "arp" || s.startsWith("arp/"))) root.follow(s); } }
    }

    IpcHandler {
        target: "apgo"
        function ran(p: string): void {
            const n = Tree.at(p.split("/"));
            if (n?.chord) root.flash("SPC " + p.split("/").join(" ") + "  →  " + n.d + "   ·   faster: " + n.chord, false);
        }
        function fail(desc: string, msg: string): void { root.flash("✕ " + desc + ":  " + msg, true); }
        function search(): void { root.search(); }
        function hide(): void { root.close(); }
        function sheet(): void {
            if (!root.sheetOpen) {
                const mon = Hyprland.focusedMonitor?.name;
                sheetWin.screen = Quickshell.screens.find(s => s.name === mon) ?? Quickshell.screens[0];
            }
            root.sheetOpen = !root.sheetOpen;
        }
        function overview(): void { overview.toggle(); }
        function settings(row: string): void { // row "" = the first
            if (settings.open && !row) { settings.open = false; return; }
            const mon = Hyprland.focusedMonitor?.name;
            settings.screen = Quickshell.screens.find(s => s.name === mon) ?? Quickshell.screens[0];
            root.sheetOpen = false;
            if (root.open) root.enterNormal();
            settings.open = true;
            if (row) settings.visit(row);
        }
        function colors(): string { return "mode=" + Theme.mode + " keys=" + Object.keys(Theme.c).length + " base=" + Theme.base + " fg=" + Theme.fg; }
    }

    Overview { id: overview; onHypr: src => root.hypr(src); onOpening: { root.sheetOpen = false; if (root.open) root.enterNormal(); } } // M-o, three fingers up

    Settings { id: settings; extras: root.extras; onDismiss: open = false; onBad: (name, why) => root.flash("✕ " + name + ":  " + why, true) }

    // parts that are off unless asked for (modules/extras.nix): "todo", "ask"
    readonly property var extras: extrasFile.text().trim().split(" ")
    FileView { id: extrasFile; path: "/etc/yotland/extras"; blockLoading: true; printErrors: false }
    LazyLoader { active: root.extras.includes("todo"); Todo { empty: root.bare(screen) } } // what is next, on an empty workspace

    Sheet { id: sheetWin; open: root.sheetOpen; onDismiss: root.sheetOpen = false }

    function bare(screen) { return (Hyprland.monitorFor(screen)?.activeWorkspace?.toplevels.values.length ?? 1) === 0; } // no window: the dock is there

    PanelWindow {
        id: win
        visible: true // stays mapped: a new surface per key press was the slow part. Empty = no damage, no input
        color: "transparent"
        anchors { bottom: true; left: true; right: true }
        readonly property int lift: Theme.under + (root.bare(screen) || Theme.dockStays ? Ds.Tokens.dock + 2 * Ds.Tokens.lift + 8 : Theme.under ? 12 : 28) // over the dock and a bar down there, not on them
        // a window and what is in it change size one picture apart: that picture was cut off or empty. So it grows once, while still empty, to
        // the height of the longest page, keeps it from page to page, and shrinks only when it is empty again (a tall one costs blur all the time)
        readonly property bool busy: root.open || root.toast !== ""
        readonly property int full: Math.min(screen?.height ?? 1080, (Tree.rows + 5) * Math.round(Theme.size * 1.3) + Ds.Tokens.dock + 2 * Ds.Tokens.lift + 28 + Theme.under)
        property bool tall: false
        onBusyChanged: { if (busy) { empty.stop(); tall = true; } else empty.restart(); }
        Timer { id: empty; interval: 300; onTriggered: win.tall = false }
        implicitHeight: tall ? full : 48
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "yotland:apgo"
        WlrLayershell.keyboardFocus: root.searching ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: Region { item: root.open || root.toast !== "" ? stack : null }

        Column {
            id: stack
            visible: win.tall && win.height >= win.full - 4 // a scale of 1.25 may round it down
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: win.lift
            spacing: 8

            Menu {
                visible: root.open && root.shown && (root.items.length > 0 || root.searching)
                anchors.horizontalCenter: parent.horizontalCenter
                node: root.node; first: root.path.length === 0
                items: root.items
                searching: root.searching; query: root.query; sel: root.sel
                onPicked: n => root.pick(n)
                onOut: k => root.leave(k)
            }

            // pill: the search field, or a message (an error also while the menu is up)
            Ds.Glass {
                id: pill
                readonly property bool says: root.toast !== "" && !root.searching && (!root.open || root.bad)
                visible: root.searching || says
                anchors.horizontalCenter: parent.horizontalCenter
                radius: height / 2
                tint: Theme.card
                width: line.width + 32
                height: line.height + 12
                Row {
                    id: line
                    x: 16; y: 6
                    spacing: 8
                    Text {
                        visible: root.searching
                        text: "/"
                        font { family: Theme.ui; pixelSize: Theme.size; weight: Font.Medium }
                        color: Theme.quiet
                    }
                    TextInput {
                        id: input
                        visible: root.searching
                        width: Math.max(contentWidth, 2)
                        text: root.query
                        focus: root.searching
                        font { family: Theme.ui; pixelSize: Theme.size; weight: Font.Medium }
                        color: Theme.ink
                        cursorVisible: true
                        onTextChanged: { root.query = text; root.sel = 0; }
                        Keys.onPressed: ev => {
                            if (ev.key === Qt.Key_Escape) { root.close(); ev.accepted = true; }
                            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { const n = root.items[root.sel]; if (n) root.pick(n); ev.accepted = true; }
                            else if (ev.key === Qt.Key_Down || ev.key === Qt.Key_Tab) { root.sel = Math.min(root.sel + 1, root.items.length - 1); ev.accepted = true; }
                            else if (ev.key === Qt.Key_Up || ev.key === Qt.Key_Backtab) { root.sel = Math.max(root.sel - 1, 0); ev.accepted = true; }
                        }
                    }
                    Text {
                        text: pill.says ? root.toast : "search  ·  RET run  ·  ↑↓  ·  ESC"
                        font { family: Theme.ui; pixelSize: Theme.size - (pill.says ? 0 : 1) }
                        color: pill.says ? (root.bad ? Theme.bad : Theme.ink) : Theme.quiet
                        leftPadding: pill.says ? 0 : 6
                    }
                }
            }
        }
    }
}
