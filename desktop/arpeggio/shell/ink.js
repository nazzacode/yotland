.pragma library
// Colours that stay readable on a see-through card, whatever is behind it. Plain JS, tested by tests/ink_test.js.
// A colour here = { r, g, b }, 0–1 (a QML color fits). Contrast = WCAG 2 ratio, 4.5 = the floor for small text.
const FLOOR = 4.5, HOVER = 0.08;

const mix = (a, b, t) => ({ r: a.r + (b.r - a.r) * t, g: a.g + (b.g - a.g) * t, b: a.b + (b.b - a.b) * t });
const lin = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
const lum = c => 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
const BLACK = { r: 0, g: 0, b: 0 }, WHITE = { r: 1, g: 1, b: 1 };

function ratio(a, b) {
    const x = lum(a), y = lum(b);
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

// glass 0 (clearest that can still be read) … 1 (solid) → opacity of the card
function tint(glass) {
    const g = Number(glass);
    return 0.72 + 0.28 * Math.max(0, Math.min(1, isNaN(g) ? 0.5 : g));
}

// what the card can look like: over black, over white, and the same with a row highlighted
function grounds(base, alpha, fg) {
    const seen = [BLACK, WHITE].map(behind => mix(behind, base, alpha));
    return [...seen, ...seen.map(c => mix(c, fg, HOVER))];
}
const worst = (c, gs) => Math.min(...gs.map(g => ratio(c, g)));

// the colour itself if it reads on every ground, else the nearest step towards black or white that does
function legible(c, gs) {
    const pole = worst(WHITE, gs) > worst(BLACK, gs) ? WHITE : BLACK;
    for (let t = 0; t < 1; t += 0.04) {
        const x = mix(c, pole, t);
        if (worst(x, gs) >= FLOOR + 0.1) return x; // 0.1: rounding to 8 bit
    }
    return pole;
}
