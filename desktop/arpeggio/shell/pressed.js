.pragma library
// the keys a film may show (bin/show-keys). Only what is listed here comes out: Super with something, or Enter, Esc and the arrows from
// one of our own panels. Typed text has no way in: nothing here reads the keyboard, each binding and panel reports itself. tests/pressed_test.js
const MOD = { M: "Super", S: "Shift", C: "Ctrl", A: "Alt" };
const NAME = { Return: "Enter", RET: "Enter", Escape: "Esc", ESC: "Esc", space: "Space", SPC: "Space", Tab: "Tab", TAB: "Tab", BackSpace: "Backspace",
    Left: "←", Right: "→", Up: "↑", Down: "↓", comma: ",", period: ".", slash: "/", minus: "-", equal: "=", semicolon: ";", apostrophe: "'",
    bracketleft: "[", bracketright: "]", grave: "`" };
const ALONE = ["Return", "Escape", "Left", "Right", "Up", "Down"];

// "M-S-n" → ["Super", "Shift", "N"] · "M" = Super tapped · "M M" = twice · anything else → []
function words(s) {
    if (s === "M" || s === "M M") return s.split(" ").map(() => MOD.M);
    if (ALONE.includes(s)) return [NAME[s]];
    const m = /^M-((?:[SCA]-)*)([a-z0-9,./=;'[\]-]|[A-Z][A-Za-z]+|[a-z]{3,})$/.exec(s), key = m && (NAME[m[2]] ?? (m[2].length === 1 ? m[2].toUpperCase() : null));
    return key ? [MOD.M, ...m[1].split("-").filter(Boolean).map(x => MOD[x]), key] : [];
}
