pragma Singleton
// how the menu stands: three rows, a compact block in the middle; more only when its columns would not fit across. The keys that lead out stand at the right end and never add a row
import QtQuick
import Quickshell

Singleton {
    id: f
    readonly property int near: Math.round(Theme.size * 0.45) // letter to word
    readonly property int gap: Math.round(Theme.size * 1.6) // column to column
    readonly property int icon: Math.round(Theme.size * 1.1) // Backspace and Enter are drawn, from our own icons
    readonly property int line: Math.round(Theme.size * 1.3)
    FontMetrics { id: word; font { family: Theme.ui; pixelSize: Theme.size } }
    FontMetrics { id: key; font { family: Theme.mono; pixelSize: Theme.size; weight: Font.Medium } }
    FontMetrics { id: small; font { family: Theme.ui; pixelSize: Theme.size - 3 } }

    function keyText(n, searching) { return (searching ? ["SPC", ...n.p.split("/")] : [n.k]).map(KeyData.word).join(" "); }
    // the keys that do something on this page and are not in its lines: [key, word, icon in place of the key]
    function exits(page, first) {
        const has = k => (page?.kids ?? []).some(n => n.k === k);
        return [
            first && has("space") && ["space", "apps"],
            !first && ["BackSpace", "back", "backspace"],
            page?.sticky && ["Return", "done", "keyboard_return"], // a page that stays open
            !has("/") && ["/", "search"],
            ["esc", "close"],
        ].filter(Boolean);
    }
    function exitKey(exits) { return Math.max(0, ...exits.map(x => x[2] ? icon : Math.ceil(small.advanceWidth(x[0])))); } // the keys' own column
    function columns(list, rows) { return Array.from({ length: Math.ceil(list.length / rows) }, (_, i) => list.slice(i * rows, (i + 1) * rows)); }
    function width(items, exits, rows, searching) {
        const most = (list, of) => Math.max(...list.map(of)), wide = (m, s) => Math.ceil(m.advanceWidth(s));
        const cols = [...columns(items, rows).map(c => most(c, n => wide(key, keyText(n, searching))) + near
                + most(c, n => wide(word, (n.kids ? "+" : "") + n.d) + (n.chord ? 2 * near + wide(small, n.chord) : 0))),
            ...columns(exits, rows).map(c => exitKey(exits) + near + most(c, x => wide(small, x[1])))];
        return cols.reduce((a, b) => a + b, 0) + gap * (cols.length - 1);
    }
    function rows(items, exits, room, searching) {
        let r = Math.min(3, items.length);
        while (r < items.length && width(items, exits, r, searching) > room) r++;
        return r;
    }
}
