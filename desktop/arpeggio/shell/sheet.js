.pragma library
// keys.json rows → what Super+/ shows, in words for somebody who has never seen this computer. tests/sheet_test.js
// entry = { n: its number, group, mod: "" | "Shift" | "Ctrl" | "Alt", sup: needs Super held, keys: [caps], raw: [xkb names], say, hay }
const NAME = { Return: "Enter", RET: "Enter", space: "Space", SPC: "Space", Escape: "Esc", ESC: "Esc", BackSpace: "Backspace", Backspace: "Backspace", comma: ",", period: ".", minus: "−", equal: "=",
    grave: "`", apostrophe: "'", semicolon: ";", slash: "/", backslash: "\\", bracketleft: "[", bracketright: "]", Left: "←", Down: "↓", Up: "↑", Right: "→",
    Print: "Print", "mouse:272": "drag", "mouse:273": "right drag", mouse_down: "scroll", mouse_up: "scroll" };
const MOD = { S: "Shift", C: "Ctrl", A: "Alt" };
const cap = k => NAME[k] ?? (k.length === 1 ? k.toUpperCase() : k);

// by the row's name in hyprland.lua. A list = one line per key, or per modifier. Not here → the row's own label
const SAY = {
    "M-hjkl": "go to window", "M-S-hjkl": "move window", "M-C-hjkl": "swap windows", "M-q": "close", "M-S-q": "force quit", "M-f": "full screen", "M-m": "swap left and right", "M-`": "clear the desk, hold: peek",
    "M-v": "float", "M-c": "centre", "M-Tab / M-S-Tab": ["next window", "previous window"], "M-x": "last window", "M-C-t": "columns to rows",
    "M-t": "tabs on, off", "M-i": "tab into left window", "M-S-[ / M-S-]": "move tab",
    "M-←↓↑→": "move border", "M-S-←↓↑→": "gaps", "M-BackSpace": "even sizes", "M-S-BackSpace": "even sizes and gaps", "M-r / M-S-r": ["next width", "next height"],
    "M-- / M-=": ["smaller", "larger"], "M-S-m": "gaps on, off", "M-drag / M-rdrag": ["move window", "resize window"], "M-scroll": "next workspace",
    "M-0..b": "go to workspace", "M-S-0..b": "send window there", "M-o": "overview", "M-S-n": "name workspace", "M-S-x": "last workspace",
    "M-, / M-.": "go to monitor", "M-S-, / M-S-.": "send window there", "M-C-, / M-C-.": "send workspace there",
    "M-SPC": "menu", "M-RET": "terminal", "M-d": "open an app", "M-g": "find a window", "M-semicolon": "ask Yotty", "M-s": "dictate", "M-e": "files", "M-w": "wallpaper", "M-p": "settings",
    "M-A-t": "tabs from other computer", "C-Tab / C-S-Tab": ["next tab in Zen", "previous tab"],
    "M-[ / M-]": ["calendar", "control centre"], "M-/": "this list", "M-S-t": "dark, light", "M-u / M-n": ["bar on, off", "dock on, off"], "M-S-v": "clipboard",
    "M-'": "scratch windows", "M-S-'": "put window in, out", "M-S-RET": "drop-down terminal",
    "M-ESC": "lock", "M-S-ESC": "power", "M-A-Up / M-A-Down / M-A-0 / M-A-g": ["stronger glass", "clearer glass", "normal glass", "glass slider"],
    "M-C-BackSpace": "stop Claude's mouse", "Print / M-S-s": "screenshot an area", "M-C-s": "screenshot", "S-Print / C-Print": ["screenshot the screen", "screenshot a window"],
    "M-A-k / M-A-j": ["louder", "quieter"], "M-A-l / M-A-h": ["brighter", "dimmer"],
};
// rows without a binding of their own: what to press, spelled out
const HAND = {
    "C-Tab / C-S-Tab": [["Ctrl Tab"], "Zen: tabs with pictures"],
    "tap M": [["tap Super"], "menu"], "tap M twice": [["tap Super twice"], "windows here"], "3 fingers ← →": [["3 fingers ← →"], "next workspace"], "3 fingers ↑ / ↓": [["3 fingers ↑"], "overview"],
    "C-A-Backspace": [["Ctrl Alt Backspace"], "frozen: start again"], "A-SysRq-k / REISUB": [["Alt SysRq K"], "end session"],
};
const TITLE = { Layout: "Sizes", Shell: "Desktop", Scratch: "Scratch" };
const ORDER = ["Windows", "Tabs", "Layout", "Workspaces", "Monitors", "Apps", "Shell", "Scratch", "System"];
const LAST = "Or just"; // no Super
const FAMILY = [["h", "j", "k", "l"], ["Left", "Down", "Up", "Right"], ["comma", "period"], ["bracketleft", "bracketright"]];
const ARROW = { h: "←", j: "↓", k: "↑", l: "→", Left: "←", Down: "↓", Up: "↑", Right: "→", comma: "←", period: "→", bracketleft: "←", bracketright: "→" };

function brief(r) { return (r.tier === 1 ? r.label : r.desc.replace(/\s*\([^)]*\)/g, "").split(" · ")[0].replace(/^([a-z][^:]*):.*$/, "$1")).trim(); }
function entries(rows) {
    const out = [], rank = g => { const i = ORDER.indexOf(g); return i < 0 ? ORDER.length : i; };
    rows.forEach((r, at) => {
        if (r.group === "Media") return; // the picture is printed on the key
        const add = (mods, raw, keys, say) => {
            const sup = /^M/.test(mods), mod = mods.split("-").filter(m => MOD[m]).map(m => MOD[m]).join(" ");
            out.push({ at, n: out.length, tier: r.tier, group: sup ? r.group : LAST, mod, sup, raw, keys, say, ws: r.cat === "ws" && raw.length > 4,
                hay: [say, mod, sup ? "super" : "", ...keys, sup ? TITLE[r.group] ?? r.group : "", r.label, r.desc].join(" ").toLowerCase() });
        };
        if (HAND[r.keys] || !r.binds.length) { const [k, say] = HAND[r.keys] ?? [[r.keys], brief(r)]; return add("", [], k, say); }
        const by = {}, say = SAY[r.keys] ?? brief(r), list = Array.isArray(say);
        for (const b of r.binds) (by[b.mods] = by[b.mods] ?? []).push(b);
        for (const m of Object.keys(by)) {
            const text = b => list ? say[r.binds.indexOf(b)] ?? say[0] : say;
            const raw = by[m].map(b => b.key), same = by[m].every(b => text(b) === text(by[m][0]));
            const caps = raw.map(cap).filter((k, i, all) => all.indexOf(k) === i);
            if (same) add(m, raw, caps.length > 4 ? [caps[0], "–", caps[caps.length - 1]] : caps, text(by[m][0]));
            else for (const b of by[m]) add(m, [b.key], [cap(b.key)], text(b));
        }
    });
    return out.sort((a, b) => (a.sup ? 0 : 1) - (b.sup ? 0 : 1) || rank(a.group) - rank(b.group) || (a.sup ? a.tier - b.tier : 0) || a.at - b.at || a.n - b.n); // n: Qt's sort is not stable
}

// what somebody needs on the first day, and what gets pressed most, most used first.
// [modifier, xkb names, words]: a key that is not bound any more drops out by itself
const BASICS = [
    ["Windows", [["", "h j k l", "go left, down, up, right"], ["Shift", "h j k l", "move the window there"], ["", "f", "full screen"], ["", "r", "narrower, wider"], ["", "q", "close"], ["", "mouse:272", "move with the mouse"], ["", "z", "undo"]]],
    ["Open", [["", "d", "an app"], ["", "Return", "terminal"], ["", "e", "files"], ["", "g", "find an open window"], ["", "semicolon", "ask Yotty"], ["", "s", "speak, it types"], ["", "space", "menu: everything else"]]],
    ["Show and hide", [["", "n", "dock"], ["", "u", "top bar"], ["", "bracketleft", "calendar"], ["", "bracketright", "control centre"], ["", "p", "settings"], ["", "grave", "clear the desk"], ["Shift", "Return", "drop-down terminal"]]],
    ["Workspaces", [["", "0", "go to a workspace"], ["Shift", "0", "send the window there"], ["", "o", "see them all"], ["Shift", "n", "give it a name"], ["Ctrl", "comma period", "to the other screen"]]],
    ["Look", [["", "w", "wallpaper"], ["Shift", "t", "dark, light"], ["Alt", "Up", "stronger glass"], ["Alt", "Down", "clearer glass"], ["", "minus equal", "smaller, larger windows"]]],
    ["Computer", [["Shift", "s", "screenshot"], ["", "Escape", "lock"], ["Shift", "Escape", "power off, sleep"], ["Alt", "k j", "louder, quieter"], ["", "slash", "this list"]]],
];
function basics(es) {
    return BASICS.map(([title, lines]) => ({ title, list: lines.map(([mod, keys, say]) => {
        const raw = keys.split(" "), all = es.filter(e => e.sup && e.mod === mod && e.raw.some(k => raw.includes(k)));
        if (!raw.every(k => all.some(e => e.raw.includes(k)))) return null;
        return { n: all[0].n, sup: true, mod, raw, keys: all[0].ws ? ["0", "–", cap(all[0].raw.filter(k => /^[0-9]$/.test(k)).pop())] : raw.map(cap), say, hay: "" };
    }).filter(Boolean) })).filter(g => g.list.length);
}
function title(g) { return TITLE[g] ?? g; }

// one letter = that key; more = words, all of them
function hit(e, q) {
    const ts = q.toLowerCase().split(/\s+/).filter(Boolean);
    if (ts.length === 1 && ts[0].length === 1) return e.raw.some(k => cap(k).toLowerCase() === ts[0]);
    return ts.every(t => e.hay.includes(t));
}

// groups, in order
function groups(es) {
    const out = [];
    for (const e of es) { let g = out.find(g => g.name === e.group); if (!g) out.push(g = { name: e.group, title: title(e.group), list: [] }); g.list.push(e); }
    return out;
}
// groups → n columns, order kept, the tallest as low as it can be. A group takes its lines, a title and the air before it
function columns(gs, n, air) {
    const h = gs.map(g => g.list.length + 1), tall = (a, b) => h.slice(a, b).reduce((x, y) => x + y, 0) + air * Math.max(0, b - a - 1), memo = {};
    const best = (a, n) => {
        const k = a + ":" + n;
        if (memo[k]) return memo[k];
        if (n <= 1) return memo[k] = { max: tall(a, h.length), cuts: [] };
        let win = null;
        for (let b = a + 1; b <= h.length; b++) { const r = best(b, n - 1), max = Math.max(tall(a, b), r.max); if (!win || max < win.max) win = { max, cuts: [b, ...r.cuts] }; }
        return memo[k] = win ?? { max: 0, cuts: [] };
    };
    const cuts = [0, ...best(0, n).cuts, gs.length];
    return cuts.slice(1).map((b, i) => gs.slice(cuts[i], b)).filter(c => c.length);
}

// one line per key: what it does alone, with Shift, with Ctrl, with Alt. A key that has a family stands in the family's line
const LAYERS = ["", "Shift", "Ctrl", "Alt"];
function table(es) {
    const mine = es.filter(e => e.sup), out = [], home = e => FAMILY.find(f => e.raw.every(k => f.includes(k))) ?? (e.raw.length > 4 || /^[0-9ab]$/.test(e.raw[0]) ? null : e.raw);
    const wide = mine.find(e => e.ws);
    for (const e of mine) {
        const f = home(e) ?? wide?.raw ?? e.raw, id = f.join(" ");
        let row = out.find(r => r.id === id);
        if (!row) out.push(row = { id, keys: f === wide?.raw ? wide.keys : f.map(cap).filter((k, i, all) => all.indexOf(k) === i), cells: LAYERS.map(() => []), raw: f });
        row.cells[Math.max(0, LAYERS.indexOf(e.mod))].push(Object.assign({ part: e.raw.length < f.length ? e.keys : [] }, e));
    }
    for (const r of out) for (const c of r.cells) c.sort((a, b) => r.raw.indexOf(a.raw[0]) - r.raw.indexOf(b.raw[0]));
    return out;
}

// one layer of the keyboard: xkb name → { say, e }
function board(es, mod) {
    const out = {};
    for (const e of es) if (e.sup && e.mod === mod) for (const k of e.raw) {
        const say = e.ws ? (mod ? "send to " : "go to ") + cap(k) : e.raw.length > 1 && ARROW[k] ? e.say.replace(/ there$/, "") + (/workspace/.test(e.say) ? "" : " " + ARROW[k]) : e.say;
        out[k] = { say, e };
    }
    return out;
}
