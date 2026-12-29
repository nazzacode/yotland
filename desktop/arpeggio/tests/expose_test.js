// Exposé's layout: node desktop/arpeggio/tests/expose_test.js
const fs = require("fs"), assert = require("assert");
const E = new Function(fs.readFileSync(__dirname + "/../shell/expose.js", "utf8").replace(".pragma library", "") + "; return { rows, split, step, order, grid, cells };")();
const area = { x: 100, y: 300, w: 2800, h: 1380 };
const over = (a, b) => a.x < b.x + b.w - .01 && b.x < a.x + a.w - .01 && a.y < b.y + b.h - .01 && b.y < a.y + a.h - .01;
const shapes = [[1700, 1650], [1200, 850], [2786, 1442], [420, 1600], [1787, 475], [3072, 1728], [300, 200]];
let n = 0;
for (let len = 0; len <= 24; len++) {
    const wins = Array.from({ length: len }, (_, i) => { const [w, h] = shapes[(i * 5 + len) % shapes.length]; return { w, h }; });
    const s = E.rows(wins, area, 60, 40);
    assert.equal(s.length, len); n++;
    s.forEach((a, i) => {
        assert(a.k > 0 && a.k <= 1 && Math.abs(a.w / a.h - wins[i].w / wins[i].h) < .01, "keeps its shape");
        assert(a.x >= area.x - .5 && a.x + a.w <= area.x + area.w + .5 && a.y >= area.y - .5 && a.y + a.h + 40 <= area.y + area.h + .5, `inside, ${len}: ${JSON.stringify(a)}`);
        s.forEach((b, j) => assert(i === j || !over(a, b), "no two overlap")); n += 3;
    });
    s.slice(1).forEach((b, i) => assert(b.row >= s[i].row, "reading order"));
    if (len) for (const d of ["left", "right", "up", "down"]) s.forEach((_, i) => { const t = E.step(s, i, d); assert(t >= 0 && t < len); n++; });
}
// the drawing: two browsers in one stack, terminal and code in another, notes below → three above, two below
const draw = [[58.4, 57], [58.4, 57], [39.2, 29.8], [39.2, 29.8], [39.2, 26.5]].map(([w, h]) => ({ w: w * 30, h: h * 30 }));
const d = E.rows(draw, area, 78, 40);
assert.deepEqual(d.map(x => x.row), [0, 0, 0, 1, 1]);
assert.equal(E.step(d, 0, "down"), 3); assert.equal(E.step(d, 2, "down"), 4); assert.equal(E.step(d, 4, "right"), 0); assert.equal(E.step(d, 1, "left"), 0);
assert.equal(E.step([], -1, "left"), -1); assert.equal(E.step(d, -1, "down"), 0);
const c = (address, x, y, grouped = [address], floating = false, visible = false) => ({ address, at: [x, y], grouped, floating, visible });
assert.deepEqual(E.order([c("f", 0, 0, ["f"], true), c("n", 60, 35), c("t2", 60, 4, ["t1", "t2"], false, true), c("z", 0, 4), c("t1", 999, 999, ["t1", "t2"])]).map(i => i.address), ["z", "t1", "t2", "n", "f"]);
// the overview: 1 to 16 workspaces, none outside, none on another, the last row in the middle; every one is reached with the arrows
for (let t = 1; t <= 16; t++) {
    const g = E.grid(t), at = g.at, cells = E.cells(g), last = at.filter(a => a.r === g.rows - 1);
    assert(at.length === t && at.every(a => a.c >= 0 && a.c <= g.cols - 1 && a.r < g.rows) && new Set(at.map(a => a.c + "," + a.r)).size === t, "grid " + t);
    assert.equal(last[0].c + last[last.length - 1].c, g.cols - 1, "the last row stands in the middle, " + t);
    const seen = new Set([0]); for (const i of seen) for (const d of ["left", "right", "up", "down"]) seen.add(E.step(cells, i, d));
    assert.equal(seen.size, t); n += 3;
}
assert.deepEqual(["down", "up"].map(d => E.step(E.cells(E.grid(12)), 5, d)), [9, 1]);
assert.deepEqual([0, 2].map(i => E.step(E.cells(E.grid(5)), i, "down")), [3, 4]);
console.log(n + 10 + " checks ok");
