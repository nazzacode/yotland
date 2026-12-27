pragma Singleton
// apgo.json (written by apgo.lua on every Hyprland reload): { delay, tree: [{ k, d, p, chord?, alias?, sticky?, hide?, kids? }] }
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string file: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/yotland/apgo.json"
    property var data: ({ delay: 500, tree: [] })
    readonly property int delay: data.delay
    readonly property var root_: ({ d: "leader", kids: data.tree })

    function at(path) {
        let n = root_;
        for (const k of path) { n = (n.kids ?? []).find(x => x.k === k); if (!n) return null; }
        return n;
    }
    readonly property int rows: { // of the longest page, or of the hits in search
        const most = ns => Math.max(Math.ceil(ns.filter(n => !n.hide).length / 2), ...ns.map(n => n.kids ? most(n.kids) : 0));
        return Math.max(6, most(data.tree));
    }
    function trail(path) { return path.map((_, i) => at(path.slice(0, i + 1))?.d ?? "?"); }

    // alphabetical, Emacs-ish: named keys, then punctuation, then a A b B …
    function rank(k) {
        const named = ["space", "Return", "Tab"];
        if (named.includes(k)) return "0" + named.indexOf(k);
        if (/^[a-z]$/i.test(k)) return "2" + k.toLowerCase() + (k === k.toUpperCase() ? "1" : "0");
        return "1" + k;
    }
    // hide = in no menu, but its key works and find() has it
    function sorted(kids) { return (kids ?? []).filter(n => !n.hide).sort((a, b) => rank(a.k) < rank(b.k) ? -1 : 1); }

    readonly property var leaves: {
        const out = [];
        const walk = (ns, names) => ns.forEach(n => n.kids ? walk(n.kids, [...names, n.d, n.alias ?? ""])
            : out.push({ n, hay: [n.d, n.alias ?? "", ...names, n.chord ?? "", n.p.split("/").join(" ")].join(" ").toLowerCase() }));
        walk(data.tree, []);
        return out;
    }
    function find(q) {
        const ts = q.toLowerCase().split(/\s+/).filter(Boolean);
        if (!ts.length) return [];
        return leaves.filter(x => ts.every(t => x.hay.includes(t)))
            .sort((a, b) => b.n.d.toLowerCase().startsWith(ts[0]) - a.n.d.toLowerCase().startsWith(ts[0]))
            .slice(0, 16).map(x => x.n);
    }

    // missing at start (fresh state dir, rename) → inotify has nothing to watch; poll until it appears
    Timer { id: retry; interval: 2000; onTriggered: view.reload() }
    FileView {
        id: view
        path: root.file
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: retry.restart()
        onLoaded: {
            try { root.data = JSON.parse(text()); } catch (e) { console.warn("apgo: bad apgo.json", e); }
        }
    }
}
