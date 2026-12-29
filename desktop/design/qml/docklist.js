.pragma library
// the programs that stay in the dock: ~/.config/yotland/dock.txt, one per line, # = a note. Read and written by the shell (SessionData.qml)

function app(line) { return line.replace(/(^|\s)#.*$/, "").trim(); }

function read(text) { return text.split("\n").map(app).filter((a, i, all) => a && all.indexOf(a) === i); }

// the same file with these programs, in this order. A note stays with the line it is on, or the one under it; what the file starts with stays on top
function write(text, apps) {
    const lines = text.replace(/\n+$/, "").split("\n"), of = {};
    const gap = lines.findIndex(l => !l.trim()), first = lines.findIndex(app), top = first < 0 ? lines.length : gap >= 0 && gap < first ? gap + 1 : first;
    let notes = [];
    lines.slice(top).forEach(l => {
        notes.push(l);
        if (app(l)) { of[app(l)] = of[app(l)] ?? notes; notes = []; }
    });
    return [...lines.slice(0, top).filter((l, i, all) => l || all.length > 1), ...[].concat(...apps.map(a => of[a] ?? [a])), ...notes].join("\n") + "\n";
}

// the kept programs in the order the hand gave them. `hidden`: listed but not installed here; each stays behind the one it stood after
function arrange(list, hidden, kept) {
    const out = kept.filter(a => !hidden.includes(a));
    list.forEach((a, i) => {
        if (!hidden.includes(a)) return;
        const before = list.slice(0, i).reverse().find(b => out.includes(b));
        out.splice(before === undefined ? 0 : out.indexOf(before) + 1, 0, a);
    });
    return out;
}

// the row of icons. One: { key, app, part: kept | line | open | end, size, runs, still: not for the hand }
function length(row, air) { return row.reduce((sum, i) => sum + i.size + air, row.length ? -air : 0); }
function centres(row, air) { // of each, from the middle of the row
    const at = {}; let x = -length(row, air) / 2;
    row.forEach(i => { at[i.key] = x + i.size / 2; x += i.size + air; });
    return at;
}

// the icon `key` is in the hand with its centre at `x`: the row as it will be. The hand holds a program, so all its icons go together.
// Its middle left of the line: kept, at the nearest place; right of it, or off the dock: no longer kept
function plan(row, key, x, off, air) {
    const it = row.find(i => i.key === key);
    if (!it) return null;
    const mine = row.filter(i => i.app === it.app && i.part === it.part);
    const part = p => row.filter(i => i.part === p && !mine.includes(i)).reduce((runs, i) => {
        const last = runs[runs.length - 1];
        last && last[0].app === i.app ? last.push(i) : runs.push([i]);
        return runs;
    }, []);
    const kept = part("kept"), open = part("open"), end = [].concat(...part("end")), line = { key: "line", app: "", part: "line", size: 1 };
    const put = (runs, at, as) => [...runs.slice(0, at), mine.map(i => Object.assign({}, i, { part: as })), ...runs.slice(at)];
    const all = (k, o) => ({ kept: k, open: o, row: [...[].concat(...k), ...(k.length && o.length ? [line] : []), ...[].concat(...o), ...end] });
    const sill = centres(row, air).line, side = sill === undefined ? it.part : x < sill ? "kept" : "open"; // no line: nothing to cross
    const places = side === "kept" ? [...kept, 0].map((_, i) => all(put(kept, i, "kept"), open)) : [...open, 0].map((_, i) => all(kept, put(open, i, "open")));
    const far = p => Math.abs(centres(p.row, air)[key] - x);
    const best = off && it.part === "open" ? { kept: null, row } : off ? it.runs ? all(kept, put(open, open.length, "open")) : all(kept, open) : places.reduce((a, b) => far(b) < far(a) ? b : a);
    const apps = runs => runs.filter(r => !r[0].still).map(r => r[0].app), own = centres(mine, air), hand = {};
    mine.forEach(i => hand[i.key] = own[i.key] - own[key]);
    return { row: best.row, hand, same: !best.kept, kept: best.kept ? apps(best.kept) : [], open: best.kept ? apps(best.open) : [] };
}
