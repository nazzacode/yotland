// Super+/ : opens with the basics, for somebody on the first day. Tab = every shortcut on one card, nothing to scroll. Typing looks through all of them:
// what does not match steps back.
// Hold Shift / Ctrl / Alt → only the keys that need it. Close: Esc (clears what was typed first) · Super+/ · click outside · workspace switch · leader
import QtQuick
import Quickshell
import Quickshell.Wayland
import "ds" as Ds
import "sheet.js" as Js

PanelWindow {
    id: w
    property bool open: false
    property bool all: false // Tab
    readonly property string look: all || query ? "columns" : "basics" // table and keyboard: drawn, not chosen
    property string query: ""
    property string held: "" // Shift | Ctrl | Alt
    property var hits: query ? KeyData.entries.filter(e => Js.hit(e, query)) : []
    function lit(e) { return query ? hits.some(h => h.n === e.n) : !held || (e.sup && e.mod === held); } // by number: a Repeater hands out copies
    signal dismiss()

    onOpenChanged: { query = ""; held = ""; all = false; }

    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yotland:sheet"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; onClicked: w.dismiss() }

    Item {
        anchors.fill: parent
        focus: w.open
        Ear { id: ear }
        readonly property var mods: ({ [Qt.Key_Shift]: "Shift", [Qt.Key_Control]: "Ctrl", [Qt.Key_Alt]: "Alt" })
        Keys.forwardTo: [ear]
        Keys.onPressed: ev => {
            const k = ev.key, ctrl = ev.modifiers & Qt.ControlModifier;
            ev.accepted = true;
            if (mods[k]) w.held = mods[k];
            else if (k === Qt.Key_Tab) w.all = !w.all;
            else if (k === Qt.Key_Escape) { if (w.query) w.query = ""; else w.dismiss(); }
            else if (k === Qt.Key_Backspace) w.query = ctrl ? "" : w.query.slice(0, -1);
            else if (ctrl && k === Qt.Key_U) w.query = "";
            else if (!ctrl && !(ev.modifiers & Qt.MetaModifier) && /^[^\x00-\x1f\x7f]$/.test(ev.text) && (w.query || ev.text !== " ")) w.query += ev.text;
        }
        Keys.onReleased: ev => { if (mods[ev.key] === w.held) w.held = ""; }
    }

    Ds.Glass {
        id: card
        readonly property int rim: Theme.size + 4
        tint: Theme.card
        anchors.centerIn: parent
        width: body.width + 2 * rim
        height: body.height + 2 * rim - 4
        scale: Math.min(1, (w.width - 24) / width, (w.height - 24) / height) // a small screen or a very large text: smaller, never cut
        MouseArea { anchors.fill: parent } // only outside closes

        Column {
            id: body
            x: card.rim; y: card.rim - 2
            spacing: Theme.size

            Item { // what is typed stands where the first words stood
                width: view.width; height: Fit.line * 1.4
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.size * 0.45
                    SheetText { anchors.verticalCenter: parent.verticalCenter; text: w.query || "Hold"; font.weight: Font.Medium }
                    Rectangle { visible: !!w.query; width: 2; height: Theme.size * 1.1; anchors.verticalCenter: parent.verticalCenter; color: Theme.ink }
                    SheetCap { visible: !w.query; anchors.verticalCenter: parent.verticalCenter; text: "Super" }
                    SheetText { anchors.verticalCenter: parent.verticalCenter; visible: !w.query; text: "and press"; font.weight: Font.Medium }
                    SheetText { anchors.verticalCenter: parent.verticalCenter; visible: w.look === "basics"; leftPadding: Theme.size * 0.5; text: "Super is the key with the Windows sign"; color: Theme.quiet }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: Theme.size * 1.4
                    SheetText {
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property var menu: w.query && !w.hits.length ? Tree.find(w.query).filter(n => !n.kids && !n.chord).slice(0, 2) : [] // not a shortcut: maybe in the menu
                        color: Theme.quiet
                        text: !w.query ? "type to find" : w.hits.length ? "" : menu.length ? "in the menu:  " + menu.map(n => ["Space", ...n.p.split("/")].join(" ") + "  " + n.d).join("   ") : "nothing"
                    }
                    Row {
                        visible: !w.query
                        spacing: Theme.size * 0.45
                        SheetCap { anchors.verticalCenter: parent.verticalCenter; text: "Tab" }
                        SheetText { anchors.verticalCenter: parent.verticalCenter; text: w.all ? "the basics" : "all shortcuts"; TapHandler { onTapped: w.all = !w.all } HoverHandler { cursorShape: Qt.PointingHandCursor } }
                    }
                }
            }
            Loader {
                id: view
                sourceComponent: ({ basics: basics, columns: columns, table: table, keyboard: keyboard })[w.look]
            }
        }
    }
    Component { id: basics; SheetBasics { held: w.held } }
    Component { id: columns; SheetColumns { lit: w.lit; room: w.width - 2 * card.rim - 48; tall: w.height - 2 * card.rim - 48 - 2 * Fit.line } }
    Component { id: table; SheetTable { lit: w.lit } }
    Component { id: keyboard; SheetBoard { lit: w.lit; held: w.held; hits: w.hits; room: w.width - 2 * card.rim - 48; onHold: m => w.held = w.held === m ? "" : m } }
}
