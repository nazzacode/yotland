// The settings, the only ones. As GNOME does it: a short list of pages, one page each, plain rows.
// Rows with a command behind them: rows.json (read live, so a new one needs no build), understood by rows.js. Nothing is kept here: a value is
// read from where it lives and set with the command that has always set it. Displays, network, bluetooth and sound draw the shell's services.
// Stands in for the shell's own SettingsModal (design/dms/install.sh): same name, same functions, its thirty pages are not reachable.
// Keys: ↑ ↓ or j k a row · ← → or h l change · Enter = next, or do it · Ctrl+↑ ↓ or Tab a page · letters search · Esc
import QtQuick
import Quickshell
import Quickshell.Io
import qs.DankCommon.Common
import qs.DankCommon.Ds
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.ControlCenter.Details
import "rows.js" as S

DankFloatingWindow {
    id: w
    readonly property var pages: S.pages
    // names other parts of the shell still use for the pages it had
    readonly property var olds: [[/^(display|gamma)/, "displays"], [/^network/, "network"], [/^(audio|sounds|media)/, "sound"], [/^(wallpaper|theme|typography|personalization)/, "look"],
        [/^(dankbar|dock|workspace|launcher|notification|osd|frame|dank_|desktop_)/, "bar"], [/^key/, "keys"], [/^(battery|lock|power|greeter)/, "power"]]
    property int currentTabIndex: 4
    readonly property string page: pages[currentTabIndex]?.id ?? "look"

    // ---- what the shell calls
    signal closingModal
    property alias shouldBeVisible: w.visible
    function show() {
        if (visible && !backingWindowVisible)
            visible = false;
        visible = true;
    }
    function hide() { visible = false; }
    function toggle() { visible && backingWindowVisible ? hide() : show(); }
    function resolveTabIndex(name: string): int {
        const known = pages.find(p => p.id === name)?.id, row = known ? null : rows.find(r => r.id === name), id = known ?? row?.page ?? olds.find(o => o[0].test(name))?.[1] ?? "about";
        if (row) at = row.id;
        return pages.findIndex(p => p.id === id);
    }
    function setTabIndex(i: int) {
        query = "";
        if (i >= 0 && i < pages.length)
            currentTabIndex = i;
    }
    function showWithTab(i: int) { setTabIndex(i); show(); }
    function showWithTabName(name: string) { setTabIndex(resolveTabIndex(name)); show(); }
    function showKeybindsSearch(q: string) { showWithTabName("keys"); }
    function openPluginSettings(id: string) { showWithTabName("about"); }

    // ---- rows and values
    property var rows: []
    // parts that are off unless asked for (modules/extras.nix), one line
    readonly property var extras: extrasFile.text().trim().split(" ")
    FileView { id: extrasFile; path: "/etc/yotland/extras"; blockLoading: true; printErrors: false }
    property string query: ""
    property string at: "" // the row under the keyboard
    readonly property var here: rows.filter(r => r.page === page && fits(r))
    readonly property var hits: query ? S.find(rows.filter(fits), query) : here
    readonly property var found: query ? S.find(pages, query) : []
    function fits(r) { return r.need === "battery" ? BatteryService.batteryAvailable : r.need ? !!said[r.id] : true; }
    readonly property var live: ({ mode: SessionData.isLightMode ? "light" : "dark", glass: GlassState.level, size: Tokens.k, font: Tokens.font, ws: Tokens.ws })
    property var said: ({}) // by the commands
    property var wish: ({}) // chosen just now, on its way
    function value(r) { return !r ? undefined : wish[r.id] ?? (r.live ? live[r.live] : said[r.id]); }
    readonly property string dots: (Quickshell.env("YOTLAND_DIR") || "/etc/yotland/root")
    function sh(cmd) { return ["sh", "-c", 'B=$1; S="${XDG_STATE_HOME:-$HOME/.local/state}/yotland"; PATH="$B:$PATH"; ' + cmd, "settings", dots + "/bin"]; }

    FileView {
        path: w.dots + "/design/settings/rows.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { w.rows = JSON.parse(text()).filter(r => !r.part || w.extras.includes(r.part)); } catch (e) { console.warn("rows.json:", e); } }
    }
    Instantiator {
        id: asks
        model: w.rows.filter(r => r.now)
        Process {
            required property var modelData
            command: w.sh(modelData.now)
            running: true
            stdout: StdioCollector { onStreamFinished: w.said = Object.assign({}, w.said, { [modelData.id]: text.trim() }) }
        }
    }
    function ask(id) {
        for (let i = 0; i < asks.count; i++)
            if (!id || asks.objectAt(i).modelData.id === id)
                asks.objectAt(i).running = true;
    }
    // one command at a time, and of several quick changes only the last
    property var line: []
    function put(r, v) {
        if (v === null || v === undefined)
            return;
        wish = Object.assign({}, wish, { [r.id]: v });
        line = [...line.filter(x => x[0] !== r), [r, v]];
        go();
    }
    function go() {
        if (doer.running || !line.length)
            return;
        const [r, v] = line[0];
        line = line.slice(1);
        doer.row = r;
        doer.command = sh(S.command(r, v));
        doer.running = true;
    }
    Process {
        id: doer
        property var row: null
        stderr: StdioCollector { id: words }
        onExited: code => {
            if (code)
                ToastService.showError(row.name, words.text.trim().split("\n").pop() || "exit " + code);
            if (row.now)
                w.ask(row.id);
            settle.restart();
            Qt.callLater(w.go);
        }
    }
    Timer { id: settle; interval: 700; onTriggered: if (!doer.running && !w.line.length) w.wish = {} } // by now the real value is back

    function act(r) {
        const k = S.kind(r), v = value(r);
        if (k === "switch")
            put(r, S.over(r, v));
        else if (k === "choice")
            put(r, S.next(r, v));
        else if (S.may(r, v))
            Quickshell.execDetached(sh(r.run));
    }
    function turn(by) {
        const r = hits.find(r => r.id === at);
        if (r)
            put(r, S.kind(r) === "switch" ? (S.isOn(r, value(r)) === by > 0 ? null : S.over(r, value(r))) : S.step(r, value(r), by));
    }
    function move(by) {
        if (!hits.length)
            return;
        const i = hits.findIndex(r => r.id === at);
        at = hits[i < 0 ? (by > 0 ? 0 : hits.length - 1) : Math.max(0, Math.min(hits.length - 1, i + by))].id;
    }
    onQueryChanged: at = query ? hits[0]?.id ?? "" : ""

    // a list to choose from, under the thing that was pressed
    function pop(from, words, now, done) {
        const p = from.mapToItem(over, from.width, from.height + 4);
        choices.at = now;
        choices.done = done;
        choices.model = words;
        const tall = Math.min(choices.most, choices.implicitHeight);
        choices.x = Math.max(8, Math.min(over.width - choices.width - 8, p.x - choices.width));
        choices.y = p.y + tall > over.height - 8 ? Math.max(8, p.y - from.height - 8 - tall) : p.y;
        over.visible = true;
    }

    objectName: "settingsModal"
    title: "Settings"
    minimumSize: Qt.size(640, 420)
    implicitWidth: Math.round(860 * Tokens.k)
    implicitHeight: Math.round(620 * Tokens.k)
    visible: false
    onClosed: hide()
    onVisibleChanged: {
        if (visible) {
            ask("");
            Qt.callLater(() => keys.forceActiveFocus());
        } else {
            query = at = "";
            closingModal();
        }
    }

    FocusScope {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: ev => {
            const k = ev.key, t = ev.text, ctrl = ev.modifiers & Qt.ControlModifier, plain = !w.query;
            ev.accepted = true;
            if (over.visible) {
                if (k === Qt.Key_Escape) over.visible = false;
                else if (k === Qt.Key_Down || t === "j") choices.at = Math.min(choices.model.length - 1, choices.at + 1);
                else if (k === Qt.Key_Up || t === "k") choices.at = Math.max(0, choices.at - 1);
                else if (k === Qt.Key_Return || k === Qt.Key_Enter) choices.take(choices.at);
            }
            else if (k === Qt.Key_Escape) w.query ? w.query = "" : w.hide();
            else if (k === Qt.Key_Tab || ctrl && k === Qt.Key_Down) w.setTabIndex((w.currentTabIndex + 1) % w.pages.length);
            else if (k === Qt.Key_Backtab || ctrl && k === Qt.Key_Up) w.setTabIndex((w.currentTabIndex + w.pages.length - 1) % w.pages.length);
            else if (k === Qt.Key_Down || plain && t === "j") w.move(1);
            else if (k === Qt.Key_Up || plain && t === "k") w.move(-1);
            else if (k === Qt.Key_Left || plain && t === "h") w.turn(-1);
            else if (k === Qt.Key_Right || plain && t === "l") w.turn(1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                const r = w.hits.find(r => r.id === w.at);
                if (r) w.act(r);
                else if (w.found.length) w.setTabIndex(w.pages.indexOf(w.found[0]));
            }
            else if (k === Qt.Key_Backspace) w.query = ctrl ? "" : w.query.slice(0, -1);
            else if (!ctrl && !(ev.modifiers & (Qt.AltModifier | Qt.MetaModifier)) && /^[^\x00-\x1f\x7f/]$/.test(t)) w.query += t;
            else ev.accepted = false;
        }

        Item { // pages
            id: side
            width: Math.round(208 * Tokens.k)
            height: parent.height
            MouseArea { anchors.fill: parent; onPressed: grip.tryStartMove(); onDoubleClicked: grip.tryToggleMaximize() }
            Column {
                anchors { fill: parent; margins: Tokens.rim }
                spacing: 2
                Rectangle {
                    width: parent.width
                    height: Tokens.row
                    radius: Tokens.inner
                    color: Ink.wash(w.query ? Tokens.press : Tokens.fill)
                    Icon { id: lens; name: "search"; x: Tokens.pad; size: Math.round(Tokens.icon * 0.85); color: Ink.soft; anchors.verticalCenter: parent.verticalCenter }
                    Label { id: typed; anchors { left: lens.right; leftMargin: Tokens.pad; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, parent.width - x - Tokens.pad); elide: Text.ElideLeft; text: w.query || "Search"; color: w.query ? Ink.fg : Ink.soft }
                    Rectangle { visible: w.query !== ""; anchors { left: typed.right; leftMargin: 1; verticalCenter: parent.verticalCenter } width: 1.5; height: Tokens.text; color: Ink.fg }
                }
                Item { width: 1; height: Tokens.pad }
                Repeater {
                    model: w.pages
                    ListRow {
                        required property var modelData
                        required property int index
                        readonly property bool on: !w.query && w.currentTabIndex === index
                        height: Math.round(Tokens.row * 1.1)
                        icon: modelData.icon
                        text: modelData.name
                        ink: on ? Ink.fg : Ink.soft
                        color: Ink.wash(on ? Tokens.fill : hovered ? Tokens.hover : 0)
                        onClicked: w.setTabIndex(index)
                    }
                }
            }
        }
        Rectangle { id: rule; x: side.width; width: 1; height: parent.height; color: Ink.wash(Tokens.fill) }

        Item {
            id: main
            anchors { left: rule.right; right: parent.right; top: parent.top; bottom: parent.bottom }
            Item {
                id: head
                width: parent.width
                height: Math.round(52 * Tokens.k)
                MouseArea { anchors.fill: parent; onPressed: grip.tryStartMove(); onDoubleClicked: grip.tryToggleMaximize() }
                Label { x: body.edge; anchors.verticalCenter: parent.verticalCenter; text: w.query ? "Found" : w.pages[w.currentTabIndex]?.name ?? ""; font.pixelSize: Tokens.title; font.weight: Font.Medium }
                Button { quiet: true; icon: "close"; anchors { right: parent.right; rightMargin: Tokens.rim; verticalCenter: parent.verticalCenter } onClicked: w.hide() }
            }
            Flickable {
                id: body
                readonly property real edge: Math.max(Tokens.rim * 2, (width - Math.round(600 * Tokens.k)) / 2)
                anchors { top: head.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                contentHeight: inside.implicitHeight + Tokens.rim * 2
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                function reach(it) {
                    const y = it.mapToItem(contentItem, 0, 0).y, air = Tokens.row;
                    contentY = Math.max(0, Math.min(Math.max(0, contentHeight - height), Math.max(Math.min(contentY, y - air), y + it.height + air - height)));
                }
                Loader {
                    id: inside
                    x: body.edge
                    width: body.width - 2 * body.edge
                    sourceComponent: w.query ? list : ({ displays: screens, network: net, bluetooth: blue, sound: sound })[w.page] ?? list
                    onSourceComponentChanged: body.contentY = 0
                }
                Connections { target: w; function onPageChanged() { body.contentY = 0; } }
            }
            Label { visible: w.query !== "" && !w.hits.length && !w.found.length; anchors.centerIn: parent; text: "Nothing by that name"; color: Ink.soft }
        }
        Component { id: list; RowsPage { win: w; reach: body.reach } }
        Component { id: screens; DisplaysPage { win: w } }
        Component { id: net; NetworkPage {} }
        Component { id: blue; Box { BluetoothList { width: parent.width; bare: true; codec: codecs } } }
        Component { id: sound; SoundPage {} }
        BluetoothCodecSelector { id: codecs; anchors.fill: parent; z: 50 }

        MouseArea { // what pop() opens
            id: over
            anchors.fill: parent
            visible: false
            z: 100
            onClicked: visible = false
            onWheel: {}
            Glass {
                id: choices
                property var model: []
                property int at: -1
                property var done: null
                readonly property real most: Math.min(over.height - 16, Math.round(320 * Tokens.k))
                function take(i) { over.visible = false; done?.(i); }
                tint: 0.97
                implicitHeight: lines.implicitHeight
                width: lines.implicitWidth
                height: Math.min(most, implicitHeight)
                border { width: 1; color: Ink.wash(Tokens.fill) }
                onAtChanged: lines.reach(rep.itemAt(at))
                MouseArea { anchors.fill: parent }
                MenuList {
                    id: lines
                    anchors.fill: parent
                    Repeater {
                        id: rep
                        model: choices.model
                        MenuRow {
                            required property var modelData
                            required property int index
                            text: modelData
                            lit: choices.at === index
                            onClicked: choices.take(index)
                        }
                    }
                }
            }
        }
    }
    FloatingWindowControls { id: grip; targetWindow: w }
}
