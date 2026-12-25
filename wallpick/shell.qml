// wallpick: wallpaper shelf (M-w). Glass card on the overlay layer, cover-flow shelf of thumbnails, one instance.
// Data + actions = livewall (scripts/livewall.sh): `list` (TSV), `<file>` (set), `freeze [toggle]`, `thumbs`.
// Run: wallpick (pkgs/wallpick.nix) = ipc toggle, else `qs -p <this dir> -n -d` with WALLPICK_OPEN=1.
// IPC: qs ipc -p <this dir> call wallpick toggle | open | hide | step <±n> | only <all|video|shader|still>
// Keys: ←→ / wheel browse · ⏎ / click centre = set + close · Tab / 1-4 filter · / search · f freeze · Esc / click outside close
// Borrowed (wallpaperCarousel, qs-wallpaper-picker): thumbs kept warm in memory by the resident daemon, zoom-then-close on
// pick, live preview on the centre video card, name search.
// Perf (laptop iGPU): a live wallpaper makes Hyprland re-blur everything above it each frame (75-110% iGPU), so
// 1) the wallpaper is paused while the shelf is up, 2) only the two pills are blurred (own small layers); the full-screen
// card layer isn't (namespace outside ^yotland:), 3) list reloads that change nothing don't reset the model.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: root
    property bool open: false
    property var walls: []        // [{ kind, path, thumb, strip, title }]
    property string cur: ""       // file livewall is showing
    property bool frozen: false
    property string filter: Quickshell.env("WALLPICK_FILTER") || "all"
    readonly property var filters: [["all", "All"], ["video", "Live"], ["shader", "Shaders"], ["still", "Stills"]]
    property string query: ""
    property bool searching: false
    property bool picking: false  // zoom-out beat between pick and close
    property string listed: ""    // last `livewall list` output: unchanged → keep the model (no delegate rebuild)
    // apply = resume unless frozen / on battery; after a pick, `livewall <file>` sets the new one's state itself
    onOpenChanged: if (open || !picking) Quickshell.execDetached(["livewall", open ? "pause" : "apply"])
    readonly property var shown: walls.filter(w => (filter === "all" || w.kind === filter)
        && (!query || w.title.toLowerCase().includes(query.toLowerCase())))

    function title(p) { // "new-york-night.mp4" → "New York Night"
        const acr = ["iss", "nyc", "uk", "usa"];
        return p.split("/").pop().replace(/\.[^.]+$/, "").split(/[-_ ]+/).filter(w => w)
            .map(w => acr.includes(w.toLowerCase()) ? w.toUpperCase() : w[0].toUpperCase() + w.slice(1)).join(" ");
    }
    function parse(txt) {
        if (txt === root.listed) return;
        root.listed = txt;
        const rows = txt.trim().split("\n").map(l => l.split("\t"));
        const head = rows.find(r => r[0] === "cur");
        if (head) { root.cur = head[1]; root.frozen = head[2] === "1"; }
        root.walls = rows.filter(r => r[0] !== "cur" && r.length >= 3)
            .map(r => ({ kind: r[0], path: r[1], thumb: r[2], strip: r[3] ?? "", title: title(r[1]) }));
        shelf.focusOn(root.cur);
    }
    function show() {
        const mon = Hyprland.focusedMonitor?.name;
        win.screen = Quickshell.screens.find(s => s.name === mon) ?? Quickshell.screens[0];
        root.query = ""; root.searching = false; root.picking = false;
        root.open = true;
        lister.running = true; // re-read: new files, current pick
        thumber.running = true; // render any missing thumbs, then re-read
    }
    function setFilter(f) { root.filter = f; Qt.callLater(() => shelf.focusOn(root.cur)); }
    function cycle(d) {
        const i = filters.findIndex(f => f[0] === root.filter);
        setFilter(filters[(i + d + filters.length) % filters.length][0]);
    }
    function apply(w) {
        if (!w || root.picking) return;
        Quickshell.execDetached(["livewall", w.path]);
        root.cur = w.path;
        root.picking = true;
        closer.restart();
    }
    function search(k, txt) { // keys while searching; false = not consumed
        if (k === Qt.Key_Escape) { root.searching = false; root.query = ""; }
        else if (k === Qt.Key_Backspace) { if (root.query) root.query = root.query.slice(0, -1); else root.searching = false; }
        else if (txt && txt >= " " && k !== Qt.Key_Return && k !== Qt.Key_Enter) root.query += txt;
        else return false;
        Qt.callLater(() => shelf.positionViewAtIndex(0, PathView.Center));
        return true;
    }
    function freeze() {
        root.frozen = !root.frozen;
        Quickshell.execDetached(["livewall", "freeze", root.frozen ? "on" : "off"]);
    }

    Process { id: lister; command: ["livewall", "list"]; stdout: StdioCollector { onStreamFinished: root.parse(text) } }
    Timer { id: closer; interval: 260; onTriggered: { root.open = false; root.picking = false; } }
    Process { id: thumber; command: ["livewall", "thumbs"]; onExited: lister.running = true }

    IpcHandler {
        target: "wallpick"
        function toggle(): void { if (root.open) root.open = false; else root.show(); }
        function open(): void { root.show(); }
        function hide(): void { root.open = false; }
        function step(n: int): void { for (let i = 0; i < Math.abs(n); i++) n > 0 ? shelf.incrementCurrentIndex() : shelf.decrementCurrentIndex(); }
        function only(f: string): void { root.setFilter(f); }
    }

    Component.onCompleted: if (Quickshell.env("WALLPICK_OPEN") === "1") root.show()

    Connections { // leaving the workspace closes it
        target: Hyprland
        function onRawEvent(ev) { if (root.open && ev.name === "workspacev2") root.open = false; }
    }

    PanelWindow {
        id: win
        visible: root.open || stage.opacity > 0
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "wallpick" // no blur rule: cards are opaque, blurring a full-screen layer costs every frame
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        Repeater { // warm the pixmap cache (same url as Shelf's cards; thumbs are 960×600 already): reopening is instant
            model: root.walls
            Image { required property var modelData; visible: false; asynchronous: true; source: modelData.thumb ? "file://" + modelData.thumb : "" }
        }

        Item {
            anchors.fill: parent
            focus: root.open
            Keys.onPressed: ev => {
                const k = ev.key;
                if (root.searching && root.search(k, ev.text)) { ev.accepted = true; return; }
                if (k === Qt.Key_Slash) root.searching = true;
                else if (k === Qt.Key_Escape || k === Qt.Key_Q) root.open = false;
                else if (k === Qt.Key_Left || k === Qt.Key_H) shelf.decrementCurrentIndex();
                else if (k === Qt.Key_Right || k === Qt.Key_L) shelf.incrementCurrentIndex();
                else if (k === Qt.Key_Home) shelf.currentIndex = 0;
                else if (k === Qt.Key_End) shelf.currentIndex = shelf.count - 1;
                else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) root.apply(root.shown[shelf.currentIndex]);
                else if (k === Qt.Key_Tab) root.cycle(1);
                else if (k === Qt.Key_Backtab) root.cycle(-1);
                else if (k >= Qt.Key_1 && k <= Qt.Key_4) root.setFilter(root.filters[k - Qt.Key_1][0]);
                else if (k === Qt.Key_F) root.freeze();
                ev.accepted = true;
            }
        }

        // no panel: cards float on the desktop; controls = two small glass pills (Pill: own blurred layers)
        Item {
            id: stage
            anchors.fill: parent
            opacity: root.open && !root.picking ? 1 : 0
            scale: root.open ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            Shelf {
                id: shelf
                width: parent.width
                height: Math.min(parent.height * 0.56, 640)
                anchors.centerIn: parent
                model: root.shown
                cur: root.cur
                picking: root.picking
                onChosen: w => root.apply(w)
            }
            Controls { // click twin of the bar pill's controls (see Controls.qml): same spot, invisible
                opacity: 0
                x: (parent.width - bar.implicitWidth) / 2 + 4; y: bar.top + (bar.implicitHeight - height) / 2
                filters: root.filters; walls: root.walls; filter: root.filter; frozen: root.frozen
                onPicked: v => root.setFilter(v)
                onFroze: root.freeze()
            }
        }
    }

    // pills map a frame after the card layer (they wait for stage.opacity > 0), so they stack above it
    // filter · freeze, floating above the shelf
    Pill {
        id: bar
        top: shelf.cardTop - implicitHeight - 18
        implicitWidth: barRow.width + 8; implicitHeight: 41
        Controls {
            id: barRow
            anchors.centerIn: parent
            filters: root.filters; walls: root.walls; filter: root.filter; frozen: root.frozen
            onPicked: v => root.setFilter(v)
            onFroze: root.freeze()
        }
    }

    // name of the centre card, under the reflections
    Pill {
        id: foot
        readonly property var w: root.shown[shelf.currentIndex]
        top: shelf.cardBottom + 18
        implicitWidth: footRow.width + 32; implicitHeight: 35
        Row {
            id: footRow
            anchors.centerIn: parent
            spacing: 10
            Text {
                text: root.searching ? "/ " + root.query + "▏" : foot.w?.title ?? (root.walls.length ? "nothing here" : "loading…")
                font { family: Theme.ui; pixelSize: 15; weight: Font.DemiBold }
                color: Theme.fg
            }
            Text {
                anchors.baseline: parent.children[0].baseline
                visible: !root.searching
                text: foot.w ? ({ video: "live", shader: "shader", still: "still" })[foot.w.kind] + (foot.w.path === root.cur ? " · current" : "") : ""
                font { family: Theme.ui; pixelSize: 13 }
                color: Theme.fg2
            }
        }
    }
}
