// one workspace in the overview: wallpaper, its windows where they are, key + name below
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import "ds" as Ds

Item {
    id: c
    required property var o // Overview
    required property int wsId
    readonly property var ws: Hyprland.workspaces.values.find(x => x.id === wsId) ?? null
    readonly property bool here: Hyprland.focusedWorkspace?.id === wsId
    readonly property bool hot: o.sel === wsId
    readonly property string key: o.key(wsId)
    readonly property string name: { const n = ws?.name ?? key; return n === key ? "" : n.startsWith(key + " ") ? n.slice(key.length + 1) : n; }
    // this workspace's own screen, in its logical pixels → scale into the cell
    readonly property var mon: ws?.monitor ?? Hyprland.focusedMonitor
    readonly property real monW: (mon?.width ?? 1920) / (mon?.scale || 1)
    readonly property real monH: (mon?.height ?? 1080) / (mon?.scale || 1)
    readonly property real k: Math.min(width / monW, box.height / monH)
    readonly property bool naming: o.naming === wsId
    readonly property bool fresh: o.spread && o.strip.fresh === wsId // Exposé's strip: the empty one to open
    scale: o.spread && o.dropId === wsId ? 1.08 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

    // a tab group is one tile: its front tab is drawn, the others are listed on it
    readonly property var tiles: {
        const wins = (ws?.toplevels?.values ?? []).map(t => ({ t, i: t.lastIpcObject })).filter(x => x.i?.size);
        const seen = {}, out = [];
        const last = xs => xs.reduce((a, b) => (b.i.focusHistoryID ?? 99) < (a.i.focusHistoryID ?? 99) ? b : a);
        for (const x of wins) {
            if (seen[x.i.address]) continue;
            const g = x.i.grouped ?? [], tabs = g.length > 1 ? g.map(a => wins.find(y => y.i.address === a)).filter(Boolean) : [x];
            tabs.forEach(y => seen[y.i.address] = true);
            const shown = tabs.filter(y => y.i.visible !== false && !y.i.hidden);
            out.push({ front: last(shown.length ? shown : tabs), tabs });
        }
        // draw order: tiled, floating, fullscreen; the last used on top
        const z = x => (x.front.i.fullscreen ? 2 : x.front.i.floating ? 1 : 0) * 100 - (x.front.i.focusHistoryID ?? 99);
        return out.sort((a, b) => z(a) - z(b));
    }

    x: o.cellX(wsId); y: o.cellY(wsId)
    width: o.cw; height: o.ch + o.cap
    z: o.drag?.from === wsId ? 3 : o.anchorId === wsId ? 2 : 1 // the one we land in covers its neighbours

    ClippingRectangle {
        id: box
        width: parent.width; height: c.o.ch
        radius: 10 * Math.min(1, c.o.p * 2)
        color: Theme.wash(0.07 * c.o.p)
        Image {
            anchors.fill: parent
            visible: !c.fresh
            source: c.o.wall
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: c.tiles.length || c.here || c.o.anchorId === c.wsId ? 1 : 1 - 0.45 * c.o.p
        }
    }
    Rectangle {
        anchors.fill: box
        anchors.margins: -3
        radius: 13
        color: c.o.dropId === c.wsId ? Theme.wash(0.14) : "transparent"
        border.width: c.hot || c.o.dropId === c.wsId ? 3 : 0
        border.color: c.o.spread ? Theme.fg : Theme.accent
        opacity: c.o.p
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: m => c.o.point(c.wsId, mapToItem(c.parent, m.x, m.y))
        onClicked: c.o.naming ? c.o.naming = 0 : c.o.go(c.wsId)
    }

    Repeater {
        model: ScriptModel { values: c.o.spread ? [] : c.tiles; objectProp: "front" }
        OverviewWin { required property var modelData; cell: c; tile: modelData }
    }
    Repeater { // in the strip: too small for a picture to say anything, so a pane and its icon. Costs no capture
        model: ScriptModel { values: c.o.spread ? c.tiles : []; objectProp: "front" }
        Rectangle {
            required property var modelData
            readonly property var i: modelData.front.i
            readonly property real k: c.k * 0.92 // drawn in a little, so the wallpaper frames them
            x: c.width * 0.04 + (i.at[0] - (c.mon?.x ?? 0)) * k + 1; y: box.height * 0.04 + (i.at[1] - (c.mon?.y ?? 0)) * k + 1
            width: i.size[0] * k - 2; height: i.size[1] * k - 2
            radius: 4
            color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.88)
            IconImage { anchors.centerIn: parent; implicitSize: Math.min(c.width * 0.15, parent.width * 0.7, parent.height * 0.7); source: c.o.icon(parent.i.class); mipmap: true }
        }
    }
    Ds.Icon { visible: c.fresh; name: "add"; color: Theme.fg; opacity: 0.8; size: Math.round(c.width * 0.18); anchors.centerIn: box }

    Row { // key · name, or the name being typed
        anchors { horizontalCenter: box.horizontalCenter; top: box.bottom; topMargin: 7 }
        spacing: 8
        opacity: Math.max(0, c.o.p * 2 - 1)
        Text {
            text: c.fresh ? "New" : c.key
            font { family: Theme.ui; pixelSize: Theme.size; weight: c.o.spread ? Font.Normal : Font.DemiBold }
            color: c.here && !c.o.spread ? Theme.accent : Theme.fg
        }
        Text {
            visible: !c.naming && !!c.name
            text: c.name
            width: Math.min(implicitWidth, c.width - 40); elide: Text.ElideRight
            font { family: Theme.ui; pixelSize: Theme.size }
            color: Theme.fg
            MouseArea { anchors.fill: parent; onDoubleClicked: c.o.naming = c.wsId }
        }
        TextInput {
            id: input
            visible: c.naming
            width: Math.max(60, contentWidth + 4)
            font { family: Theme.ui; pixelSize: Theme.size }
            color: Theme.fg
            selectionColor: Theme.wash(0.25); selectedTextColor: Theme.fg
            maximumLength: 40
            onVisibleChanged: if (visible) { text = c.name; selectAll(); forceActiveFocus(); }
            Keys.onEscapePressed: c.o.naming = 0
            onAccepted: c.o.rename(c.wsId, text.trim())
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.bottom } height: 2; color: Theme.accent }
        }
    }
}
