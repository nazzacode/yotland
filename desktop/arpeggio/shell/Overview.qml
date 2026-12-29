// Overview (M-o, three fingers up): the screen zooms out until all workspaces (12, or your number: bin/yot-workspaces) are in view, and back into the one you pick.
// Those in use are large, the empty ones a small row at the foot (expose.js › plan).
// p = 0 the desktop as it is … 1 all of them. Keys, clicks and fingers only move p; Hyprland's "custom>>ov …" events
// (hypr/gestures.lua) carry the fingers. Nothing is loaded while it is closed.
// While it moves it covers the desktop: Hyprland switches workspace underneath, and only the last stretch fades to the real one.
// Super twice draws the other picture with the same parts (spread): the windows of this workspace side by side, Expose.qml.
// Keys: 0–b go · arrows / hjkl + ⏎ · / find a window · r name · esc back. Mouse: click a workspace or a window, drag a window elsewhere,
// middle click closes it.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "ds" as Ds
import "expose.js" as Lay

PanelWindow {
    id: w
    property bool open: false     // where p is heading
    property real p: 0
    property real from: 0         // p when the fingers came down
    property bool fingers: false
    property int sel: 1           // workspace id under the keyboard / mouse
    property int anchorId: 1      // the workspace the zoom starts from and lands in
    property int naming: 0        // id being renamed
    property var drag: null       // { address, from }
    property int dropId: 0
    property int sentTo: 0        // where the last window was dragged
    property bool spread: false   // Exposé: this workspace's windows, the others in a strip
    property string win: ""       // Exposé: the window under the keyboard / mouse
    property string kept: ""      // … before a search, which may lead to another workspace
    property bool away: false     // Exposé closes onto another workspace: fade, nothing flies home
    property bool left: false     // the leader, still open, closed Exposé
    // find: hits = windows that match, best first; the chosen one is ringed and its workspace selected
    property bool finding: false
    property string query: ""
    property int hit: 0
    readonly property var hits: {
        const words = query.toLowerCase().split(/\s+/).filter(Boolean);
        if (!finding || !words.length) return [];
        const here = w.current();
        const rank = x => (x.cls.startsWith(words[0]) || x.title.startsWith(words[0]) ? 0 : 1000) + (x.i.focusHistoryID ?? 99)
            + (spread && x.i.workspace.id !== here ? 2000 : 0); // Exposé: what you see first, then the lost ones
        return Hyprland.toplevels.values.map(t => t.lastIpcObject).filter(i => i?.address && i.workspace?.id >= 1 && i.workspace.id <= w.total)
            .map(i => ({ i, cls: (i.class ?? "").toLowerCase(), title: (i.title ?? "").toLowerCase() }))
            .filter(x => words.every(q => x.cls.includes(q) || x.title.includes(q)))
            .sort((a, b) => rank(a) - rank(b)).map(x => ({ address: x.i.address, id: x.i.workspace.id, title: x.i.title ?? "" }));
    }
    readonly property var found: hits[hit] ?? null
    onQueryChanged: hit = 0
    onFoundChanged: {
        if (found) { sel = found.id; win = found.address; }
        else if (spread) sel = current();
    }
    function matches(address) { return !query.trim() || hits.some(h => h.address === address); }
    function endFind() { finding = false; query = ""; if (spread && kept) { win = kept; kept = ""; } }
    signal hypr(string src)
    signal opening()

    readonly property int travel: 320 // px of finger travel for the whole zoom
    readonly property int total: KeyData.workspaces
    readonly property var all: Array.from({ length: total }, (_, i) => i + 1)
    // the bar stays, with its menus: this much of the top is left to it. None: no bar up there, or a fullscreen window over it
    readonly property int bar: {
        const r = Hyprland.monitors.values.find(m => m.name === w.screen?.name)?.lastIpcObject?.reserved?.[1] ?? 0;
        return r >= 20 && !Hyprland.focusedWorkspace?.hasFullscreen ? r : 0;
    }
    // Hyprland gives an exclusive layer every click, wherever it lands: let go of it while the pointer is on the bar
    property bool atBar: false
    onOpenChanged: atBar = false
    readonly property int gap: Math.round(width / 80)
    readonly property int cap: Theme.size + 16 // name under each cell
    // in use when it opened: these are large. Kept until it closes, so that nothing jumps while a window is dragged into an empty one
    property var busy: [1]
    readonly property var spots: {
        const x = width * 0.025, y = bar + 24, list = spread
            ? strip.ids.map((id, i) => ({ id, x: strip.x + i * (strip.w + strip.gap), y: strip.y, w: strip.w, h: strip.w * height / Math.max(1, width), row: 0, small: false }))
            : Lay.plan(busy, all.filter(id => !busy.includes(id)), { x, y, w: width - 2 * x, h: height - y - 40, gap, cap, ratio: width / Math.max(1, height) });
        return list;
    }
    function spot(id) { return spots.find(s => s.id === id) ?? { id, x: 0, y: 0, w: 1, h: 1, row: 0, small: true }; }
    readonly property real cw: spread ? strip.w : spot(anchorId).w // the one the zoom goes through
    readonly property real ch: cw * height / Math.max(1, width)
    function cellX(id) { return spot(id).x; }
    function cellY(id) { return spot(id).y; }
    function wsAt(x, y) { // workspace below a point, 0 = none
        return spots.find(s => x >= s.x && x <= s.x + s.w && y >= s.y && y <= s.y + s.h)?.id ?? 0;
    }
    // Exposé's strip: the workspaces in use, this one, the named ones, and one empty one to open
    readonly property var strip: {
        const used = {}, here = current();
        for (const x of Hyprland.workspaces.values)
            if (x.id >= 1 && x.id <= w.total && (x.toplevels.values.length || (x.name && x.name !== key(x.id)))) used[x.id] = true;
        used[here] = true;
        const ids = w.all, fresh = ids.find(id => !used[id]) ?? 0;
        const shown = ids.filter(id => used[id]).concat(fresh || []), n = shown.length, gap = Math.round(width * 0.015);
        const cell = Math.min(width * 0.104, (width * 0.94 - (n - 1) * gap) / n);
        return { ids: shown, fresh, gap, w: cell, x: (width - n * cell - (n - 1) * gap) / 2, y: bar + Math.round(width * (bar ? 0.012 : 0.021)) };
    }
    // even steps to the eye: each moment multiplies the size by the same amount; pan follows the size, so one point stays put
    readonly property real full: width / Math.max(1, cw)
    readonly property real zoom: Math.pow(full, 1 - p)
    readonly property real pan: full > 1 ? (full - zoom) / (full - 1) : 1
    readonly property real solid: Math.min(1, p / 0.04) // 0 = the real desktop

    // a resting mouse must not take the selection when the cells slide in under it
    property var rest: null
    function point(id, at, address) {
        if (w.p < 1 || w.naming || w.finding) return;
        if (!w.rest) w.rest = at;
        else if (Math.abs(at.x - w.rest.x) + Math.abs(at.y - w.rest.y) > 6) {
            if (!w.spread) w.sel = id;
            else if (address) w.win = address;
        }
    }
    function icon(cls) { return Quickshell.iconPath(DesktopEntries.heuristicLookup(cls)?.icon ?? cls, "application-x-executable"); }
    function key(id) { return (id - 1).toString(16); }
    function nameOf(id) { // "0 code" → "code", "0" → ""
        const k = key(id), n = Hyprland.workspaces.values.find(x => x.id === id)?.name ?? k;
        return n === k ? "" : n.startsWith(k + " ") ? n.slice(k.length + 1) : n;
    }
    function lstr(s) { return "[==[" + s + "]==]"; }
    function current() { const id = Hyprland.focusedWorkspace?.id ?? 1; return id >= 1 && id <= w.total ? id : 1; }

    function prepare(spread) {
        if (w.p > 0 && w.spread === !!spread) return;
        glide.stop(); drawn.stop(); w.p = 0; w.spread = !!spread; w.away = false;
        w.opening();
        Hyprland.refreshMonitors(); Hyprland.refreshWorkspaces(); Hyprland.refreshToplevels();
        w.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        w.anchorId = w.sel = current();
        w.busy = w.all.filter(id => id === w.anchorId || Hyprland.workspaces.values.find(x => x.id === id)?.toplevels.values.length);
        w.naming = 0; w.drag = null; w.dropId = 0; w.sentTo = 0; w.rest = null; w.kept = ""; w.endFind();
        w.win = Hyprland.activeToplevel ? "0x" + Hyprland.activeToplevel.address : "";
    }
    function settle(to) {
        w.fingers = false; w.open = to; w.naming = 0;
        glide.stop(); drawn.stop();
        glide.to = to ? 1 : 0;
        glide.duration = Math.max(120, (w.spread ? 200 : 340) * Math.abs(glide.to - w.p));
        if (to && w.p === 0) drawn.restart(); else glide.start();
    }
    function show(spread) { prepare(spread); settle(true); }
    // closed where it was opened, also when the window that had the focus was dragged elsewhere: Hyprland would follow it there
    function hide() {
        const id = w.anchorId = current();
        if (w.sentTo && w.sentTo !== id) { then.from = w.sentTo; then.goal = id; then.cmd = "hl.dsp.focus({ workspace = " + id + " })"; then.left = 8; then.restart(); }
        settle(false);
    }
    function toggle() { w.open ? hide() : show(); }
    // the first of two taps opens the leader, which closes this: the second must not open it again
    function leave() { w.left = w.spread; hide(); }
    function expose() { if (w.left) w.left = false; else w.open && w.spread ? hide() : show(true); }
    // Hyprland gives the focus back to the old window when the overview lets go of the keyboard, and with it the old workspace.
    // So: switch, and look whether it stayed, until a third of a second after the overview is gone. Only from where we were, so a quick next key is not undone
    function depart(cmd, id) { then.from = current(); then.goal = id; then.cmd = cmd; then.left = 8; hypr(cmd); settle(false); if (then.from !== id) then.restart(); }
    Timer { id: then; property string cmd; property int from; property int goal; property int left; interval: 40; repeat: true
        onTriggered: { if ((!w.visible && --left <= 0) || w.open || (w.current() !== goal && w.current() !== from)) stop(); else if (w.current() === from) w.hypr(cmd); } }
    function go(id) {
        w.away = id !== current();
        w.anchorId = w.sel = id;
        depart("hl.dsp.focus({ workspace = " + id + " })", id);
    }
    function goWindow(address, id) {
        w.kept = "";
        w.away = id !== current(); w.win = address;
        w.anchorId = w.sel = id;
        depart("hl.dsp.focus({ window = 'address:" + address + "' })", id);
    }
    function send(address, id) {
        hypr("function() yotland_send('" + address + "', " + id + ") end");
        w.sentTo = id;
        relook.restart();
    }
    function rename(id, name) {
        hypr("hl.dsp.workspace.rename({ workspace = " + id + ", name = " + lstr(name.replace(/[\x00-\x1f\]]/g, "")) + " })");
        w.naming = 0;
    }
    // "begin" · "move <px>" · "end <px/ms>" · "toggle" · "expose"
    function event(s) {
        const [what, n] = s.split(" "), v = parseFloat(n);
        if (what === "toggle") toggle();
        else if (what === "expose") expose();
        else if (what === "begin") { if (!w.open) prepare(); glide.stop(); drawn.stop(); w.from = w.p; w.fingers = true; }
        else if (what === "move" && w.fingers) w.p = Math.max(0, Math.min(1, w.from + v / travel));
        else if (what === "end" && w.fingers) {
            const to = Math.abs(v) > 0.35 ? v > 0 : w.p > (w.open ? 0.7 : 0.3);
            if (!to) w.anchorId = current();
            settle(to);
        }
    }

    // opening: the first frames build the pictures and take long; the zoom starts after them, or it would jump
    FrameAnimation { id: drawn; onTriggered: if (currentFrame >= 3) { stop(); glide.start(); } }
    NumberAnimation { id: glide; target: w; property: "p"; easing.type: Easing.OutQuart; onFinished: if (!w.open) w.endFind() }
    Timer { id: relook; interval: 120; onTriggered: Hyprland.refreshToplevels() }
    Connections { // M-3 or a sideways swipe while it is open: follow
        target: Hyprland
        enabled: w.open
        function onRawEvent(ev) {
            if (ev.name === "workspacev2") w.sel = w.anchorId = w.current();
            else if (ev.name === "openlayer" && /^dms:/.test(ev.data) && !/toast|osd|notification|tooltip|bar|dock/.test(ev.data)) w.hide(); // a menu of the bar: make room for it
            else if (/^(openwindow|closewindow|movewindowv2|togglegroup)$/.test(ev.name)) relook.restart();
        }
    }

    readonly property var frost: mist
    visible: open || p > 0 || fingers
    color: "transparent"
    mask: Region { y: w.atBar ? w.bar : 0; width: w.width; height: w.height - y }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yotland:overview"
    WlrLayershell.keyboardFocus: !open ? WlrKeyboardFocus.None : atBar ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive

    property string wall: ""
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/wallpick/current"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: w.wall = Theme.still(text().trim())
    }

    Item { width: w.width; height: w.bar; HoverHandler { onHoveredChanged: if (hovered && w.open) w.atBar = true } }
    Item { // all but the bar
        y: w.bar; width: w.width; height: w.height - w.bar
        clip: true
        HoverHandler { onHoveredChanged: if (hovered) w.atBar = false }
        Item {
            y: -w.bar; width: w.width; height: w.height
            Item { // the wallpaper, going out of focus as it steps back
                anchors.fill: parent
                opacity: w.solid
                Rectangle { anchors.fill: parent; color: Theme.base }
                Image {
                    anchors.fill: parent
                    source: w.wall
                    sourceSize.width: w.width
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Frost { id: mist; anchors.fill: parent; wall: w.wall; opacity: Math.min(1, w.p * (w.spread ? 1.5 : 4)) }
                Rectangle { anchors.fill: parent; color: Theme.base; opacity: mist.opacity * (Theme.mode === "light" ? 0.42 : 0.38) }
                Melt { o: w; opacity: mist.opacity }
            }
            MouseArea { anchors.fill: parent; onClicked: w.naming ? w.naming = 0 : w.hide() }

            Ear { id: ear }
            Item {
                id: keys
                anchors.fill: parent
                focus: w.open && !w.naming && !w.finding
                Keys.forwardTo: [ear]
                Keys.onPressed: ev => {
                    if (w.spread) return ex.item?.pressed(ev);
                    const k = ev.key, step = { [Qt.Key_Left]: "left", [Qt.Key_H]: "left", [Qt.Key_Right]: "right", [Qt.Key_L]: "right",
                        [Qt.Key_Up]: "up", [Qt.Key_K]: "up", [Qt.Key_Down]: "down", [Qt.Key_J]: "down", [Qt.Key_Tab]: "right", [Qt.Key_Backtab]: "left" }[k];
                    if (ev.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier)) return;
                    ev.accepted = true;
                    if (step) w.sel = w.spots[Lay.step(w.spots, w.spots.findIndex(s => s.id === w.sel), step)].id;
                    else if (k === Qt.Key_Escape) w.hide();
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) w.go(w.sel);
                    else if (k === Qt.Key_Slash || k === Qt.Key_F) w.finding = true;
                    else if (k === Qt.Key_R || k === Qt.Key_F2) w.naming = w.sel;
                    else if (/^[0-9a-f]$/.test(ev.text) && parseInt(ev.text, 16) < w.total) w.go(parseInt(ev.text, 16) + 1);
                }
            }

            Loader { id: ex; active: w.visible && w.spread; anchors.fill: parent; sourceComponent: Expose { o: w } }

            Loader {
                active: w.visible && !w.spread
                anchors.fill: parent
                sourceComponent: Item {
                    id: world
                    opacity: w.solid
                    transform: [
                        Scale { xScale: w.zoom; yScale: w.zoom },
                        Translate { // the anchor cell slides from "fills the screen" to its place
                            x: w.cellX(w.anchorId) * (w.pan - w.zoom)
                            y: w.cellY(w.anchorId) * (w.pan - w.zoom)
                        }
                    ]
                    Repeater {
                        model: w.total
                        OverviewCell { required property int index; o: w; wsId: index + 1 }
                    }
                }
            }
        }
    }

    Text { // the two keys nobody would guess, and the way out
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
        visible: !w.finding && !w.spread && !w.naming
        opacity: w.p * w.p
        text: "/ find        r name        esc"
        font { family: Theme.ui; pixelSize: Theme.size - 3 }
        color: Theme.soft
    }

    function findWith(text) { w.kept = w.win; w.finding = true; findInput.text = text; }
    Rectangle { // find a window: sits where the hints were; in Exposé in the middle, over the pictures
        id: field
        visible: w.finding
        opacity: w.p * w.p
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: w.spread ? Math.round(w.height * 0.47) : 6 }
        width: 420; height: w.spread ? 52 : 34; radius: 8
        color: w.spread ? Qt.tint(Theme.base, Theme.wash(0.1)) : Theme.wash(0.12)
        border { width: w.spread ? 1 : 0; color: Theme.wash(0.3) }
        Ds.Icon { id: lens; visible: w.spread; name: "search"; color: Theme.fg; size: Math.round(Theme.size * 1.35); anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter } }
        TextInput {
            id: findInput
            anchors { left: w.spread ? lens.right : parent.left; right: count.left; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 10 }
            clip: true
            font { family: Theme.ui; pixelSize: w.spread ? Math.round(Theme.size * 1.35) : Theme.size }
            color: Theme.fg
            selectionColor: Theme.wash(0.25); selectedTextColor: Theme.fg
            onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
            onTextChanged: { w.query = text; if (w.spread && !text && activeFocus) w.endFind(); }
            Keys.forwardTo: [ear]
            Keys.onEscapePressed: w.endFind()
            Keys.onPressed: ev => {
                const n = w.hits.length, step = { [Qt.Key_Tab]: 1, [Qt.Key_Down]: 1, [Qt.Key_Backtab]: -1, [Qt.Key_Up]: -1 }[ev.key]
                    ?? (w.spread ? { [Qt.Key_Right]: 1, [Qt.Key_Left]: -1 }[ev.key] : 0);
                if (!step) return;
                ev.accepted = true;
                if (n) w.hit = (w.hit + step + n) % n;
            }
            onAccepted: if (w.found) w.goWindow(w.found.address, w.found.id)
            Text { visible: !findInput.text; text: "find"; font: findInput.font; color: Theme.soft }
        }
        Text {
            id: count
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            readonly property string lost: w.spread && w.found && w.found.id !== w.current() ? w.found.title : "" // on another workspace: say which window it is
            width: Math.min(implicitWidth, 230); elide: Text.ElideRight
            text: !w.query.trim() ? "" : lost || (w.hits.length ? "" : "none")
            font { family: Theme.ui; pixelSize: Theme.size - 3 }
            color: Theme.soft
        }
    }
}
