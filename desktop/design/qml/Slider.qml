// the reference look: thin track, ink up to a small upright handle. value 0..1; moved(v) while dragging or scrolling
import QtQuick

Item {
    id: s
    property real value: 0.5
    property bool centred: false // value 0.5 is the middle and fills outwards
    property bool live: true // false: drawn only
    property alias dragging: ma.pressed
    property int notches: 0 // that many places to rest, a mark at each; 0 = anywhere
    property color track: Ink.wash(Tokens.press)
    signal moved(real v)
    property real held: -1 // your hand first: while dragging, and until the new value has come back
    readonly property real shown: Math.max(0, Math.min(1, held >= 0 ? held : value))
    property real drawn: shown
    Behavior on drawn { enabled: !ma.pressed; NumberAnimation { duration: Tokens.quick; easing.type: Easing.OutCubic } }
    Timer { id: settle; interval: 500; onTriggered: s.held = -1 }
    function set(v) {
        v = Math.max(0, Math.min(1, v));
        if (notches > 1) {
            v = Math.round(v * (notches - 1)) / (notches - 1);
            if (Math.abs(v - shown) < 0.001) return settle.restart();
        }
        held = v; moved(v); settle.restart();
    }
    readonly property real at: (width - handle.width) * drawn
    implicitWidth: 160
    implicitHeight: 2 * Math.round(8 * Tokens.k)
    opacity: enabled ? 1 : 0.4
    component Bar: Rectangle { height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter }
    readonly property int air: 3 // track stops short of the handle on both sides
    Bar { x: s.at + handle.width + s.air; width: Math.max(0, s.width - x); color: s.track }
    Bar { visible: s.centred; width: Math.max(0, Math.min(s.at, s.width / 2) - (s.at <= s.width / 2 ? s.air : 0)); color: s.track }
    Bar {
        x: s.centred ? Math.min(s.width / 2, s.at + handle.width + s.air) : 0
        width: Math.max(0, s.centred ? Math.abs(s.at - s.width / 2) - s.air : s.at - s.air)
        color: Ink.wash(Tokens.ink)
    }
    Repeater {
        model: s.notches
        Rectangle {
            required property int index
            readonly property real place: index / (s.notches - 1)
            x: Math.round((s.width - handle.width) * place + (handle.width - width) / 2)
            y: Math.round(s.height / 2 + 7)
            width: 1; height: index * 2 === s.notches - 1 ? 5 : 3
            color: Ink.wash(index * 2 === s.notches - 1 ? 0.6 : 0.32)
        }
    }
    Rectangle {
        id: handle
        x: s.at; width: 4; height: s.implicitHeight; radius: 2
        anchors.verticalCenter: parent.verticalCenter
        color: Ink.wash(ma.containsMouse || ma.pressed ? 1 : Tokens.ink)
    }
    MouseArea {
        id: ma
        anchors.fill: parent; anchors.margins: -6
        enabled: s.live; visible: s.live
        hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor
        // where the hand is, in the slider as it stood when it was taken: Size makes it another length meanwhile
        property var grip: null
        function on(x) { return ma.mapToItem(null, x, 0).x; }
        function to(x) {
            settle.stop();
            const g = on(x);
            s.set((g - grip.left) / grip.run);
            settle.stop();
        }
        function take() { grip = { left: on(6 + handle.width / 2), run: s.width - handle.width }; }
        onReleased: settle.restart()
        onCanceled: settle.restart()
        onPressed: m => { take(); to(m.x); }
        onPositionChanged: m => { if (pressed) to(m.x); }
        onWheel: w => s.set(s.shown + (s.notches > 1 ? Math.sign(w.angleDelta.y) / (s.notches - 1) : w.angleDelta.y / 120 * 0.02))
    }
}
