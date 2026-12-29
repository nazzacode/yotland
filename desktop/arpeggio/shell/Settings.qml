// The settings: one list, search on top, a picture of what the chosen one does. Rows: settings.json; what they mean: settings.js.
// Nothing is kept here. A value is read from where it lives and changed with the command that has always changed it.
// ↑ ↓ or j k move · ← → or h l change · Enter = next choice, or do it · a word typed searches, / starts one too · Esc
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "settings.js" as S
import "ds" as Ds

PanelWindow {
    id: w
    property bool open: false
    property var extras: [] // the optional parts that are on: their rows show
    property var rows: []
    property string query: ""
    property bool typing: false // letters go into the search
    property string at: "mode"
    signal dismiss()
    signal bad(string name, string why)

    readonly property var hits: S.find(rows, query)
    readonly property var row: hits.find(r => r.id === at) ?? hits[0] ?? null

    // ---- values
    readonly property var live: ({ mode: Ds.Ink.live, glass: Theme.glass, size: Ds.Tokens.k, font: Ds.Tokens.font, corner: Ds.Tokens.radius, tab: Ds.Tokens.tab, bar: Ds.Tokens.bar,
        ws: Ds.Tokens.ws, back: Ds.Tokens.back })
    property var said: ({}) // by the commands
    property var wish: ({}) // chosen just now, on its way
    function value(r) { return !r ? undefined : wish[r.id] ?? (r.live ? live[r.live] : said[r.id]); }
    readonly property var all: rows.reduce((d, r) => (d[r.id] = S.plain(r, value(r)), d), {})
    readonly property string bin: Quickshell.shellDir + "/../../bin"
    function sh(cmd) { return ["sh", "-c", 'B=$1; S="${XDG_STATE_HOME:-$HOME/.local/state}/yotland"; PATH="$B:$PATH"; ' + cmd, "settings", bin]; }

    Instantiator {
        id: asks
        model: w.rows.filter(r => r.now)
        Process {
            required property var modelData
            command: w.sh(modelData.now)
            stdout: StdioCollector { onStreamFinished: w.said = Object.assign({}, w.said, { [modelData.id]: text.trim() }) }
        }
    }
    function ask(id) {
        for (let i = 0; i < asks.count; i++)
            if (!id || asks.objectAt(i).modelData.id === id) asks.objectAt(i).running = true;
    }

    // one command at a time, and of several quick changes only the last
    property var line: []
    function put(r, v) {
        if (v === null || v === undefined) return;
        wish = Object.assign({}, wish, { [r.id]: v });
        line = [...line.filter(x => x[0] !== r), [r, v]];
        go();
    }
    function go() {
        if (doer.running || !line.length) return;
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
            if (code) w.bad(row.name, words.text.trim().split("\n").pop() || "exit " + code);
            if (row.now) w.ask(row.id);
            settle.restart();
            Qt.callLater(w.go);
        }
    }
    Timer { id: settle; interval: 700; onTriggered: if (!doer.running && !w.line.length) w.wish = {} } // by now the real value is back

    function act(r) {
        if (S.kind(r) === "choice") return put(r, S.next(r, value(r)));
        if (!S.may(r, value(r))) return;
        dismiss(); // what opens needs the keys
        Quickshell.execDetached([bin + "/../arpeggio/bin/apgo-run", r.name, "B='" + bin + "'; PATH=\"$B:$PATH\"; " + r.run]);
    }
    function turn(by) { if (row) put(row, S.step(row, value(row), by)); }
    property string first: ""
    Timer { // h and l wait a moment: nothing may change under someone who types "light"
        id: word
        interval: 260
        function done() { stop(); if (w.first === "h" || w.first === "l") w.turn(w.first === "l" ? 1 : -1); w.first = ""; }
        onTriggered: done()
    }
    onAtChanged: if (word.running && (first === "h" || first === "l")) word.stop()
    function move(by) {
        const i = hits.indexOf(row);
        if (hits.length) at = hits[Math.max(0, Math.min(hits.length - 1, i + by))].id;
    }
    function visit(id) { query = ""; typing = false; if (rows.some(r => r.id === id)) at = id; ask(); }
    onOpenChanged: if (open) visit("")

    FileView {
        path: Qt.resolvedUrl("settings.json").toString().replace("file://", "")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { w.rows = JSON.parse(text()).filter(r => !r.part || w.extras.includes(r.part)); } catch (e) { console.warn("settings.json:", e); } }
    }

    // ---- window
    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yotland:settings"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    MouseArea { anchors.fill: parent; onClicked: w.dismiss() }

    Item {
        anchors.fill: parent
        focus: w.open
        Ear { id: ear }
        Keys.forwardTo: [ear]
        Keys.onPressed: ev => {
            const k = ev.key, t = ev.text, r = w.row, plain = !w.typing;
            const is = (key, letter) => k === key || plain && t === letter;
            ev.accepted = true;
            if (ev.modifiers & Qt.MetaModifier) return;
            const first = word.running ? w.first : ""; // h j k l just before this one: "lock", "keys" are words
            if (first && plain && /^[a-z]$/.test(t) && !/[hjkl]/.test(t)) { word.stop(); w.typing = true; w.query = first + t; return; }
            if (word.running && t !== "h" && t !== "l") word.done();
            if (k === Qt.Key_Escape) { if (w.query || w.typing) { w.query = ""; w.typing = false; } else w.dismiss(); }
            else if (is(Qt.Key_Down, "j") || k === Qt.Key_Tab) { w.move(1); if (t === "j") { w.first = t; word.restart(); } }
            else if (is(Qt.Key_Up, "k") || k === Qt.Key_Backtab) { w.move(-1); if (t === "k") { w.first = t; word.restart(); } }
            else if (k === Qt.Key_PageDown) w.move(8);
            else if (k === Qt.Key_PageUp) w.move(-8);
            else if (!r && !t) return;
            else if (k === Qt.Key_Left) w.turn(-1);
            else if (k === Qt.Key_Right) w.turn(1);
            else if (plain && (t === "h" || t === "l")) { if (word.running) word.done(); w.first = t; word.restart(); }
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || plain && t === " ") { if (r) w.act(r); }
            else if (plain && t === "/") w.typing = true;
            else if (k === Qt.Key_Backspace) { w.query = ev.modifiers & Qt.ControlModifier ? "" : w.query.slice(0, -1); w.typing = !!w.query; }
            else if (!(ev.modifiers & Qt.ControlModifier) && /^[^\x00-\x1f\x7f]$/.test(t)) { w.typing = true; w.query += t; }
        }
    }

    Glass {
        id: card
        readonly property real k: Math.min(Ds.Tokens.k, (w.width - 40) / 1216, (w.height - 80) / 704)
        readonly property int pad: Math.round(10 * k)
        tint: Math.max(0.88, Theme.tint)
        anchors.centerIn: parent
        width: Math.round(1216 * k); height: Math.round(704 * k)
        MouseArea { anchors.fill: parent }

        Item {
            id: head
            width: parent.width; height: Math.round(41 * card.k)
            Ds.Button { quiet: true; icon: "close"; x: card.pad / 2; anchors.verticalCenter: parent.verticalCenter; onClicked: w.dismiss() }
            Ds.Label { anchors.centerIn: parent; text: "Settings"; font.weight: Font.Medium }
            Ds.Label { soft: true; anchors { right: parent.right; rightMargin: 2 * card.pad; verticalCenter: parent.verticalCenter } text: w.typing ? "Esc clears" : "↑ ↓ move   ← → change   Esc" }
            Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Ds.Ink.wash(Ds.Tokens.fill) }
        }

        Item {
            id: left
            anchors { left: parent.left; top: head.bottom; bottom: parent.bottom; margins: card.pad }
            width: Math.round(391 * card.k)
            Rectangle {
                id: field
                width: parent.width; height: Ds.Tokens.control
                radius: Ds.Tokens.inner
                color: Ds.Ink.wash(w.typing ? Ds.Tokens.press : Ds.Tokens.fill)
                Ds.Icon { id: lens; name: "search"; x: card.pad; size: Math.round(Ds.Tokens.icon * .85); color: Ds.Ink.soft; anchors.verticalCenter: parent.verticalCenter }
                Ds.Label { id: typed; x: lens.x + lens.width + card.pad; anchors.verticalCenter: parent.verticalCenter; text: w.query || (w.typing ? "" : "Type to find"); color: w.query ? Ds.Ink.fg : Ds.Ink.soft }
                Rectangle { visible: w.typing; x: typed.x + (w.query ? typed.width + 1 : 0); width: 1.5; height: Math.round(Ds.Tokens.text * 1.2); anchors.verticalCenter: parent.verticalCenter; color: Ds.Ink.fg }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: w.typing = true }
            }
            Flickable {
                id: view
                anchors { left: parent.left; right: parent.right; top: field.bottom; topMargin: card.pad; bottom: parent.bottom }
                clip: true
                contentHeight: list.height
                layer.enabled: contentHeight > height // more below, more above: it fades there
                layer.effect: MultiEffect { maskEnabled: true; maskThresholdMin: 0.5; maskSpreadAtMin: 1; maskSource: fade }
                boundsBehavior: Flickable.StopAtBounds
                property Item now: null // the chosen row; opened at a row far down, the list has its height only after
                function keep() { follow(now); }
                onHeightChanged: Qt.callLater(keep)
                onContentHeightChanged: Qt.callLater(keep)
                function follow(it) { // the chosen row, and its group's name with it, stay in view
                    if (!it) return;
                    const air = fade.d * height, top = Math.max(0, it.y - air), end = Math.min(contentHeight, it.y + it.height + air); // clear of the fade
                    if (top < contentY) contentY = top;
                    else if (end > contentY + height) contentY = end - height;
                }
                Column {
                    id: list
                    width: view.width
                    Repeater {
                        model: w.hits
                        Column {
                            id: one
                            required property var modelData
                            required property int index
                            readonly property bool chosen: w.row?.id === modelData.id
                            width: list.width
                            onChosenChanged: if (chosen) { view.now = one; Qt.callLater(view.keep); }
                            Component.onCompleted: if (chosen) view.now = one
                            onYChanged: if (chosen) view.follow(one)
                            Ds.Label {
                                visible: !w.query && w.hits[one.index - 1]?.group !== one.modelData.group
                                x: card.pad; topPadding: one.index ? Math.round(7 * card.k) : 0
                                height: line.height + topPadding
                                text: one.modelData.group
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                id: line
                                width: parent.width; height: Math.round(26.3 * card.k)
                                radius: Ds.Tokens.inner
                                color: Ds.Ink.wash(one.chosen ? Ds.Tokens.fill : ma.containsMouse ? Ds.Tokens.hover : 0)
                                Ds.Label { x: card.pad; width: parent.width - what.width - 3 * card.pad; anchors.verticalCenter: parent.verticalCenter; text: one.modelData.name }
                                Ds.Label {
                                    id: what
                                    anchors { right: parent.right; rightMargin: card.pad; verticalCenter: parent.verticalCenter }
                                    width: Math.min(implicitWidth, parent.width * .5)
                                    text: S.text(one.modelData, w.value(one.modelData))
                                    color: one.chosen ? Ds.Ink.fg : Ds.Ink.soft
                                }
                                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.at = one.modelData.id; onDoubleClicked: w.act(one.modelData) }
                            }
                        }
                    }
                    Ds.Label { visible: !w.hits.length; x: card.pad; text: "Nothing by that name"; color: Ds.Ink.soft }
                }
            }
        }
        Rectangle {
            id: fade
            width: view.width; height: view.height
            visible: false
            layer.enabled: true
            readonly property real d: Math.round(30 * card.k) / Math.max(1, height)
            gradient: Gradient {
                GradientStop { position: 0; color: view.atYBeginning ? "white" : "transparent" }
                GradientStop { position: fade.d; color: "white" }
                GradientStop { position: 1 - fade.d; color: "white" }
                GradientStop { position: 1; color: view.atYEnd ? "white" : "transparent" }
            }
        }
        Rectangle { id: rule; x: left.x + left.width + card.pad; y: head.height; width: 1; height: parent.height - y; color: Ds.Ink.wash(Ds.Tokens.fill) }

        Item {
            id: pane
            visible: !!w.row
            anchors { left: rule.right; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: Math.round(25 * card.k); topMargin: Math.round(22 * card.k) }
            readonly property var v: w.value(w.row)
            Row {
                id: name
                height: Math.round(38 * card.k)
                Ds.Label { text: (w.row?.group ?? "") + ", "; color: Ds.Ink.soft }
                Ds.Label { text: w.row?.name ?? "" }
            }
            Ds.Label { anchors.right: parent.right; text: w.row ? S.text(w.row, pane.v) : ""; color: Ds.Ink.soft }
            SettingsPicture {
                id: big
                anchors { top: name.bottom; left: parent.left; right: parent.right }
                height: Math.round(width * 9 / 16)
                view: w.row?.view ?? "all"
                values: w.all
            }
            Item {
                id: under
                anchors { top: big.bottom; topMargin: Math.round(16 * card.k); left: parent.left; right: parent.right; bottom: parent.bottom }
                readonly property string kind: w.row ? S.kind(w.row) : ""
                readonly property var options: w.row?.options ?? []
                readonly property bool drawn: options.length <= 5 && !["lock", "note"].includes(w.row?.view) // where a small picture tells them apart; else words
                Row { // the choices as pictures
                    visible: under.kind === "choice" && under.drawn
                    spacing: Math.round(14 * card.k)
                    Repeater {
                        model: under.drawn ? under.options : []
                        Column {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property bool on: S.at(w.row, pane.v) === index
                            spacing: Math.round(8 * card.k)
                            SettingsPicture {
                                width: Math.round(139 * card.k); height: Math.round(width * 9 / 16)
                                view: w.row?.view ?? "all"
                                values: Object.assign({}, w.all, { [w.row?.id]: tile.modelData[0] })
                                Rectangle { anchors { fill: parent; margins: -4 } color: "transparent"; radius: big.radius + 4; border { width: 2; color: Ds.Ink.wash(tile.on ? Ds.Tokens.ink : 0) } }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.put(w.row, tile.modelData[0]) }
                            }
                            Ds.Label { anchors.horizontalCenter: parent.horizontalCenter; text: S.word(tile.modelData); color: tile.on ? Ds.Ink.fg : Ds.Ink.soft }
                        }
                    }
                }
                Flow { // … as words, a font in its own letters
                    visible: under.kind === "choice" && !under.drawn
                    width: parent.width
                    spacing: Ds.Tokens.gap
                    Repeater {
                        model: under.drawn ? [] : under.options
                        Rectangle {
                            id: chip
                            required property var modelData
                            required property int index
                            readonly property bool on: S.at(w.row, pane.v) === index
                            width: said.implicitWidth + 3 * Ds.Tokens.pad; height: Ds.Tokens.control
                            radius: Ds.Tokens.inner
                            color: Ds.Ink.wash(on ? Ds.Tokens.press : cm.containsMouse ? Ds.Tokens.fill : Ds.Tokens.hover)
                            Ds.Label { id: said; anchors.centerIn: parent; text: S.word(chip.modelData); color: chip.on ? Ds.Ink.fg : Ds.Ink.soft; font.family: w.row?.id === "font" ? chip.modelData[0] : Ds.Tokens.font }
                            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.put(w.row, chip.modelData[0]) }
                        }
                    }
                }
                Ds.Slider {
                    visible: under.kind === "slider"
                    width: parent.width
                    y: Math.round(10 * card.k)
                    value: visible && pane.v !== undefined ? S.share(w.row, pane.v) : 0
                    notches: visible ? Math.round((w.row.to - w.row.from) / w.row.step) + 1 : 0
                    onMoved: v => { const to = S.place(w.row, v); if (to !== Number(pane.v)) w.put(w.row, to); }
                }
                Ds.Button { visible: !!w.row && S.may(w.row, pane.v); text: w.row?.does ?? ""; onClicked: w.act(w.row) }
            }
        }
    }
}
