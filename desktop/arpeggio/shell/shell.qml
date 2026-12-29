// apgo popup · draws the leader menu; Hyprland submaps (apgo.lua) own the keys.
// Follows `submap>>arp/w/…` events: the panel after Tree.delay ms, a pill under it for search and messages. Bottom-centre frosted float.
// IPC (qs ipc -p <this dir> call apgo …): ran <path> · fail <desc> <msg> · search · hide · name (this workspace) · sheet (M-/ key sheet toggle) · settings [row] · overview · colors (debug: mode + palette)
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
    property int naming: 0        // workspace being named (M-S-n)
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
        if (key === "BackSpace") enter(path.slice(0, -1).join("/"));
        else if (key === "space") pick(Tree.at(["space"]));
        else { enterNormal(); if (key === "/") search(); }
    }
    function search() { root.searching = true; root.query = ""; root.sel = 0; root.shown = true; root.open = true; root.naming = 0; root.toFocused(); field.begin(""); }
    function name() { // what M-S-n opens
        const id = Hyprland.focusedWorkspace?.id ?? 0;
        if (root.naming || id < 1) { root.naming = 0; return; }
        root.sheetOpen = settings.open = false;
        if (overview.open) { overview.spread ? overview.hide() : overview.naming = overview.sel; if (!overview.spread) return; }
        if (root.open) root.enterNormal();
        root.close(); root.toFocused(); root.naming = id; naming.begin(overview.nameOf(id));
    }
    function here() { const mon = Hyprland.focusedMonitor?.name; return Quickshell.screens.find(s => s.name === mon) ?? Quickshell.screens[0]; }
    function toFocused() { win.screen = nameWin.screen = here(); }
    // a screen that went to sleep takes its windows with it: `open` said yes, nothing was there, and the next press only closed it
    function sheet() { // what M-/ opens
        const seen = root.sheetOpen && sheetWin.backingWindowVisible;
        root.sheetOpen = false;
        if (seen || !Quickshell.screens.length) return;
        root.naming = 0; settings.open = false;
        sheetWin.screen = here(); root.sheetOpen = true;
    }
    function follow(submap) { root.path = submap.split("/").slice(1); root.begin(); }
    function begin() {
        root.sheetOpen = settings.open = false; root.naming = 0; // leader takes over from the sheet
        if (overview.open) overview.leave();
        if (!root.open) { root.shown = Tree.delay <= 0; delay.restart(); toFocused(); }
        root.open = true;
    }
    function close() { root.open = false; root.shown = false; root.searching = false; root.path = []; overview.left = false; }
    function flash(msg, isBad) { root.toast = msg; root.bad = isBad; toastTimer.interval = isBad ? 4000 : 1800; toastTimer.restart(); }

    Timer { id: delay; interval: Math.max(1, Tree.delay); onTriggered: root.shown = true }
    Timer { id: toastTimer; onTriggered: root.toast = "" }
    Timer { id: wsSettled; interval: 500; onTriggered: { Hyprland.refreshMonitors(); Hyprland.refreshWorkspaces(); } } // one that lived for a blink stays in the list otherwise

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "custom") {
                if (ev.data === "ov name") root.name();
                else if (ev.data === "ov sheet") root.sheet();
                else if (ev.data.startsWith("ov ")) overview.event(ev.data.slice(3)); // hypr/gestures.lua
                else if (ev.data.startsWith("ks ")) Shown.event(ev.data.slice(3)); // hypr/keys.lua
                return;
            }
            if (/^(create|destroy|move)workspacev2$|^configreloaded$/.test(ev.name)) wsSettled.restart();
            if (ev.name === "workspacev2") { root.sheetOpen = settings.open = false; root.naming = 0; return; }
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
        function hide(): void { root.close(); root.naming = 0; }
        function name(): void { root.name(); }
        function sheet(): void { root.sheet(); }
        function overview(): void { overview.toggle(); }
        function settings(row: string): void { // row "" = the first
            if (settings.open && !row) { settings.open = false; return; }
            settings.screen = root.here();
            root.sheetOpen = false;
            if (root.open) root.enterNormal();
            settings.open = true;
            if (row) settings.visit(row);
        }
        function colors(): string { return "mode=" + Theme.mode + " keys=" + Object.keys(Theme.c).length + " base=" + Theme.base + " fg=" + Theme.fg; }
    }

    Overview { id: overview; onHypr: src => root.hypr(src); onOpening: { root.sheetOpen = false; root.naming = 0; if (root.open) root.enterNormal(); } } // M-o, three fingers up

    Settings { id: settings; extras: root.extras; onDismiss: open = false; onBad: (name, why) => root.flash("✕ " + name + ":  " + why, true) }

    // parts that are off unless asked for (modules/extras.nix): "todo", "ask"
    readonly property var extras: extrasFile.text().trim().split(" ")
    FileView { id: extrasFile; path: "/etc/yotland/extras"; blockLoading: true; printErrors: false }
    LazyLoader { active: root.extras.includes("todo"); Todo { empty: s => root.bare(s) } } // what is next, on an empty workspace

    Sheet { id: sheetWin; open: root.sheetOpen; onDismiss: root.sheetOpen = false }

    Pressed { above: overview.visible || settings.visible || sheetWin.visible }

    Connections { target: Quickshell; function onScreensChanged() { root.sheetOpen = false; } }

    function bare(screen) { return (Hyprland.monitorFor(screen)?.activeWorkspace?.toplevels.values.length ?? 1) === 0; } // no window: the dock is there
    PanelWindow { // the name of this workspace, beside the bar that shows it. Two words, nothing else. Enter keeps it, empty = no name again
        id: nameWin
        visible: root.naming > 0
        color: "transparent"
        implicitWidth: naming.width; implicitHeight: naming.height
        anchors { top: Theme.under === 0; bottom: Theme.under > 0 }
        margins { top: Ds.Tokens.pad; bottom: Ds.Tokens.pad }
        exclusiveZone: 0 // next to the bar, not over it
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "yotland:apgo"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Field {
            id: naming
            mark: "Name workspace"; least: Theme.size * 9
            onKey: ev => {
                if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) overview.rename(root.naming, text.trim());
                else if (ev.key !== Qt.Key_Escape) return;
                root.naming = 0; ev.accepted = true;
            }
        }
    }

    PanelWindow {
        id: win
        visible: true // stays mapped: a new surface per key press was the slow part. Empty = no damage, no input
        color: "transparent"
        anchors { bottom: true; left: true; right: true }
        readonly property int lift: Theme.under + (root.bare(screen) || Theme.dockStays ? Ds.Tokens.dock + 2 * Ds.Tokens.lift + 8 : Theme.under ? 12 : 28) // over the dock and a bar down there, not on them
        // a window and what is in it change size one picture apart: that picture was cut off or empty. So it grows once, while still empty, to
        // the height of the longest page, keeps it from page to page, and shrinks only when it is empty again (a tall one costs blur all the time)
        readonly property bool busy: root.open || root.toast !== ""
        readonly property real room: Math.min((screen?.width ?? 1920) - 56, Theme.size * 62) // no wider than one look
        readonly property int most: Math.max(8, ...Tree.pages.map((p, i) => Fit.rows(Tree.sorted(p.kids), Fit.exits(p, i === 0), room - 2 * Theme.size, false)))
        readonly property int full: Math.min(screen?.height ?? 1080, (most + 4) * Fit.line + Ds.Tokens.dock + 2 * Ds.Tokens.lift + 28 + Theme.under)
        property bool tall: false
        onBusyChanged: { if (busy) { empty.stop(); tall = true; } else empty.restart(); }
        Timer { id: empty; interval: 300; onTriggered: win.tall = false }
        implicitHeight: tall ? full : 48
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "yotland:apgo"
        WlrLayershell.keyboardFocus: root.searching ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: Region { item: win.busy ? stack : null }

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
                node: root.node; first: root.path.length === 0; room: win.room
                items: root.items
                searching: root.searching; query: root.query; sel: root.sel
                onPicked: n => root.pick(n)
                onOut: k => root.leave(k)
            }

            Field {
                id: field
                visible: root.searching
                anchors.horizontalCenter: parent.horizontalCenter
                mark: "/"; note: "search  ·  RET run  ·  ↑↓  ·  ESC"
                onTextChanged: { root.query = text; root.sel = 0; }
                onKey: ev => {
                    const step = { [Qt.Key_Down]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Up]: -1, [Qt.Key_Backtab]: -1 }[ev.key];
                    if (ev.key === Qt.Key_Escape) root.close();
                    else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { const n = root.items[root.sel]; if (n) root.pick(n); }
                    else if (step) root.sel = Math.max(0, Math.min(root.sel + step, root.items.length - 1));
                    else return;
                    ev.accepted = true;
                }
            }

            Ds.Glass { // a message (an error also while the menu is up)
                visible: root.toast !== "" && !root.searching && !root.naming && (!root.open || root.bad)
                anchors.horizontalCenter: parent.horizontalCenter
                tint: Theme.card
                width: says.width + 2 * (Theme.size - 2); height: says.height + 2 * (Ds.Tokens.pad - 1)
                Text {
                    id: says
                    x: Theme.size - 2; y: Ds.Tokens.pad - 1
                    height: Fit.line; verticalAlignment: Text.AlignVCenter
                    text: root.toast
                    font { family: Theme.ui; pixelSize: Theme.size }
                    color: root.bad ? Theme.bad : Theme.ink
                }
            }
        }
    }
}
