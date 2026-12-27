pragma Singleton
// keys.json (hypr/keys.lua, rewritten on every Hyprland reload) → what the M-/ sheet draws
// unit = { layer, keys: [xkb], label, tier, group } · one key, or a family that acts as one (hjkl, 0–b, [ ] …)
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string file: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/yotland/keys.json"
    property var data: ({ kb: "us", rows: [] })
    readonly property int workspaces: data.workspaces ?? 12 // what Hyprland runs with now; the setting: bin/yot-workspaces
    readonly property string digits: "0123456789ab".slice(0, workspaces) // their keys. Past b only where a key is free (keys.lua)
    readonly property string span: workspaces > 1 ? "0 – " + (Math.min(workspaces, 15) - 1).toString(16) : "0" // in the overview; f = find there

    // the grammar: modifier = role. "M" go · "M-S" move · "M-C" rearrange
    readonly property var layers: [
        { id: "M", verb: "go", mods: ["Super"] },
        { id: "M-S", verb: "move", mods: ["Super", "Shift"] },
        { id: "M-C", verb: "rearrange", mods: ["Super", "Ctrl"] }
    ]
    readonly property var families: ["h j k l", "bracketleft bracketright", digits.split("").join(" "), "comma period",
        "minus equal", "Left Down Up Right", "Prior Next"]
    readonly property var glyphs: ({
        Return: "RET", space: "SPC", Tab: "TAB", Escape: "ESC", BackSpace: "BKSP", minus: "-", equal: "=", comma: ",", period: ".",
        grave: "`", apostrophe: "'", semicolon: ";", slash: "/", backslash: "\\", bracketleft: "[", bracketright: "]",
        numbersign: "#", Left: "←", Down: "↓", Up: "↑", Right: "→", Prior: "PgUp", Next: "PgDn"
    })
    function flat(xs) { return [].concat(...xs); } // Qt's JS has no flat / flatMap
    function glyph(k) { return glyphs[k] ?? k; }
    function word(k) { return ["Return", "space", "Tab", "Escape", "BackSpace"].includes(k) ? glyphs[k] : k; }

    // untagged rows carry a long desc: keep its first clause. "Zen: …" (capital) = app scope, stays
    function brief(s) {
        return s.replace(/\s*\([^)]*\)/g, "").split(" · ")[0].replace(/^([a-z][^:]*):.*$/, "$1")
            .replace(/ left·up.*$/, "").trim();
    }

    // what desc adds beyond the label
    function rest(desc, label) { return desc.startsWith(label) ? desc.slice(label.length).replace(/^[\s·:]+/, "").replace(/^\((.*)\)$/, "$1") : desc; }

    function unitsOf(r) {
        const by = {};
        for (const b of r.binds) (by[b.mods] = by[b.mods] ?? []).push(b);
        const text = r.tier === 1 ? r.label : brief(r.desc), parts = text.split(" / ");
        const mine = Object.keys(by).filter(m => /^M/.test(m));
        const each = (b, alone) => alone ? text
            : b.label !== r.desc && b.label !== r.label ? b.label
            : parts.length === r.binds.length ? parts[r.binds.indexOf(b)] : text;
        return flat(mine.map(layer => {
            const bs = r.cat === "ws" ? by[layer].slice(0, digits.length) : by[layer], keys = bs.map(b => b.key), whole = bs.length === 1 || families.includes(keys.join(" "));
            const unit = (keys, label) => ({ layer, keys, label, tier: r.tier, group: r.group });
            return whole ? [unit(keys, each(bs[0], mine.length === 1 || bs.length > 1))] : bs.map(b => unit([b.key], each(b, false)));
        }));
    }
    readonly property var units: flat(data.rows.map(unitsOf))

    // nouns: families whose core meaning repeats across roles → [{ noun, keys, cells: [label|""] }]
    readonly property var nouns: families.slice(0, 4).map(f => {
        const us = units.filter(u => u.keys.join(" ") === f);
        const noun = us[0]?.group ?? "";
        return { noun, keys: f.split(" "), cells: layers.map(l => {
            const t = us.find(u => u.layer === l.id)?.label ?? "", one = noun.toLowerCase().replace(/s$/, "");
            return t === one ? "go to" : t.replace(new RegExp("( to)? " + one + "$"), ""); // the row already names it
        }) };
    }).filter(n => n.noun)

    // everything else worth a first look, by group
    readonly property var singles: {
        const seen = nouns.map(n => n.keys.join(" ")), out = {};
        for (const u of units)
            if (u.tier === 1 && u.keys[0] !== "space" && !seen.includes(u.keys.join(" "))) (out[u.group] = out[u.group] ?? []).push(u);
        return out;
    }
    readonly property var rescue: data.rows.find(r => r.cat === "rescue")

    // chord as caps, the way Emacs writes it: one cap per chord, M-S-x. M is Super, S Shift, C Control, A Alt
    function caps(mods, keys, short) {
        const ks = keys.map(glyph), text = keys.length > 4 ? ks[0] + "–" + ks[ks.length - 1] : ks.join(" ");
        return [{ text: (mods ? mods + "-" : "") + text, dim: false }];
    }
    function rowCaps(r) { // media / mouse / display-only rows have no useful key names → their own label
        if (!r.binds.length || r.binds.some(b => /^(XF86|mouse)/.test(b.key))) return [{ text: r.keys, dim: false }];
        const by = {};
        for (const b of r.binds) (by[b.mods] = by[b.mods] ?? []).push(b.key);
        return flat(Object.keys(by).map(m => caps(m, by[m])));
    }

    // every key, basics first: the order people need them in, inside a group the common ones first
    readonly property var plan: [["Windows", "Tabs", "Layout", "Monitors", "Touchpad"], ["Workspaces", "Apps", "Shell", "Scratch", "System", "Media"]]
    readonly property var pages: {
        const by = {};
        for (const r of data.rows) (by[r.group] = by[r.group] ?? []).push(r);
        const known = flat(plan), rest = Object.keys(by).filter(g => !known.includes(g));
        return plan.map((gs, i) => [...gs, ...(i ? rest : [])].filter(g => by[g]).map(g => ({ name: g,
            rows: by[g].map((r, i) => ({ r, i })).sort((a, b) => a.r.tier - b.r.tier || a.i - b.i)
                .map(o => ({ caps: rowCaps(o.r), label: o.r.tier === 1 ? o.r.label : brief(o.r.desc) })) })));
    }

    // keyboard view: layer → key → { label, tier }
    readonly property var board: {
        const out = {};
        for (const r of data.rows) for (const b of r.binds) {
            const hex = r.cat === "ws" && /^[0-9a-f]$/.test(b.key);
            const parts = brief(r.desc).split(" / ");
            const label = hex ? (b.mods === "M" ? "ws " : "send ") + b.key
                : b.label !== r.desc ? b.label
                : parts.length === r.binds.length ? parts[r.binds.indexOf(b)] : brief(r.desc);
            (out[b.mods] = out[b.mods] ?? {})[b.key] = { label, tier: r.tier };
        }
        return out;
    }

    // filter: every word must match · binds first, then leader entries no chord already covers
    readonly property var modWords: ({ M: "super", S: "shift", C: "ctrl control", A: "alt" })
    readonly property var pool: [
        ...data.rows.map(r => ({
            caps: rowCaps(r), label: r.tier === 1 ? r.label : brief(r.desc), tier: r.tier,
            note: rest(r.desc, r.tier === 1 ? r.label : brief(r.desc)),
            keys: r.binds.map(b => glyph(b.key).toLowerCase()),
            hay: [r.keys, r.label, r.desc, r.group, ...r.binds.map(b => b.label),
                ...(r.binds[0]?.mods ?? "").split("-").map(m => modWords[m] ?? "")].join(" ").toLowerCase()
        })),
        ...Tree.leaves.filter(l => !l.n.chord).map(l => ({
            caps: [{ text: ["space", ...l.n.p.split("/")].map(glyph).join(" "), dim: false }], label: l.n.d,
            note: Tree.trail(l.n.p.split("/").slice(0, -1)).join(" › "), tier: 3, keys: [], hay: l.hay
        }))
    ]
    function find(q) {
        const ts = q.toLowerCase().split(/\s+/).filter(Boolean);
        const score = x => (x.keys.includes(ts[0]) && ts.length === 1 && ts[0].length === 1 ? 8 : 0)
            + (x.label.toLowerCase().startsWith(ts[0]) ? 4 : x.label.toLowerCase().includes(ts[0]) ? 2 : 0) - x.tier / 4;
        return pool.filter(x => ts.every(t => x.hay.includes(t))).map((x, i) => ({ x, i, s: score(x) }))
            .sort((a, b) => b.s - a.s || a.i - b.i).map(o => o.x);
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
            try { root.data = JSON.parse(text()); } catch (e) { console.warn("apgo: bad keys.json", e); }
        }
    }
}
