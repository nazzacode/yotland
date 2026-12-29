// Keys.forwardTo: [an Ear]: the key goes on as if this were not here, Shown.qml hears of it (Enter, Esc, arrows)
import QtQuick

Item { Keys.onPressed: ev => { Shown.panel(ev); ev.accepted = false; } }
