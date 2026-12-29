// "Switching workspaces: step back" (bin/yot-switch step): the screen steps back a little, moves over to the next one and comes close again.
// Hyprland can slide or fade a workspace, not shrink it, so the overview's pictures do it: they cover the desktop, Hyprland switches underneath,
// they go. hypr/hyprland.lua says "ov step <from> <to>" and switches by itself if nobody here did. The bar stays where it is.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: w
    required property var o // Overview: names, icons, the wallpaper's path
    property int fromId: 0
    property int toId: 0
    property bool on: false
    property real t: 0 // 0 at the old one … 1 at the new one
    readonly property real back: Math.sin(Math.PI * t) // how far it has stepped back
    readonly property real zoom: 1 - 0.16 * back
    readonly property int gap: Math.round(width * 0.035)
    signal hypr(string src)

    // what OverviewCell and OverviewWin ask of the overview
    readonly property real p: 1
    readonly property bool spread: false
    readonly property bool moving: true // every pixel, no icons on the stacks
    readonly property int sel: 0
    readonly property int naming: 0
    readonly property int dropId: 0
    readonly property int anchorId: 0
    readonly property var drag: null
    readonly property var found: null
    readonly property int cap: o.cap
    readonly property string wall: o.wall
    readonly property var frost: mist
    readonly property real cw: width
    readonly property real ch: height
    function spot(id) { return { id, x: id === toId && toId !== fromId ? (toId > fromId ? 1 : -1) * (width + gap) : 0, y: 0, w: width, h: height, row: 0, small: false }; }
    function matches() { return true; }
    function point() {}
    function icon(c) { return o.icon(c); }
    function key(id) { return o.key(id); }
    function nameOf(id) { return o.nameOf(id); }

    function go(from, to) {
        if (on) { swap(to); fromId = toId; toId = to; run.restart(); return; } // the next key already: on from there
        Hyprland.refreshToplevels();
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        fromId = from; toId = to; t = 0; out.stop(); veil.opacity = 1; on = true;
        ready.restart();
    }
    function swap(id) { hypr("function() yotland_land(" + id + ") end"); }
    // the pictures first, then the switch below them
    FrameAnimation { id: ready; running: false; onTriggered: if (currentFrame >= 3) { stop(); w.swap(w.toId); run.restart(); } }
    NumberAnimation { id: run; target: w; property: "t"; from: 0; to: 1; duration: 240; easing.type: Easing.InOutCubic; onFinished: out.restart() }
    NumberAnimation { id: out; target: veil; property: "opacity"; to: 0; duration: 50; onFinished: { w.on = false; w.t = 0; } }

    visible: on
    color: "transparent"
    mask: Region {}
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yotland:overview" // same rules: no blur, no animation
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        id: veil
        y: w.o.bar; width: w.width; height: w.height - y
        clip: true
        Item {
            y: -parent.y; width: w.width; height: w.height
            Rectangle { anchors.fill: parent; color: Theme.base }
            Frost { id: mist; anchors.fill: parent; wall: w.wall }
            Rectangle { anchors.fill: parent; color: Theme.base; opacity: Theme.mode === "light" ? 0.3 : 0.25 }
            Loader {
                active: w.on
                anchors.fill: parent
                sourceComponent: Item {
                    transform: [
                        Translate { x: -w.spot(w.toId).x * w.t },
                        Scale { origin.x: w.width / 2; origin.y: w.height / 2; xScale: w.zoom; yScale: w.zoom }
                    ]
                    Repeater {
                        model: ScriptModel { values: [w.fromId, w.toId].filter(id => id > 0) }
                        OverviewCell { required property var modelData; o: w; wsId: modelData; corner: 14 * Math.min(1, w.back * 3) }
                    }
                }
            }
        }
    }
}
