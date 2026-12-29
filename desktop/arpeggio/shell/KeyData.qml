pragma Singleton
// keys.json (hypr/keys.lua, rewritten on every Hyprland reload): the names of the keys, and the lines of Super+/
import QtQuick
import Quickshell
import Quickshell.Io
import "sheet.js" as Sheet

Singleton {
    id: root
    readonly property string file: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/yotland/keys.json"
    property var data: ({ kb: "us", rows: [] })
    readonly property int workspaces: data.workspaces ?? 12 // what Hyprland runs with now; the setting: bin/yot-workspaces
    readonly property string digits: "0123456789ab".slice(0, workspaces) // their keys. Past b only where a key is free (keys.lua)
    readonly property string span: workspaces > 1 ? "0 – " + (Math.min(workspaces, 15) - 1).toString(16) : "0" // in the overview; f = find there

    readonly property var glyphs: ({
        Return: "RET", space: "SPC", Tab: "TAB", Escape: "ESC", BackSpace: "BKSP", minus: "-", equal: "=", comma: ",", period: ".",
        grave: "`", apostrophe: "'", semicolon: ";", slash: "/", backslash: "\\", bracketleft: "[", bracketright: "]",
        numbersign: "#", Left: "←", Down: "↓", Up: "↑", Right: "→", Prior: "PgUp", Next: "PgDn"
    })
    function glyph(k) { return glyphs[k] ?? k; }
    function word(k) { return ["Return", "space", "Tab", "Escape", "BackSpace"].includes(k) ? glyphs[k] : k; }

    readonly property var entries: Sheet.entries(data.rows) // Super+/ : sheet.js
    readonly property var groups: Sheet.groups(entries)
    readonly property var basics: Sheet.basics(entries) // what it opens with

    // missing at start (fresh state dir, rename) → inotify has nothing to watch; poll until it appears
    Timer { id: retry; interval: 2000; onTriggered: view.reload() }
    FileView {
        id: view
        path: root.file
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: retry.restart()
        onLoaded: {
            try { root.data = JSON.parse(text()); } catch (e) { console.warn("apgo: bad keys.json", e); }
        }
    }
}
