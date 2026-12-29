// what an icon in the dock stands for: a small picture of each window, under it its title and the workspace it is on; a + for one more. Knows nothing of the dock: give it
// windows, place it, listen. show([{ top, title, icon, shape, place }]): top = a Wayland toplevel, shape = width / height; [] = nothing left.
// at: the one the icon under the pointer stands for, its title is the bright one.
// Pictures are taken only while it is shown, three a second; one page fades into the next once the next has something to show
import QtQuick
import Quickshell.Wayland
import Quickshell.Widgets

Item {
    id: p
    property real room: 1200 // as wide as it may get
    property var windows: []
    property var at: null
    readonly property bool shown: windows.length > 0
    signal go(var top)
    signal shut(var top)
    signal fresh() // one more window
    readonly property alias hovered: over.hovered

    readonly property int tall: Math.round(Tokens.text * 10) // a picture at most
    readonly property int wide: Math.min(Math.round(tall * 1.6), (room - Tokens.pad) / Math.max(1, windows.length) - Tokens.pad)
    property int front: 0
    readonly property Item page: front ? b : a
    readonly property Item back: front ? a : b
    implicitWidth: page.width
    implicitHeight: page.high + title + 2 * Tokens.pad
    readonly property int least: Math.round(tall * 0.75) // width of the narrowest, so its title has room
    function shaped(s) { return Math.max(0.5, Math.min(3, s || 1.6)); }
    function across(s) { return Math.min(wide, tall * s); }
    readonly property int title: Math.round(Tokens.text * 1.7)

    function show(list) {
        const was = shown;
        if (was && list.length === windows.length && list.every((w, i) => w.top === windows[i].top))
            return; // the same card: it keeps its pictures
        windows = list;
        if (!list.length) {
            swap.stop();
            a.windows = b.windows = [];
        } else if (!was) {
            page.windows = list;
        } else {
            swap.stop(); // before the windows change: a half-built page must not turn
            back.windows = list;
            swap.start();
        }
    }
    function turn() {
        swap.stop();
        front = 1 - front;
        old.restart();
    }
    Timer { id: swap; interval: 200; onTriggered: p.turn() } // no picture by now: turn anyway
    Timer { id: old; interval: Tokens.quick; onTriggered: if (!swap.running) p.back.windows = [] }
    HoverHandler { id: over }

    component Page: Row {
        id: pg
        property var windows: []
        readonly property bool ready: windows.length > 0 && Array.from(children).filter(c => c.ready === true).length === windows.length
        onReadyChanged: if (ready && swap.running && p.back === pg) p.turn()
        readonly property int high: Math.round(Math.max(1, ...windows.map(w => { const s = p.shaped(w.shape); return p.across(s) / s; }))) // the tallest of them: no empty strip over a wide one
        x: Math.round((p.width - width) / 2)
        anchors.bottom: parent.bottom
        opacity: p.page === pg ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Tokens.quick } }
        Repeater {
            model: pg.windows
            Item {
                id: w
                required property var modelData
                required property int index
                readonly property bool ready: shot.hasContent
                readonly property real shape: p.shaped(shot.hasContent && shot.sourceSize.height > 0 ? shot.sourceSize.width / shot.sourceSize.height : modelData.shape)
                readonly property real pw: Math.min(p.across(shape), pg.high * shape)
                readonly property real inner: Math.round(Math.max(pw, Math.min(p.wide, p.least)))
                width: inner + (index > 0 ? 0 : pad) + pad
                height: pg.high + p.title + 2 * pad
                readonly property int pad: Tokens.pad
                readonly property int start: index > 0 ? 0 : pad
                HoverHandler { id: here }
                Item {
                    x: w.start; y: w.pad
                    width: w.inner; height: pg.high
                    Rectangle { // nothing to show yet, or never drawn: its icon
                        anchors.centerIn: parent
                        width: Math.round(w.pw); height: Math.round(w.pw / w.shape)
                        radius: Tokens.inner
                        visible: !shot.hasContent
                        color: Ink.wash(Tokens.hover)
                        Image {
                            anchors.centerIn: parent
                            width: Tokens.dock; height: width
                            sourceSize: Qt.size(2 * width, 2 * width)
                            source: w.modelData.icon ?? ""
                        }
                    }
                    ClippingRectangle { // the picture, corners as on any card within a card
                        anchors.centerIn: parent
                        width: Math.round(w.pw); height: Math.round(w.pw / w.shape)
                        radius: Tokens.inner
                        color: "transparent"
                        ScreencopyView {
                            id: shot
                            anchors.fill: parent
                            captureSource: w.modelData.top
                            live: false
                            paintCursor: false
                        }
                    }
                    Timer { interval: 330; repeat: true; running: shot.hasContent && pg.visible; onTriggered: shot.captureFrame() }
                }
                Text {
                    x: w.start; y: w.pad + pg.high; height: p.title
                    width: w.inner - (here.hovered ? cross.width : 0) - (where.text ? where.implicitWidth + Tokens.pad : 0)
                    verticalAlignment: Text.AlignBottom
                    text: w.modelData.title ?? ""
                    elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText
                    font.family: Tokens.font; font.pixelSize: Tokens.small
                    color: here.hovered || !over.hovered && p.at === w.modelData.top ? Ink.fg : Ink.soft
                    renderType: Text.CurveRendering
                }
                Text { // the workspace it is on
                    id: where
                    anchors { right: parent.right; rightMargin: w.pad + (here.hovered ? cross.width - w.pad / 2 : 0) }
                    y: w.pad + pg.high; height: p.title
                    verticalAlignment: Text.AlignBottom
                    text: w.modelData.place ?? ""
                    textFormat: Text.PlainText
                    font.family: Tokens.font; font.pixelSize: Tokens.small
                    color: Ink.soft
                    renderType: Text.CurveRendering
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: m => m.button === Qt.MiddleButton ? p.shut(w.modelData.top) : p.go(w.modelData.top)
                }
                Item { // close
                    id: cross
                    visible: here.hovered
                    width: p.title; height: p.title
                    anchors { right: parent.right; rightMargin: w.pad / 2; bottom: parent.bottom; bottomMargin: w.pad / 2 }
                    Repeater {
                        model: [45, -45]
                        Rectangle {
                            required property real modelData
                            anchors.centerIn: parent
                            width: Math.round(Tokens.small * 0.8); height: 1.5; radius: 1
                            rotation: modelData; antialiasing: true
                            color: x.containsMouse ? Ink.fg : Ink.soft
                        }
                    }
                    MouseArea { id: x; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.shut(w.modelData.top) }
                }
            }
        }
        Item { // one more window
            visible: pg.windows.length > 0
            width: Tokens.dock; height: pg.high + 2 * Tokens.pad
            Rectangle {
                x: 0; y: Tokens.pad
                width: parent.width - Tokens.pad; height: pg.high
                radius: Tokens.inner
                color: Ink.wash(more.containsMouse ? Tokens.hover : 0)
            }
            Repeater {
                model: [0, 90]
                Rectangle {
                    required property real modelData
                    x: Math.round((parent.width - Tokens.pad - width) / 2); y: Math.round((parent.height - height) / 2)
                    width: Tokens.small; height: 1.5; radius: 1
                    rotation: modelData; antialiasing: true
                    color: more.containsMouse ? Ink.fg : Ink.soft
                }
            }
            MouseArea { id: more; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.fresh() }
        }
    }
    Page { id: a }
    Page { id: b }
}
