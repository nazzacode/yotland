// cover-flow shelf: centre card faces you, neighbours turn away on Y like spines on a shelf, mirrored on the glass below.
// PathView: flat runs either side of the centre carry rot/scale/z, so cards stack and slide through the middle.
// Cheap per frame: thumbs are 960×600 jpgs (= card aspect, no sourceSize/crop), reflections are row slices of the
// same texture (sourceClipRect: no clip → no stencil on rotated items, batches), sprite strips preload one card ahead.
import QtQuick
import Quickshell.Widgets

PathView {
    id: v
    property string cur: ""
    property bool picking: false // picked: centre card swells while the shelf fades
    signal chosen(var w)

    readonly property real cardH: Math.min(height * 0.6, 370)
    readonly property real cardW: cardH * 1.6
    readonly property real cy: height * 0.44
    readonly property real cardTop: y + cy - cardH / 2 // for the pills that hug the centre card
    readonly property real cardBottom: y + cy + cardH / 2

    function focusOn(path) {
        const i = model.findIndex(w => w.path === path);
        positionViewAtIndex(Math.max(0, i), PathView.Center);
    }

    pathItemCount: Math.min(count, 11)
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightRangeMode: PathView.StrictlyEnforceRange
    highlightMoveDuration: 260
    snapMode: PathView.SnapToItem
    movementDirection: PathView.Shortest

    path: Path {
        startX: -v.cardW * 0.2; startY: v.cy
        PathAttribute { name: "rot"; value: 62 }
        PathAttribute { name: "sc"; value: 0.74 }
        PathAttribute { name: "zz"; value: 0 }
        PathAttribute { name: "op"; value: 0 }
        PathLine { x: v.width * 0.5 - v.cardW * 0.57; y: v.cy }
        PathPercent { value: 0.44 }
        PathAttribute { name: "rot"; value: 62 }
        PathAttribute { name: "sc"; value: 0.74 }
        PathAttribute { name: "zz"; value: 50 }
        PathAttribute { name: "op"; value: 1 }
        PathLine { x: v.width * 0.5; y: v.cy }
        PathPercent { value: 0.5 }
        PathAttribute { name: "rot"; value: 0 }
        PathAttribute { name: "sc"; value: 1 }
        PathAttribute { name: "zz"; value: 100 }
        PathAttribute { name: "op"; value: 1 }
        PathLine { x: v.width * 0.5 + v.cardW * 0.57; y: v.cy }
        PathPercent { value: 0.56 }
        PathAttribute { name: "rot"; value: -62 }
        PathAttribute { name: "sc"; value: 0.74 }
        PathAttribute { name: "zz"; value: 50 }
        PathAttribute { name: "op"; value: 1 }
        PathLine { x: v.width + v.cardW * 0.2; y: v.cy }
        PathPercent { value: 1 }
        PathAttribute { name: "rot"; value: -62 }
        PathAttribute { name: "sc"; value: 0.74 }
        PathAttribute { name: "zz"; value: 0 }
        PathAttribute { name: "op"; value: 0 }
    }

    WheelHandler { // wheel / touchpad: one card per notch
        property real acc: 0
        onWheel: e => {
            acc += e.angleDelta.y !== 0 ? e.angleDelta.y : -e.angleDelta.x;
            while (acc >= 120) { v.decrementCurrentIndex(); acc -= 120; }
            while (acc <= -120) { v.incrementCurrentIndex(); acc += 120; }
        }
    }

    delegate: Item {
        id: d
        required property var modelData
        required property int index
        readonly property bool centre: PathView.isCurrentItem
        readonly property bool near: Math.abs(index - v.currentIndex) <= 1 || Math.abs(index - v.currentIndex) === v.count - 1
        width: v.cardW; height: v.cardH
        z: PathView.zz ?? 0
        scale: (PathView.sc ?? 1) * (v.picking && centre ? 1.18 : 1)
        Behavior on scale { enabled: v.picking; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        opacity: PathView.op ?? 1
        transform: Rotation {
            origin.x: d.width / 2; origin.y: d.height / 2
            axis { x: 0; y: 1; z: 0 }
            angle: d.PathView.rot ?? 0
        }

        ClippingRectangle {
            id: face
            anchors.fill: parent
            radius: 12
            color: Qt.rgba(0, 0, 0, 0.25)
            Image {
                id: img
                anchors.fill: parent
                source: d.modelData.thumb ? "file://" + d.modelData.thumb : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
            }
            // live preview: centre video card plays its baked strip (livewall thumbs: 40 frames, 8×5 grid of 480×270)
            // after a short dwell, so flicking past cards doesn't start each one. Interpolated frames = smooth at 10 fps.
            AnimatedSprite {
                id: preview
                readonly property bool on: d.centre && d.modelData.strip !== "" && dwell.done
                anchors.fill: parent
                visible: on
                running: on
                source: on ? "file://" + d.modelData.strip : ""
                frameWidth: 480; frameHeight: 270; frameCount: 40; frameRate: 10
                interpolate: true
                opacity: on ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
            }
            Image { // preload: same url → AnimatedSprite's (sync) load hits the pixmap cache, no hitch on arrival
                visible: false
                asynchronous: true
                source: d.near && d.modelData.strip !== "" ? "file://" + d.modelData.strip : ""
            }
            Timer {
                id: dwell
                property bool done: false
                interval: 400
                running: d.centre
                onRunningChanged: if (!running) done = false
                onTriggered: done = true
            }
            Rectangle { // side cards dim as they turn away
                anchors.fill: parent
                color: "black"
                opacity: d.centre ? 0 : 0.28
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
        }
        Rectangle { // rim: white hairline, brighter on the centre card
            anchors.fill: parent
            radius: 12
            color: "transparent"
            border.width: d.centre ? 2 : 1
            border.color: Qt.rgba(1, 1, 1, d.centre ? 0.55 : 0.14)
        }
        Badge { // live / current marks, top-left
            x: 10; y: 10
            visible: d.modelData.kind !== "still" || d.modelData.path === v.cur
            live: d.modelData.kind !== "still"
            current: d.modelData.path === v.cur
        }

        // reflection: flipped thumb fading out on the glass below, as row slices of falling opacity.
        // Slice i shows source rows just above the bottom edge, mirrored (no mask shader: MultiEffect gave a flat slab).
        Item {
            id: refl
            readonly property int n: 16
            readonly property int sh: Math.round(d.height * 0.3 / n) // whole pixels: overlapping slices showed as bright seams
            readonly property real rows: img.implicitHeight * 0.3 / n // source rows per slice
            y: d.height + 4
            width: d.width; height: sh * n
            visible: img.status === Image.Ready
            Repeater {
                model: refl.visible ? refl.n : 0
                Image {
                    required property int index
                    y: index * refl.sh
                    width: refl.width; height: refl.sh
                    asynchronous: true
                    source: img.source
                    sourceClipRect: Qt.rect(0, img.implicitHeight - (index + 1) * refl.rows, img.implicitWidth, refl.rows)
                    fillMode: Image.Stretch
                    mirrorVertically: true
                    opacity: 0.3 * Math.pow(1 - index / refl.n, 1.6)
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: d.centre ? v.chosen(d.modelData) : v.currentIndex = d.index
        }
    }
}
