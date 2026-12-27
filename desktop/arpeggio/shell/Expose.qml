// Exposé (Super twice): the windows of this workspace side by side, every tab one of its own; the workspaces in a strip above.
// They fly from where they stand to their place and back (o.p). Everything else is Overview's: search, pictures, drag, sending, the strip's cells.
// Letters find (Enter goes) · arrows / hjkl move · 0–9 workspace · esc back. h j k l also start a word: "li" within a moment is a search.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import "expose.js" as Lay

Item {
    id: e
    required property var o // Overview
    // what OverviewWin asks of its cell
    readonly property int wsId: o.current()
    readonly property bool here: true
    readonly property real k: 1
    readonly property var ws: Hyprland.workspaces.values.find(x => x.id === wsId) ?? null
    readonly property var mon: ws?.monitor ?? Hyprland.focusedMonitor
    readonly property real fly: o.away ? 1 : o.p

    property var gone: ({}) // sent away, Hyprland has not said so yet
    readonly property var wins: {
        const ts = (ws?.toplevels?.values ?? []).filter(t => t.lastIpcObject?.size && t.lastIpcObject.workspace?.id === wsId && !gone[t.lastIpcObject.address]);
        return Lay.order(ts.map(t => t.lastIpcObject)).map(i => ts.find(t => t.lastIpcObject.address === i.address));
    }
    readonly property int line: Theme.size + 22 // icon and title under a picture
    readonly property real foot: o.cellY(wsId) + o.ch + o.cap
    readonly property var slots: Lay.rows(wins.map(t => ({ w: t.lastIpcObject.size[0], h: t.lastIpcObject.size[1] })),
        { x: width * 0.05, y: foot + height * 0.045, w: width * 0.9, h: height * 0.965 - foot - height * 0.045 }, Math.round(width * 0.022), line)

    // keys -------------------------------------------------------------------
    property string run: ""   // h j k l just typed: moves, unless a word follows
    property string before: "" // the window chosen before them
    Timer { id: pause; interval: 700; onTriggered: e.run = "" }
    function move(dir) {
        const at = Lay.step(slots, wins.findIndex(t => t.lastIpcObject.address === o.win), dir);
        if (at >= 0) o.win = wins[at].lastIpcObject.address;
    }
    function pressed(ev) {
        if (ev.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier)) return;
        ev.accepted = true;
        const k = ev.key, arrow = { [Qt.Key_Left]: "left", [Qt.Key_Right]: "right", [Qt.Key_Up]: "up", [Qt.Key_Down]: "down", [Qt.Key_Tab]: "right", [Qt.Key_Backtab]: "left" }[k];
        const vim = { h: "left", j: "down", k: "up", l: "right" }[ev.text];
        if (arrow) { run = ""; move(arrow); }
        else if (vim) {
            if (!run) before = o.win;
            run += ev.text; pause.restart(); move(vim);
        }
        else if (k === Qt.Key_Escape) o.hide();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (wins.some(t => t.lastIpcObject.address === o.win)) o.goWindow(o.win, wsId); else o.hide();
        }
        else if (k === Qt.Key_Slash) o.findWith("");
        else if (/^[0-9]$/.test(ev.text)) o.go(parseInt(ev.text) + 1);
        else if (/^[^\s\x00-\x1f\x7f]$/.test(ev.text)) {
            const word = run + ev.text;
            if (run) o.win = before;
            run = "";
            o.findWith(word);
        }
    }

    // behind -----------------------------------------------------------------
    // the wallpaper out of focus: blurred once on a small copy and stretched, so it costs nothing per frame
    Item {
        anchors.fill: parent
        opacity: Math.min(1, e.o.p * 1.5)
        scale: 1.08 // the blur darkens its own edge: outside the screen
        Item {
            width: 384; height: Math.max(1, Math.round(384 * e.height / Math.max(1, e.width)))
            transform: Scale { xScale: e.width / 384; yScale: e.height / Math.max(1, Math.round(384 * e.height / Math.max(1, e.width))) }
            Image { id: small; anchors.fill: parent; visible: false; source: e.o.wall; sourceSize.width: 384; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            MultiEffect { anchors.fill: parent; source: small; blurEnabled: true; blur: 1; blurMax: 24; autoPaddingEnabled: false; layer.enabled: true; layer.smooth: true }
        }
        Rectangle { anchors.fill: parent; color: Theme.base; opacity: Theme.mode === "light" ? 0.78 : 0.58 }
    }
    MouseArea { anchors.fill: parent; onClicked: e.o.naming ? e.o.naming = 0 : e.o.hide() }

    // windows ----------------------------------------------------------------
    Item {
        anchors.fill: parent
        opacity: e.o.away ? e.o.p : e.o.solid
        Repeater {
            model: ScriptModel { values: e.wins }
            Item {
                id: d
                required property var modelData
                required property int index
                readonly property var i: modelData.lastIpcObject
                readonly property var s: e.slots[index] ?? { x: 0, y: 0, w: 1, h: 1, k: 1 }
                property real sx: s.x
                property real sy: s.y
                property real sk: s.k
                readonly property bool still: e.o.p === 1
                Behavior on sx { enabled: d.still; NumberAnimation { duration: 160; easing.type: Easing.OutQuart } }
                Behavior on sy { enabled: d.still; NumberAnimation { duration: 160; easing.type: Easing.OutQuart } }
                Behavior on sk { enabled: d.still; NumberAnimation { duration: 160; easing.type: Easing.OutQuart } }
                readonly property real hx: i.at[0] - (e.mon?.x ?? 0)
                readonly property real hy: i.at[1] - (e.mon?.y ?? 0)
                // the one in the hand, then the one chosen (it is where we land), then as they lie on the desktop
                z: pic.dragged ? 9999 : pic.chosen ? 999 : (pic.behind ? 0 : i.floating ? 400 : 200) + (e.o.p === 1 ? 0 : 100 - Math.min(99, i.focusHistoryID ?? 99))
                OverviewWin {
                    id: pic
                    cell: e
                    tile: ({ front: { t: d.modelData, i: d.i }, tabs: [{ t: d.modelData, i: d.i }] })
                    k: 1 + (d.sk - 1) * e.fly
                    homeX: d.hx + (d.sx - d.hx) * e.fly
                    homeY: d.hy + (d.sy - d.hy) * e.fly
                    onSent: {
                        const next = e.wins[d.index + 1] ?? e.wins[d.index - 1];
                        if (pic.chosen) e.o.win = next?.lastIpcObject.address ?? "";
                        e.gone = Object.assign({}, e.gone, { [d.i.address]: true });
                    }
                }
                Row { // icon and title
                    readonly property real room: Math.max(150, d.s.w) - 12
                    x: d.sx + d.s.w / 2 - width / 2; y: d.sy + d.s.h + 9
                    spacing: 8
                    opacity: pic.dragged ? 0 : e.o.p * e.o.p * (pic.hit ? (pic.chosen ? 1 : 0.8) : 0.25)
                    IconImage { implicitSize: Theme.size + 4; anchors.verticalCenter: parent.verticalCenter; source: e.o.icon(d.i.class); mipmap: true }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: e.title(d.modelData.title || d.i.title, d.i.class)
                        width: Math.min(implicitWidth, parent.room - Theme.size - 12); elide: Text.ElideRight
                        font { family: Theme.ui; pixelSize: Theme.size }
                        color: Theme.fg
                    }
                }
            }
        }
    }
    // "The Cuillin — Zen Browser" → "The Cuillin": the icon says the rest. App name = one whose first or last word is in the class
    function title(t, cls) {
        const m = t.match(/^(.*\S)\s+[—–|-]\s+([^—–|]+)$/), words = m?.[2].toLowerCase().split(/\s+/) ?? [];
        return [words[0], words[words.length - 1]].some(x => x?.length > 2 && cls.toLowerCase().includes(x)) ? m[1] : t || cls;
    }
    Text {
        visible: !e.wins.length
        anchors.centerIn: parent
        opacity: e.o.p * e.o.p
        text: "No windows here"
        font { family: Theme.ui; pixelSize: Theme.size }
        color: Theme.soft
    }

    // strip ------------------------------------------------------------------
    Item {
        y: -(1 - e.fly) * e.width * 0.02
        width: parent.width; height: e.foot
        opacity: e.o.p
        Repeater {
            model: ScriptModel { values: e.o.strip.ids }
            OverviewCell { required property var modelData; o: e.o; wsId: modelData }
        }
    }

    // a sent window that has really gone may come back later
    onWsIdChanged: gone = ({})
}
