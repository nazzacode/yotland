// what a film may show of the keyboard: node arpeggio/tests/pressed_test.js
const fs = require("fs"), path = require("path"), assert = require("assert"), dot = path.resolve(__dirname, "../..");
const words = new Function(fs.readFileSync(dot + "/arpeggio/shell/pressed.js", "utf8").replace(".pragma library", "") + "; return words;")();
let n = 0; const is = (k, w) => { n++; assert.deepStrictEqual(words(k).join(" "), w, k); };
for (const [k, w] of [["M-d", "Super D"], ["M-S-n", "Super Shift N"], ["M-A-Up", "Super Alt ↑"], ["M-C-comma", "Super Ctrl ,"], ["M-,", "Super ,"], ["M-Return", "Super Enter"], ["M-RET", "Super Enter"],
    ["M-0", "Super 0"], ["M", "Super"], ["M M", "Super Super"], ["Escape", "Esc"], ["Return", "Enter"], ["Left", "←"]]) is(k, w);
// typing has no way in, however it is sent
for (const k of ["a", "A", "7", "S-a", "C-a", "A-a", "C-S-v", "hunter2", "M-hunter2", "M-a b", "M-a\nb", "space", "BackSpace", "Tab", "", " ", "M-", "M-S-", "M M M", "M-M-a", "M-secret", "M-Secret", "<b>M-a</b>"]) is(k, "");
// every direct key of ours that the display is told of has a name
const lua = fs.readFileSync(dot + "/hypr/hyprland.lua", "utf8");
for (const [, k] of lua.matchAll(/"(M-(?:[SCA]-)*[A-Za-z0-9]+)"/g)) { n++; assert(/mouse|hjkl|scroll|drag/.test(k) || words(k).length > 1, k + " has no name"); }
console.log(n + " checks ok");
