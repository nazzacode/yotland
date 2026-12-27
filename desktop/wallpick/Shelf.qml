// cards like spines on a shelf, turned away either side; the centre one faces you and plays. A PathView, so the row has no ends.
// Cheap per frame: thumbs are 960×600 jpgs (= card aspect, no sourceSize or crop), sprite strips preload one card ahead.
import QtQuick
import Quickshell.Widgets

PathView {
    id: v
    property string cur: ""
    property bool picking: false // picked: centre card swells while the shelf fades
    property bool frozen: false
    signal chosen(var w)
    property var favs: [] // file names with a star
    signal starred(var w)

    readonly property real cardH: height
    readonly property real cardW: cardH * 1.6

    function focusOn(path) {
        goTo(Math.max(0, model.findIndex(w => w.path === path)));
    }
    function goTo(i) { // at once, no ride along the row (positionViewAtIndex lands one off in a row of two)
        const ms = highlightMoveDuration;
        highlightMoveDuration = 0; currentIndex = i; highlightMoveDuration = ms;
    }

    component Sign: Label {
        font { family: "lucide"; pixelSize: Theme.px(22) }
        color: "white"
        style: Text.Outline; styleColor: "#66000000" // reads on a pale picture too
    }

    readonly property real mid: 0.4999 // not 0.5: with an even number of cards the last one would sit exactly on the path's end, where it is not drawn
    pathItemCount: Math.min(count, 13)
    preferredHighlightBegin: mid
    preferredHighlightEnd: mid
    highlightRangeMode: PathView.StrictlyEnforceRange
    highlightMoveDuration: 260
    snapMode: PathView.SnapToItem
    movementDirection: PathView.Shortest

    // spines on a shelf: flat runs of turned cards either side, the middle one swings round to face you.
    // First neighbour stands just clear of the middle card, the others almost touch
    readonly property real turn: 62
    readonly property real thin: cardW * 0.74 * Math.cos(turn * Math.PI / 180) // how wide a turned card looks
    readonly property real beside: cardW * 0.505 + thin / 2
    readonly property real run: beside + thin * 1.02 * (pathItemCount / 2 - 1)
    readonly property real one: 1 / Math.max(3, pathItemCount)
    path: Path {
        startX: v.width / 2 - v.run; startY: v.height / 2
        PathAttribute { name: "rot"; value: v.turn }
        PathAttribute { name: "sc"; value: 0.74 }
        PathAttribute { name: "zz"; value: 0 }
        PathLine { x: v.width / 2 - v.beside; y: v.height / 2 }
        PathPercent { value: 0.5 - v.one }
        PathAttribute { name: "rot"; value: v.turn }
        PathAttribute { name: "sc"; value: 0.74 }
        PathAttribute { name: "zz"; value: 50 }
        PathLine { x: v.width / 2; y: v.height / 2 }
        PathPercent { value: v.mid }
        PathAttribute { name: "rot"; value: 0 }
        PathAttribute { name: "sc"; value: 1 }
        PathAttribute { name: "zz"; value: 100 }
        PathLine { x: v.width / 2 + v.beside; y: v.height / 2 }
        PathPercent { value: 0.5 + v.one }
        PathAttribute { name: "rot"; value: -v.turn }
        PathAttribute { name: "sc"; value: 0.74 }
        PathAttribute { name: "zz"; value: 50 }
        PathLine { x: v.width / 2 + v.run; y: v.height / 2 }
        PathPercent { value: 1 }
        PathAttribute { name: "rot"; value: -v.turn }
        PathAttribute { name: "sc"; value: 0.74 }
        PathAttribute { name: "zz"; value: 0 }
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
        readonly property bool fav: v.favs.includes(modelData.path.split("/").pop())
        readonly property bool near: Math.abs(index - v.currentIndex) <= 1 || Math.abs(index - v.currentIndex) === v.count - 1
        width: v.cardW; height: v.cardH
        z: PathView.zz ?? 0
        transform: Rotation {
            origin.x: d.width / 2; origin.y: d.height / 2
            axis { x: 0; y: 1; z: 0 }
            angle: d.PathView.rot ?? 0
        }
        scale: (PathView.sc ?? 1) * (v.picking && centre ? 1.12 : 1)
        Behavior on scale { enabled: v.picking; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        ClippingRectangle {
            id: face
            anchors.fill: parent
            radius: Theme.radius / d.scale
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
            // live preview: centre video card plays its baked strip (wallpick thumbs: 40 frames, 8×5 grid of 480×270)
            // after a short dwell, so flicking past cards doesn't start each one. Interpolated frames = smooth at 10 fps.
            AnimatedSprite {
                id: preview
                readonly property bool on: !v.frozen && d.centre && d.modelData.strip !== "" && dwell.done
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
            Rectangle { // turned cards sit in shade
                anchors.fill: parent
                color: "black"
                opacity: d.centre ? 0 : 0.28
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
        }
        Rectangle { // rim
            anchors.fill: parent
            radius: face.radius
            color: "transparent"
            border.width: d.centre ? 2 : 1
            border.color: Qt.rgba(1, 1, 1, d.centre ? 0.8 : 0.14)
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: d.centre ? v.chosen(d.modelData) : v.currentIndex = d.index
        }
        Row {
            anchors { right: parent.right; bottom: parent.bottom; margins: Theme.px(8) }
            spacing: Theme.px(6)
            visible: d.centre
            Mark { glyph: "\ue176"; checked: d.fav; onToggled: v.starred(d.modelData) } // star: a favourite. F does the same
        }
        Row { // the turned cards: a play sign = it moves, a star = a favourite. In the middle, where no neighbour covers them
            visible: !d.centre
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.px(14) }
            spacing: Theme.px(14)
            Sign { visible: d.modelData.kind !== "still"; text: "\ue13c" }
            Sign { visible: d.fav; text: "\ue176" }
        }
    }
}
