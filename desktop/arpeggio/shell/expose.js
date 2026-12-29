.pragma library
// where the windows go in Exposé: rows of one height, as few as let the pictures be largest. No Qt in here: tests/expose_test.js

// wins = [{ w, h }] in reading order · area = { x, y, w, h } · gap between pictures · lab = room for the line under each
// → [{ x, y, w, h, k, row }]: the picture, k = its scale (never above 1)
function rows(wins, area, gap, lab) {
    if (!wins.length || area.w <= 0 || area.h <= 0) return [];
    const ar = wins.map(w => Math.max(0.45, w.w / Math.max(1, w.h))); // a very narrow window still gets room for its title
    let best = null;
    for (let n = 1; n <= wins.length; n++) {
        const cut = split(ar, n);
        const room = (area.h - n * lab - (n - 1) * gap) / n;
        const h = Math.min(room, ...cut.map(r => (area.w - (r.length - 1) * gap) / r.reduce((s, i) => s + ar[i], 0)));
        if (h > 0 && (!best || h > best.h)) best = { h, cut };
        if (best && room < best.h) break; // more rows only get lower
    }
    if (!best) return [];
    const { h, cut } = best, out = [];
    const top = area.y + (area.h - cut.length * (h + lab) - (cut.length - 1) * gap) / 2;
    cut.forEach((r, row) => {
        let x = area.x + (area.w - r.reduce((s, i) => s + ar[i] * h, 0) - (r.length - 1) * gap) / 2;
        for (const i of r) {
            const bw = ar[i] * h, k = Math.min(1, bw / wins[i].w, h / wins[i].h), pw = wins[i].w * k, ph = wins[i].h * k;
            out[i] = { x: x + (bw - pw) / 2, y: top + row * (h + lab + gap) + (h - ph) / 2, w: pw, h: ph, k, row };
            x += bw + gap;
        }
    });
    return out;
}

// n runs in order, the longest as short as can be
function split(ar, n) {
    const fits = max => {
        const out = [[]]; let s = 0;
        ar.forEach((a, i) => {
            if (out[out.length - 1].length && s + a > max + 1e-9) { out.push([]); s = 0; }
            out[out.length - 1].push(i); s += a;
        });
        return out;
    };
    let lo = Math.max(...ar), hi = ar.reduce((s, a) => s + a, 0);
    for (let i = 0; i < 30; i++) { const mid = (lo + hi) / 2; if (fits(mid).length <= n) hi = mid; else lo = mid; }
    return fits(hi);
}

// all workspaces as a grid, n cells as square as can be; a last row that is not full stands in the middle → { cols, rows, at: [{ c, r }] }
function grid(n) {
    const cols = Math.ceil(Math.sqrt(n)), rows = Math.ceil(n / cols), short = n - cols * (rows - 1);
    return { cols, rows, at: Array.from({ length: n }, (_, i) => { const r = Math.floor(i / cols); return { r, c: i % cols + (r === rows - 1 ? (cols - short) / 2 : 0) }; }) };
}
// the same cells as step() wants them
function cells(g) { return g.at.map(a => ({ x: a.c, w: 0, row: a.r })); }

// arrows: left and right walk in reading order, up and down go to the nearest one in the next row. All wrap
function step(slots, at, dir) {
    const n = slots.length;
    if (!n) return -1;
    if (at < 0) return 0;
    if (dir === "left" || dir === "right") return (at + (dir === "left" ? n - 1 : 1)) % n;
    const last = slots[n - 1].row, row = (slots[at].row + (dir === "up" ? last : 1)) % (last + 1);
    const mid = s => s.x + s.w / 2;
    return slots.reduce((b, s, i) => s.row === row && (b < 0 || Math.abs(mid(s) - mid(slots[at])) < Math.abs(mid(slots[b]) - mid(slots[at]))) ? i : b, -1);
}

// reading order: left to right, top to bottom, a stack's tabs in bar order, floating last. i = hyprctl's client
function order(is) {
    const at = {}; // a tab hidden in its stack may keep an old place: the whole stack goes by the one in front
    for (const i of is) { const g = i.grouped ?? [], s = is.filter(x => g.includes(x.address)); if (g.length > 1) at[i.address] = s.find(x => x.visible) ?? s[0]; }
    const key = i => { const r = at[i.address] ?? i; return [i.floating ? 1 : 0, r.at[0], r.at[1], (i.grouped ?? []).indexOf(i.address), i.address]; };
    return [...is].sort((a, b) => { const p = key(a), q = key(b), k = p.findIndex((v, j) => v !== q[j]); return k < 0 ? 0 : p[k] < q[k] ? -1 : 1; });
}
