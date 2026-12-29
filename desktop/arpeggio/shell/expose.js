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

// the overview: workspaces in use as large as they can be, the empty ones small in a row at the foot. Reading order, as step() wants them
// a = { x, y, w, h, gap, cap (room for a name), ratio (w / h of the screen) } → [{ id, x, y, w, h, row, small }]
function plan(busy, idle, a) {
    const n = idle.length, sg = a.gap * 0.6, sw = n ? Math.min(a.w * 0.085, (a.w - (n - 1) * sg) / n) : 0, sh = sw / a.ratio;
    const foot = n ? sh + a.cap + a.gap * 1.6 : 0, H = a.h - foot, m = busy.length;
    let best = null;
    for (let cols = 1; cols <= m; cols++) {
        const rows = Math.ceil(m / cols);
        const w = Math.min((a.w - (cols - 1) * a.gap) / cols, ((H - rows * a.cap - (rows - 1) * a.gap) / rows) * a.ratio);
        if (!best || w > best.w + 0.5) best = { w, cols, rows };
    }
    const out = [];
    if (best) {
        const { w, cols, rows } = best, h = w / a.ratio, top = a.y + (H - rows * (h + a.cap) - (rows - 1) * a.gap) / 2;
        busy.forEach((id, i) => {
            const row = Math.floor(i / cols), k = row === rows - 1 ? m - cols * row : cols;
            out.push({ id, x: a.x + (a.w - k * w - (k - 1) * a.gap) / 2 + (i % cols) * (w + a.gap), y: top + row * (h + a.cap + a.gap), w, h, row, small: false });
        });
    }
    const x0 = a.x + (a.w - n * sw - (n - 1) * sg) / 2;
    idle.forEach((id, i) => out.push({ id, x: x0 + i * (sw + sg), y: a.y + a.h - sh - a.cap, w: sw, h: sh, row: best ? best.rows : 0, small: true }));
    return out;
}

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
