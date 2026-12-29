// node desktop/design/tests/sum_test.js
const fs = require("fs"), path = require("path"), assert = require("assert");
const src = fs.readFileSync(path.join(__dirname, "../qml/sum.js"), "utf8").replace(".pragma library", "");
const { read, looks } = new Function(src + "; return { read, looks };")();
const yes = { "48 × 12.5": "600", "48*12.5": "600", "2+3*4": "14", "(2+3)*4": "20", "-2^2": "-4", "2^3^2": "512", "2^-1": "0.5", "0.1+0.2": "0.3", "100/7": "14.2857142857", "200*15%": "30",
    "7 ÷ 2 =": "3.5", "3x4": "12", ".5+.5": "1", "10-4-3": "3", "2*-3": "-6", "((1))+1": "2", "50%": "0.5", "1/3*3": "1", "5 - 5": "0", "2^10": "1024" };
const no = ["", "5", "48 ×", "48 * (2", "1/0", "2 3", "2 3 + 1", "1..2+1", "calc", "2+a", "alert(1)+1", "1;2+3", "()+1", "29-12-2026", "2026-12-29", "50% 3", "9^9^9", "()", "*3", "constructor", "1+" + "(".repeat(300)];
for (const [q, a] of Object.entries(yes)) assert.strictEqual(read(q), a, q);
for (const q of no) assert.strictEqual(read(q), "", q);
assert(looks("48 * 3 +") && !looks("48 apples") && !looks("") && !looks("x"));
console.log(`${Object.keys(yes).length + no.length + 1} checks ok`);
