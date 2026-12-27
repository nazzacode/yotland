.pragma library
// Workspaces as words (WorkspaceWords.qml): key + name in cells of one width. em = the bar's text size

// in em: a cell, the gap to the next (none in the strip: they share a line)
const SHAPES = { words: [3.92, 0.12], strip: [4.35, 0], boxes: [4.35, 0.35] };
const AIR = 0.48, TIGHT = 0.3, LONGEST = 9; // round a word: wanted, least; a name is cut here

// "2 web" → key 2, name web · "5" → key 5 · no name yet → its key, 0…9 a…f
function parts(name, id) {
    const key = (id - 1).toString(16), n = (name || "").trim();
    if (n.startsWith(key + " "))
        return { key: key, name: n.slice(key.length + 1).trim() };
    return !n || n === key ? { key: key, name: "" } : { key: "", name: n };
}

// widths of the words → widths of the cells, never wider than `room` together. One width for all as long as the longest word fits it:
// about 4.3 em, less on a small screen. Then each its own, long names cut
function cells(words, em, room, look) {
    const [CELL, GAP] = SHAPES[look] ?? SHAPES.words;
    const n = words.length, gap = Math.round(em * GAP), free = room - gap * (n - 1), longest = Math.max(...words);
    const one = Math.min(Math.round(Math.max(em * CELL, longest + em * AIR)), Math.floor(free / n));
    if (one >= longest + em * TIGHT)
        return { even: true, gap: gap, widths: words.map(() => one) };
    let cut = LONGEST * em, own;
    do {
        own = words.map(w => Math.ceil(Math.min(w, cut) + em * AIR));
        cut -= em / 4;
    } while (own.reduce((a, b) => a + b, 0) > free && cut > em);
    return { even: false, gap: gap, widths: own };
}
