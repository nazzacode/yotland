// one window (or tab group) in the overview: a picture of it, its tabs as icons when there are several
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "ds" as Ds

Item {
    id: t
    required property var cell
    required property var tile // { front: { t, i }, tabs: [{ t, i }] }
    readonly property var o: cell.o
    readonly property var i: tile.front.i
    readonly property bool dragged: area.drag.active
    property real k: cell.k
    property real homeX: (i.at[0] - (cell.mon?.x ?? 0)) * cell.k
    property real homeY: (i.at[1] - (cell.mon?.y ?? 0)) * cell.k
    readonly property bool behind: o.spread && i.visible === false // a tab under another: Hyprland gives its last picture and lets it draw no new one
    x: homeX; y: homeY
    width: i.size[0] * k; height: i.size[1] * k
    readonly property bool hit: tile.tabs.some(y => o.matches(y.i.address))
    readonly property bool chosen: o.spread ? i.address === o.win : tile.tabs.some(y => y.i.address === o.found?.address)
    opacity: dragged ? 0.85 : hit ? 1 : 1 - 0.85 * o.p
    signal sent()
    function icon(cls) { return o.icon(cls); }

    // carried to the strip, or over a small one: small, held where it was taken
    readonly property var over: o.spot(o.dropId)
    property real carried: !dragged ? 1 : o.spread ? Math.min(1, 0.7 * o.cw / Math.max(1, width)) : o.dropId && over.small ? Math.min(1, 0.9 * over.w / Math.max(1, width)) : 1
    Behavior on carried { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
    readonly property Scale held: Scale { xScale: t.carried; yScale: t.carried; origin.x: area.px; origin.y: area.py }

    ClippingRectangle {
        anchors.fill: parent
        transform: t.held
        radius: 6
        color: t.o.spread ? Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.6) : view.hasContent ? "transparent" : Theme.wash(0.12) // no picture yet: a plain tile
        ShaderEffectSource { // what the compositor blurs under the window
            readonly property var f: t.o.frost
            readonly property real mw: t.cell.mon?.width / (t.cell.mon?.scale || 1) || 1920
            readonly property real mh: t.cell.mon?.height / (t.cell.mon?.scale || 1) || 1080
            anchors.fill: parent
            visible: view.hasContent
            sourceItem: f.sheet; smooth: true
            sourceRect: Qt.rect((t.i.at[0] - (t.cell.mon?.x ?? 0)) / mw * f.w, (t.i.at[1] - (t.cell.mon?.y ?? 0)) / mh * f.h, t.i.size[0] / mw * f.w, t.i.size[1] / mh * f.h)
        }
        ScreencopyView {
            id: view
            // drawn at the window's own size and shrunk with mipmaps: scaling the picture straight to a quarter leaves text jagged
            width: t.i.size[0]; height: t.i.size[1]
            scale: t.k; transformOrigin: Item.TopLeft
            layer.enabled: true
            layer.mipmap: true
            layer.textureSize: t.o.spread ? Qt.size(width * 0.75, height * 0.75) : t.cell.wsId === t.o.anchorId || (t.o.moving ?? false) ? Qt.size(0, 0) : Qt.size(width / 2, height / 2) // only the one we zoom through needs every pixel
            captureSource: t.tile.front.t.wayland
            live: t.cell.here && t.o.p === 1 && !t.behind // the others stand still, and all of them while it zooms: one frame each
        }
        IconImage { // never drawn yet (a tab opened behind another)
            visible: t.o.spread && t.o.p === 1 && !view.hasContent
            anchors.centerIn: parent; implicitSize: Math.min(64, parent.height / 2)
            source: visible ? t.icon(t.i.class) : ""
        }
    }
    Rectangle { anchors.fill: parent; transform: t.held; radius: 6; color: "transparent"; border.width: t.chosen ? 3 : 1; border.color: t.chosen ? Theme.fg : Theme.wash(area.containsMouse ? 0.6 : 0.18); opacity: t.o.p }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        drag.target: t
        drag.threshold: 8
        property real px: 0 // where it was taken
        property real py: 0
        onPressed: m => { px = m.x; py = m.y; }
        function under(m) { const q = area.mapToItem(t.cell.parent, m.x, m.y); return t.o.wsAt(q.x, q.y); }
        onPositionChanged: m => {
            if (t.dragged) { t.o.drag = { address: t.i.address, from: t.cell.wsId }; t.o.dropId = under(m); }
            else t.o.point(t.cell.wsId, area.mapToItem(t.cell.parent, m.x, m.y), t.i.address);
        }
        onReleased: m => {
            if (!t.o.drag) return;
            const id = under(m);
            t.o.drag = null; t.o.dropId = 0;
            if (id && id !== t.cell.wsId) { t.o.send(t.i.address, id); t.sent(); }
            t.x = Qt.binding(() => t.homeX); t.y = Qt.binding(() => t.homeY);
        }
        onClicked: m => {
            if (m.button === Qt.MiddleButton) t.o.hypr("hl.dsp.window.close({ window = 'address:" + t.i.address + "' })");
            else t.o.goWindow(t.i.address, t.cell.wsId);
        }
    }

    Rectangle { // the stack's tab bar: the compositor draws it, so it is not in the window's picture
        readonly property real bar: (Ds.Tokens.tab + 2 * Ds.Tokens.edge) * t.k
        visible: t.tile.tabs.length > 1 && !t.o.spread && !t.dragged
        y: -bar; z: -1; width: parent.width; height: bar + 12 * t.k
        topLeftRadius: 8 * t.k; topRightRadius: 8 * t.k
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.45)
    }
    Row { // tabs: front one bright; click = go to that tab
        visible: t.tile.tabs.length > 1 && !(t.o.moving ?? false)
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
        opacity: t.o.p
        spacing: 4
        Repeater {
            model: t.tile.tabs
            Rectangle {
                id: tab
                required property var modelData
                readonly property bool front: t.o.found && t.chosen ? modelData.i.address === t.o.found.address : modelData.i.address === t.i.address
                width: 28; height: 28; radius: 7
                color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, front || pick.containsMouse ? 0.92 : 0.6)
                IconImage { anchors.centerIn: parent; implicitSize: 20; source: t.icon(tab.modelData.i.class); opacity: tab.front || pick.containsMouse ? 1 : 0.7 }
                MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; onClicked: t.o.goWindow(tab.modelData.i.address, t.cell.wsId) }
            }
        }
    }
}
