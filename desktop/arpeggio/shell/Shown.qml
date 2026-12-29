pragma Singleton
// which keys were just pressed, for a film: off unless `show-keys on`. The window is Pressed.qml, what may appear pressed.js
import QtQuick
import Quickshell
import Quickshell.Io
import "pressed.js" as Keyboard

Singleton {
    id: s
    property bool on: false
    property var words: []
    property int count: 0 // a new press, also of the same key
    function say(name) {
        if (!on) return;
        const w = Keyboard.words(name);
        if (w.length) { words = w; count++; }
    }
    function event(what) { if (what === "on" || what === "off") { on = what === "on"; words = []; } else say(what); }
    readonly property var alone: ({ [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "Return", [Qt.Key_Escape]: "Escape", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down" })
    function panel(ev) { if (on && alone[ev.key] && !(ev.modifiers & ~Qt.KeypadModifier)) say(alone[ev.key]); }
    FileView { // kept until you log out
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/yotland-show-keys"
        printErrors: false
        onLoaded: s.on = text().trim() === "1"
    }
}
