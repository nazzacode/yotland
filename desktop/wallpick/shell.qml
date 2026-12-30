// Yotland's picker on Wallpick's program (Super+W): thumbnails floating on the overlay layer, their words on two small panes of glass.
// Replaces shell/ of the wallpick package (pkgs/default.nix). Data and actions = bin/wallpick: `list` (tab-separated), `<file>`,
// `fav <file>` (star; pkgs/patches/wallpick-fav.patch), `freeze`, `thumbs`. One instance, resident: it also draws the stills (Backdrop.qml)
// and tells the program what only a Wayland client can see.
// IPC: qs ipc -p <this dir> call wallpick toggle [screen] | open | hide | reread | step <±n> | only <all | fav | video | shader | still | a group's name> | colour <name>
// Keys: ←→ / wheel browse · ⏎ / click centre = set + close · Tab / 1-9 group · c colour · / search all · f favourite · p stand still · Esc / click outside close
// Started at login and stays. Shut for three minutes → it lets go of the pictures (300 MB); the next Super+W reads them again, the ones you see first.
// Cheap: the wallpaper is held while the shelf is up; only the two panes are blurred, never the full screen; a list that says nothing
// new does not build the cards again.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

ShellRoot {
    id: root
    readonly property string bin: Quickshell.env("WALLPICK") || "wallpick"
    readonly property var run: a => Quickshell.execDetached([bin, ...a])
    property bool open: false
    property var walls: []        // [{ kind, path, thumb, strip, title }]
    property string cur: ""       // the file on screen
    property bool frozen: false
    property string filter: "all"
    property var favs: []         // file names with a star, now
    property var lead: []         // … as they were when the row was last laid out: starring a card must not make it jump away
    property var groups: []       // [[name, file name without ending, …]]: ~/Pictures/wallpapers/groups.txt
    property string colour: ""    // one of `colours`, "" = any; on top of the group
    readonly property var colours: [["red", "#d9705f"], ["gold", "#e0b163"], ["green", "#86ad72"], ["teal", "#6cb0aa"], ["blue", "#6f9bd6"], ["purple", "#9a86d0"], ["pink", "#dc93b8"], ["grey", "#a9a9ae"]]
        .filter(c => walls.some(w => w.colour === c[0]))
    readonly property var filters: [["all", "All"], ["fav", "Favourites"], ["video", "Live"]].concat(groups.length ? groups.map(g => [g[0], g[0]]) : [["shader", "Shaders"], ["still", "Stills"]])
    property string query: ""
    property bool searching: false
    readonly property bool up: open || stage.opacity > 0
    property bool awake: false    // the pictures are in memory
    property bool rested: false   // open long enough: now the slow things (the pictures further along, missing thumbs)
    property bool picking: false  // zoom-out beat between pick and close
    property string listed: ""    // last cards: unchanged → keep the model
    onOpenChanged: run(["flag", "open", open ? "1" : "0"])
    readonly property var shown: { // All: favourites stand first, in the order they were starred. A search looks through everything
        const some = inGroup();
        return colour && !query ? some.filter(w => w.colour === colour).sort((a, b) => a.hue - b.hue) : some;
    }
    function inGroup() {
        if (query) return walls.filter(w => w.title.toLowerCase().includes(query.toLowerCase()));
        const mine = lead.map(n => walls.find(w => name(w.path) === n)).filter(w => w);
        if (filter === "fav") return mine;
        if (filter === "all") return mine.concat(walls.filter(w => !mine.includes(w)));
        const group = groups.find(g => g[0] === filter);
        if (group) return group.slice(1).map(n => walls.find(w => stem(w.path) === n)).filter(w => w);
        return walls.filter(w => w.kind === filter);
    }
    function stem(p) { return name(p).replace(/\.[^.]+$/, ""); }
    function name(p) { return p.split("/").pop(); }

    // ---- what only a Wayland client can see
    readonly property bool hidden: { // every screen has a fullscreen or maximised window on it; one screen: the active window counts
        const full = t => t && (t.fullscreen || t.maximized);
        const a = ToplevelManager.activeToplevel;
        if (Quickshell.screens.length < 2) return !!(a?.activated && full(a));
        const on = ToplevelManager.toplevels.values.filter(full).flatMap(t => t.screens.map(s => s.name));
        return Quickshell.screens.every(s => on.includes(s.name));
    }
    onHiddenChanged: run(["flag", "covered", hidden ? "1" : "0"])
    readonly property bool moves: ![undefined, "still"].includes(walls.find(w => w.path === cur)?.kind)
    readonly property bool unplugged: UPower.onBattery
    onUnpluggedChanged: run(["apply"])
    Timer { interval: 60000; running: true; repeat: true; onTriggered: root.run(["apply"]) } // no UPower: noticed within a minute
    readonly property string outputs: Quickshell.screens.map(s => s.name).join(" ")
    property string known: ""
    onOutputsChanged: { measure(); if (known !== "" && outputs !== "" && outputs !== known) replug.restart(); if (outputs !== "") known = outputs; }
    Timer { id: replug; interval: 2000; onTriggered: if (root.moves) root.run([root.cur]) } // players miss a new or woken screen
    function measure() { run(["screens", String(Math.round(Quickshell.screens.reduce((n, s) => n + s.width * s.height * s.devicePixelRatio ** 2, 0) / 1000))]); }

    function title(p) { // "new-york-night.mp4" → "New York Night"
        const acr = ["iss", "nyc", "uk", "usa"];
        return p.split("/").pop().replace(/\.[^.]+$/, "").split(/[-_ ]+/).filter(w => w)
            .map(w => acr.includes(w.toLowerCase()) ? w.toUpperCase() : w[0].toUpperCase() + w.slice(1)).join(" ");
    }
    function parse(txt) {
        const rows = txt.trim().split("\n").map(l => l.split("\t"));
        const head = rows[0], cards = txt.slice(txt.indexOf("\n"));
        if (head[0] !== "cur") return;
        const moved = head[1] !== root.cur;
        root.cur = head[1]; root.frozen = head[2] === "1";
        if (cards !== root.listed) {
            root.listed = cards;
            root.favs = rows.filter(r => r[0] === "fav").map(r => r[1]);
            root.groups = rows.filter(r => r[0] === "group" && r.length > 1).map(r => r.slice(1));
            root.walls = rows.filter(r => ["video", "shader", "still"].includes(r[0]) && r[1])
                .map(r => ({ kind: r[0], path: r[1], thumb: r[2] ?? "", strip: r[3] ?? "", title: title(r[1]), colour: (r[4] ?? "").split(" ")[0], hue: ((+(r[4] ?? "").split(" ")[1] || 0) + 30) % 360 }));
            root.lead = root.favs;
            shelf.focusOn(root.cur);
        } else if (moved && !root.open) shelf.focusOn(root.cur);
    }
    function show(name) {
        win.screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
        root.awake = true; root.rested = false;
        root.query = ""; root.colour = ""; root.searching = false; root.picking = false; root.lead = root.favs;
        root.open = true;
        shelf.focusOn(root.cur);
        read(); // new files, current pick
    }
    function setFilter(f) { root.lead = root.favs; root.filter = f; Qt.callLater(() => shelf.focusOn(root.cur)); }
    function setColour(c) { root.lead = root.favs; root.colour = c === root.colour ? "" : c; Qt.callLater(() => shelf.focusOn(root.cur)); }
    function cycleColour() { const all = [""].concat(colours.map(c => c[0])); setColour(all[(all.indexOf(colour) + 1) % all.length] || colour); }
    function cycle(d) {
        const i = filters.findIndex(f => f[0] === root.filter);
        setFilter(filters[(i + d + filters.length) % filters.length][0]);
    }
    function apply(w) {
        if (!w || root.picking) return;
        run([w.path]);
        root.cur = w.path;
        root.picking = true;
        closer.restart();
    }
    function search(k, txt) { // keys while searching; false = not consumed
        if (k === Qt.Key_Escape) { root.searching = false; root.query = ""; }
        else if (k === Qt.Key_Backspace) { if (root.query) root.query = root.query.slice(0, -1); else root.searching = false; }
        else if (txt && txt >= " " && k !== Qt.Key_Return && k !== Qt.Key_Enter) root.query += txt;
        else return false;
        Qt.callLater(() => shelf.goTo(0));
        return true;
    }
    function star(w) {
        if (!w) return;
        const n = name(w.path);
        root.favs = root.favs.includes(n) ? root.favs.filter(f => f !== n) : root.favs.concat(n);
        run(["fav", w.path]);
    }
    function freeze() {
        root.frozen = !root.frozen;
        run(["freeze", root.frozen ? "on" : "off"]);
    }

    Process { id: lister; command: [root.bin, "list"]; stdout: StdioCollector { onStreamFinished: root.parse(text) }
        onExited: if (root.stale) { root.stale = false; Qt.callLater(root.read); } }
    Process { id: thumber; command: [root.bin, "thumbs"]; onExited: root.read() }
    Timer { id: again; interval: 700; repeat: true; running: thumber.running && root.open; onTriggered: root.read() } // cards fill in as thumbs land
    property bool stale: false // asked again while reading: read once more
    function read() { if (lister.running) stale = true; else lister.running = true; }
    Timer { id: closer; interval: 260; onTriggered: { root.open = false; root.picking = false; } }
    Timer { interval: 700; running: root.open && !root.rested; onTriggered: { root.rested = true; thumber.running = true; } } // draw missing thumbnails, then read again
    Timer { interval: 180000; running: root.awake && !root.up; onTriggered: { root.awake = false; gc(); } }

    IpcHandler {
        target: "wallpick"
        function ping(): void {}
        function toggle(screen: string): void { if (root.open) root.open = false; else root.show(screen); }
        function open(): void { root.show(""); }
        function hide(): void { root.open = false; }
        function reread(): void { root.read(); }
        function step(n: int): void { for (let i = 0; i < Math.abs(n); i++) n > 0 ? shelf.incrementCurrentIndex() : shelf.decrementCurrentIndex(); }
        function only(f: string): void { root.setFilter(f); }
        function colour(c: string): void { root.setColour(c); }
    }

    Component.onCompleted: { measure(); run(["flag", "covered", hidden ? "1" : "0"]); run(["flag", "open", "0"]); read(); }

    Connections { // leaving the workspace closes it
        target: Hyprland
        function onRawEvent(ev) { if (root.open && ev.name === "workspacev2") root.open = false; }
    }

    Backdrop { file: /\.(png|jpe?g|webp)$/i.test(root.cur) ? root.cur : "" }

    // first the panes, then the cards' window: it must lie above them
    Pane { id: headPane; screen: win.screen; place: head; stage: stage; visible: root.up }
    Pane { screen: win.screen; place: foot; stage: stage; visible: root.up }
    PanelWindow {
        id: win
        visible: root.up && headPane.backingWindowVisible
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "wallpick" // no blur rule: cards are opaque, blurring a full-screen layer costs every frame
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        Repeater { // warm the pixmap cache (same url as Shelf's cards; thumbs are 960×600 already): reopening is instant
            model: root.awake && root.rested ? root.walls : []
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
                else if (k >= Qt.Key_1 && k <= Qt.Key_9) { const g = root.filters[k - Qt.Key_1]; if (g) root.setFilter(g[0]); }
                else if (k === Qt.Key_F) root.star(root.shown[shelf.currentIndex]);
                else if (k === Qt.Key_C) root.cycleColour();
                else if (k === Qt.Key_P) root.freeze();
                ev.accepted = true;
            }
        }

        // the cards float on the desktop; only the words have a small ground of their own (Ground), so they read over anything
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
                height: Math.round(Math.min(parent.height * 0.32, parent.width * 0.24))
                y: Math.round((parent.height - height) / 2)
                model: root.awake ? root.shown : []
                cur: root.cur
                picking: root.picking
                frozen: root.frozen
                favs: root.favs
                onChosen: w => root.apply(w)
                onStarred: w => root.star(w)
            }
            component Bar: Item { // room for words, over its Pane
                default property alias content: inner.data
                x: Math.round((parent.width - width) / 2)
                width: inner.width + Theme.px(32); height: Theme.px(36)
                MouseArea { anchors.fill: parent } // a click beside a word is not a click outside
                Item { id: inner; anchors.centerIn: parent; width: childrenRect.width; height: childrenRect.height }
            }
            Bar {
                id: head
                y: shelf.y - height - Theme.px(16)
                Label {
                    readonly property var w: root.shown[shelf.currentIndex]
                    text: root.searching ? "/ " + root.query + "▏" + (root.shown.length ? "" : "  nothing found") : w?.title ?? (!root.walls.length ? "No wallpapers yet. Put some in ~/Pictures/Wallpapers"
                        : root.filter === "fav" ? "No favourites yet. F makes one" : "None of this kind yet")
                    font.pixelSize: Theme.px(16)
                }
            }
            Bar {
                id: foot
                y: shelf.y + shelf.height + Theme.px(16)
                Row {
                    spacing: Theme.px(18)
                    Words {
                        options: root.filters
                        value: root.filter
                        onPicked: v => root.setFilter(v)
                    }
                    component Line: Rectangle { width: 1; height: Theme.px(16); anchors.verticalCenter: parent.verticalCenter; color: Theme.ink(0.2) }
                    Line { visible: root.colours.length > 0 }
                    Row { // rough colours: click one, click it again for all
                        visible: root.colours.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.px(10)
                        Repeater {
                            model: root.colours
                            Rectangle {
                                id: dot
                                required property var modelData
                                readonly property bool chosen: root.colour === modelData[0]
                                width: Theme.px(14); height: width; radius: width / 2
                                color: modelData[1]
                                opacity: chosen || !root.colour || over.containsMouse ? 1 : 0.45
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                                Rectangle { anchors.fill: parent; anchors.margins: -Theme.px(3); radius: width / 2; color: "transparent"; border.color: Theme.ink(0.9); border.width: 1.5; visible: dot.chosen }
                                MouseArea { id: over; anchors.fill: parent; anchors.margins: -Theme.px(5); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.setColour(dot.modelData[0]) }
                            }
                        }
                    }
                    Line {}
                    Toggle { // every live wallpaper stands still; P does the same
                        text: "Freeze"
                        on: root.frozen
                        onClicked: root.freeze()
                    }
                }
            }
        }
    }
}
