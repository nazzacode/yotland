.pragma library
// Workspaces drawn small: a window's place on the screen → a rectangle in the bar. No QML in here: tests/outlines_test.py runs it

// the part of a screen windows can use (Hyprland's own numbers: pixels, scale, what bar and dock keep free), in logical px
function area(m) {
    const side = (m.transform || 0) % 2 === 1, s = m.scale || 1, r = m.reserved || [0, 0, 0, 0];
    const w = (side ? m.height : m.width) / s, h = (side ? m.width : m.height) / s;
    return { x: m.x + r[0], y: m.y + r[1], w: w - r[0] - r[2], h: h - r[1] - r[3] };
}

// edges that nearly meet are one line: a window under a tab strip starts a little lower than its neighbour
function line_up(vals, near, pick) {
    const out = {};
    let run = [];
    for (const v of [...new Set(vals)].sort((a, b) => a - b).concat(Infinity)) {
        if (run.length && v - run[0] > near) {
            run.forEach(r => out[r] = pick(...run));
            run = [];
        }
        run.push(v);
    }
    return out;
}

// windows (hyprctl clients) of workspace `id` on area `a` → [{x, y, w, h, over}], 0..1, bottom first. Tabs share one place → one entry
function places(windows, id, a) {
    const seen = {}, clamp = v => Math.max(0, Math.min(1, v));
    let all = [];
    for (const c of windows) {
        if (!c || !c.at || !c.size || !c.workspace || c.workspace.id !== id || c.mapped === false)
            continue;
        const tabs = c.grouped && c.grouped.length > 1 ? [...c.grouped].sort().join() : c.address;
        const p = { x: clamp((c.at[0] - a.x) / a.w), y: clamp((c.at[1] - a.y) / a.h), r: clamp((c.at[0] + c.size[0] - a.x) / a.w),
            b: clamp((c.at[1] + c.size[1] - a.y) / a.h), over: !!c.floating, full: (c.fullscreen || 0) > 0 };
        if (seen[tabs] || p.r - p.x < 0.01 || p.b - p.y < 0.01) // off the screen: parked, not to be seen
            continue;
        seen[tabs] = true;
        all.push(p);
    }
    if (all.some(p => p.full)) // it covers the rest
        all = all.filter(p => p.full).slice(-1);
    const tiled = all.filter(p => !p.over), near = 0.03;
    for (const [k, pick] of [["x", Math.min], ["y", Math.min], ["r", Math.max], ["b", Math.max]]) {
        const to = line_up(tiled.map(p => p[k]), near, pick);
        tiled.forEach(p => p[k] = to[p[k]]);
    }
    return tiled.concat(all.filter(p => p.over)).map(p => ({ x: p.x, y: p.y, w: p.r - p.x, h: p.b - p.y, over: p.over }));
}

// → whole pixels in a box of W × H of them. Neighbours keep at least `gap` between them, nothing gets thinner than 2
function pixels(places, W, H, gap) {
    const r = places.map(p => ({ x: Math.round(p.x * W), y: Math.round(p.y * H), r: Math.round((p.x + p.w) * W), b: Math.round((p.y + p.h) * H), over: p.over }));
    const beside = (a, b, lo, hi, l2, h2) => { // a ends where b starts, and they face each other
        const d = b[lo] - a[hi];
        if (d < gap && d > -gap && a[l2] < b[h2] && b[l2] < a[h2])
            a[hi] = Math.max(a[lo] + 2, b[lo] - gap);
    };
    for (const a of r)
        for (const b of r)
            if (a !== b && !a.over && !b.over) {
                beside(a, b, "x", "r", "y", "b");
                beside(a, b, "y", "b", "x", "r");
            }
    return r.map(p => {
        const w = Math.max(2, p.r - p.x), h = Math.max(2, p.b - p.y);
        return { x: Math.min(p.x, W - w), y: Math.min(p.y, H - h), w: w, h: h, over: p.over };
    });
}

// "2 web" → web · "5" → 5 · no name yet → its key, 0…9 a b
function label(name, id) {
    const key = (id - 1).toString(16), n = (name || "").trim();
    return n.startsWith(key + " ") ? n.slice(key.length + 1).trim() : n || key;
}
