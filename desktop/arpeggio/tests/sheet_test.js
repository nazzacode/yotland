// the words and the order of Super+/ : node arpeggio/tests/sheet_test.js. The rows are made up; this computer's own keys.json is checked too, if there is one
const fs = require("fs"), os = require("os"), path = require("path"), assert = require("assert");
const S = new Function(fs.readFileSync(path.resolve(__dirname, "../shell/sheet.js"), "utf8").replace(".pragma library", "") + "; return { entries, groups, basics, BASICS, columns, table, board, hit, SAY, HAND };")();
let n = 0; const same = (a, b, why) => { n++; assert.deepStrictEqual(a, b, why); }, ok = (x, why) => { n++; assert(x, why); };
const row = (group, keys, binds, label = "x", tier = 1, cat = "") => ({ group, keys, label, desc: label, tier, cat, binds: binds.map(([mods, key]) => ({ mods, key, label })) });
const many = (mods, keys) => keys.split(" ").map(k => [mods, k]);
const rows = [
    row("Windows", "M-hjkl", many("M", "h j k l")), row("Windows", "M-S-q", many("M-S", "q"), "x", 2), row("Windows", "M-q", many("M", "q")), row("Windows", "M-Tab / M-S-Tab", [["M", "Tab"], ["M-S", "Tab"]]),
    row("Shell", "M-[ / M-]", many("M", "bracketleft bracketright")), row("Tabs", "M-S-[ / M-S-]", many("M-S", "bracketleft bracketright")),
    row("Workspaces", "M-0..b", many("M", "0 1 2 3 4 5 6 7 8 9 a b"), "workspace", 1, "ws"), row("System", "M-A-k / M-A-j", many("M-A", "k j")),
    row("System", "Print / M-S-s", [["", "Print"], ["M-S", "s"]]), row("Workspaces", "tap M twice", []), row("Media", "Vol+", [["", "XF86AudioRaiseVolume"]]),
    row("Garden", "M-y", many("M", "y"), "water the plants"), row("Apps", "M-y y", many("M", "p"), "Pears: ripe (soon) · later", 2)];
const es = S.entries(rows), line = e => [e.sup ? "Super" : "", e.mod, e.keys.join(" "), e.say].filter(Boolean).join(" "), all = es.map(line);
same(all, ["Super H J K L go to window", "Super Q close", "Super Tab next window", "Super Shift Tab previous window", "Super Shift Q force quit", "Super Shift [ ] move tab", "Super 0 – B go to workspace", "Super P Pears: ripe",
    "Super [ calendar", "Super ] control centre", "Super Alt K louder", "Super Alt J quieter", "Super Shift S screenshot an area", "Super Y water the plants", "Print screenshot an area", "tap Super twice windows here"], "words, order, unknown rows keep their own");
same(S.groups(es).map(g => g.title), ["Windows", "Tabs", "Workspaces", "Apps", "Desktop", "System", "Garden", "Or just"], "groups");
for (let k = 1; k < 10; k++) { // order kept, nothing lost, never higher than with one column less
    const gs = S.groups(es), c = S.columns(gs, k, .6), high = c => Math.max(...c.map(x => x.reduce((a, g) => a + g.list.length + 1.6, -.6)));
    same([].concat(...c), gs, k + " columns"); ok(c.length <= k && high(c) <= high(S.columns(gs, Math.max(1, k - 1), .6)), k + " columns: higher");
}
same(S.basics(es).map(g => g.title + ": " + g.list.map(l => [l.mod, ...l.keys, l.say].filter(Boolean).join(" ")).join(" · ")), [
    "Windows: H J K L go left, down, up, right · Q close", "Show and hide: [ calendar · ] control centre · P settings", "Workspaces: 0 – 9 go to a workspace", "Computer: Shift S screenshot · Alt K J louder, quieter"], "basics: only what is bound");
const t = S.table(es), at = id => t.find(r => r.keys.join(" ") === id);
same(at("H J K L").cells.map(c => c.map(e => [...e.part, e.say].join(" "))), [["go to window"], [], [], ["J quieter", "K louder"]], "a key stands in its family's line");
same(at("[ ]").cells.slice(0, 2).map(c => c.map(e => [...e.part, e.say].join(" "))), [["[ calendar", "] control centre"], ["move tab"]], "a pair");
same(t.reduce((a, r) => a + r.cells.reduce((b, c) => b + c.length, 0), 0), es.filter(e => e.sup).length, "the table holds all");
same([S.board(es, "").h.say, S.board(es, "")["3"].say, S.board(es, "Shift").bracketright.say, S.board(es, "Ctrl")], ["go to window ←", "go to 3", "move tab →", {}], "keyboard");
const find = q => es.filter(e => S.hit(e, q)).map(line);
same(find("q"), ["Super Q close", "Super Shift Q force quit"], "one letter = the key"); same(find("shift tab"), ["Super Shift Tab previous window", "Super Shift [ ] move tab"], "every word"); same(find("SCREENSHOT").length, 2, "any case"); same(find("firewall"), [], "nothing");

const live = (process.env.XDG_STATE_HOME || os.homedir() + "/.local/state") + "/yotland/keys.json";
if (fs.existsSync(live)) {
    const mine = JSON.parse(fs.readFileSync(live)).rows, e = S.entries(mine), names = new Set(mine.map(r => r.keys)), want = new Set();
    for (const r of mine) if (r.group !== "Media" && !S.HAND[r.keys]) for (const b of r.binds) want.add(b.mods + " " + b.key);
    const M = { Shift: "S", Ctrl: "C", Alt: "A" }, have = new Set([].concat(...e.map(x => x.raw.map(k => [x.sup ? "M" : "", ...x.mod.split(" ").filter(Boolean).map(m => M[m])].filter(Boolean).join("-") + " " + k))));
    same([...want].filter(k => !have.has(k)), [], "a key is missing");
    const b = S.basics(e), told = b.reduce((n, g) => n + g.list.length, 0), meant = S.BASICS.reduce((n, g) => n + g[1].length, 0);
    if (told < meant) console.log("basics without a key here: " + (meant - told)); // fine for a day: keys.json is written by the running desktop
    for (const x of e) ok(x.say.length <= 26, x.say + ": too long");
    const gone = Object.keys(S.SAY).filter(k => !names.has(k)); if (gone.length) console.log("words for keys that are gone: " + gone.join(", "));
}
console.log(n + " checks ok");
