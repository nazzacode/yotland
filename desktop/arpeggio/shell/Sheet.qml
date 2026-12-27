// M-/ key sheet. First view = every key, basics first (SheetAll); Tab = the grammar (SheetOverview), then the keyboard (SheetBoard); typing = filter (SheetFind).
// Hold Shift / Ctrl → that role lights up. Keyboard is exclusive only while open.
// Close: Esc (clears a filter first) · M-/ · click outside · workspace switch · leader
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: w
    property bool open: false
    property string query: ""
    property int page: 0 // 0 every key · 1 the grammar · 2 keyboard
    readonly property bool board: page === 2
    property string held: ""  // layer under the held modifier
    property string hover: "" // layer under the mouse
    readonly property string role: held || hover
    signal dismiss()

    onOpenChanged: { query = ""; page = 0; held = ""; hover = ""; }

    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yotland:sheet"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // one unit for every size = the UI text size (bin/design), smaller only where the screen is
    readonly property real u: Math.min(Theme.size / 15, width / 1020, height / 640)

    MouseArea { anchors.fill: parent; onClicked: w.dismiss() }

    Item {
        anchors.fill: parent
        focus: w.open
        Keys.onPressed: ev => {
            const k = ev.key, ctrl = ev.modifiers & Qt.ControlModifier;
            ev.accepted = true;
            if (k === Qt.Key_Shift) w.held = "M-S";
            else if (k === Qt.Key_Control) w.held = "M-C";
            else if (k === Qt.Key_Escape) { if (w.query) w.query = ""; else w.dismiss(); }
            else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) { w.query = ""; w.page = (w.page + (k === Qt.Key_Tab ? 1 : 2)) % 3; }
            else if (w.page === 0 && !w.query && [Qt.Key_Down, Qt.Key_Up, Qt.Key_PageDown, Qt.Key_PageUp].includes(k)) all.step(k === Qt.Key_Down ? 1 : k === Qt.Key_Up ? -1 : k === Qt.Key_PageDown ? 4 : -4);
            else if (k === Qt.Key_Backspace) w.query = ctrl ? "" : w.query.slice(0, -1);
            else if (ctrl && k === Qt.Key_U) w.query = "";
            else if (!ctrl && !(ev.modifiers & Qt.MetaModifier) && /^[^\x00-\x1f\x7f]$/.test(ev.text) && (w.query || ev.text !== " ")) w.query += ev.text;
        }
        Keys.onReleased: ev => {
            if (ev.key === Qt.Key_Shift) w.held = ev.modifiers & Qt.ControlModifier ? "M-C" : "";
            else if (ev.key === Qt.Key_Control) w.held = ev.modifiers & Qt.ShiftModifier ? "M-S" : "";
        }
    }

    Glass {
        id: card
        tint: Math.max(0.88, Theme.tint)
        anchors.centerIn: parent
        width: 940 * w.u
        height: body.y + body.height + foot.height + 16 * w.u
        MouseArea { anchors.fill: parent } // eat clicks: only outside closes

        Item {
            id: body // every view shares the overview's box, so nothing jumps
            x: 22 * w.u; y: 18 * w.u
            width: card.width - 2 * x
            height: over.height
            SheetOverview {
                id: over
                width: parent.width
                visible: !w.query && w.page === 1
                u: w.u; role: w.role
                onHovered: l => w.hover = l
            }
            SheetBoard {
                width: parent.width
                anchors.verticalCenter: parent.verticalCenter
                visible: !w.query && w.board
                u: w.u; role: w.held; room: parent.height
            }
            SheetAll { id: all; anchors.fill: parent; visible: !w.query && w.page === 0; u: w.u }
            SheetFind { anchors.fill: parent; visible: !!w.query; u: w.u; query: w.query }
        }

        Item {
            id: foot
            x: body.x; width: body.width; height: 22 * w.u
            anchors { bottom: parent.bottom; bottomMargin: 8 * w.u }
            component Hint: Text {
                anchors.verticalCenter: parent.verticalCenter
                font { family: Theme.ui; pixelSize: Math.round(13 * w.u) }
                color: Theme.soft
            }
            Hint {
                visible: !w.query
                text: "type to search   ·   M Super   S Shift   C Control   A Alt"
            }
            Hint {
                visible: !w.query && !!KeyData.rescue
                anchors.horizontalCenter: parent.horizontalCenter
                text: KeyData.rescue ? KeyData.rescue.label + "   C-A-BKSP" : ""
            }
            Row {
                visible: !!w.query
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text { text: w.query; font { family: Theme.mono; pixelSize: Math.round(15 * w.u); weight: Font.Medium } color: Theme.fg }
                Rectangle { width: 2; height: 18 * w.u; anchors.verticalCenter: parent.verticalCenter; color: Theme.accent }
            }
            Hint {
                anchors.right: parent.right
                text: w.query ? "ESC clear" : ["↑ ↓ scroll   ·   TAB the system", "TAB keyboard   ·   hold Shift or Control", "TAB back   ·   hold Shift or Control"][w.page] + "   ·   ESC close"
            }
        }
    }
}
