.pragma library
// rows.json, understood: what a value is called, what left and right do, what a search finds, which command sets it. No state, no drawing.
// row: { id, page, under (a heading), name, words, need (battery | profiles: only where there is one) }
//   + where its value comes from: live (SettingsModal.qml has it already) | now (command that says it)
//   + options [[value, name, said as]] or from/to/step/unit, with `set` ({} = the value) · or `run` (does = its button; when = only at these values)
// the pages, in order; the shell's search reads them too
var pages = [
    { id: "displays", name: "Displays", icon: "monitor", words: "screen monitor resolution scale refresh rate arrange rotation night light brightness" },
    { id: "network", name: "Network", icon: "wifi", words: "wifi wi-fi cable ethernet vpn internet" },
    { id: "bluetooth", name: "Bluetooth", icon: "bluetooth", words: "headphones mouse devices pair" },
    { id: "sound", name: "Sound", icon: "volume_up", words: "speaker microphone volume audio output input" },
    { id: "look", name: "Look", icon: "palette", words: "theme appearance" },
    { id: "bar", name: "Bar and dock", icon: "dock_to_bottom", words: "panel desktop" },
    { id: "keys", name: "Keyboard shortcuts", icon: "keyboard", words: "keys bindings" },
    { id: "power", name: "Power", icon: "power_settings_new", words: "battery sleep lock" },
    { id: "about", name: "About", icon: "info", words: "version system" }
];
const num = v => Number(v);
function at(r, v) { return (r.options ?? []).findIndex(o => o[2] === String(v) || o[0] === String(v)); } // some commands answer in other words than they take
const word = o => o[1] ?? o[0];
const round = (r, v) => { const d = (String(r.step).split(".")[1] ?? "").length; return num(v.toFixed(d)); };

const twoWay = r => r.options?.length === 2 && r.options.map(word).sort().join() === "Off,On";
function kind(r) { return r.run ? "run" : r.step ? "slider" : twoWay(r) ? "switch" : r.options ? "choice" : "word"; }
// a switch: is it on, and what turns it over
function isOn(r, v) { return word(r.options[at(r, v)] ?? [""]) === "On"; }
function over(r, v) { return r.options.find(o => word(o) === (isOn(r, v) ? "Off" : "On"))[0]; }
function text(r, v) {
    if (v === undefined || v === null || v === "") return "";
    if (r.says) return r.says[v] ?? "";
    if (r.id === "wallpaper") return String(v).split("/").pop().replace(/(\.\w{3,4})+$/, "").replace(/[-_]+/g, " ").replace(/^./, c => c.toUpperCase());
    if (r.options) return at(r, v) < 0 ? String(v) : word(r.options[at(r, v)]);
    if (r.unit === "%") return Math.round(num(v) * 100) + "%";
    return r.step ? num(v) + (r.unit ?? "") : String(v);
}
function plain(r, v) { return r.options?.[at(r, v)]?.[0] ?? v; } // … in the word it takes
// left, right: the next value, or null at the end
function step(r, v, by) {
    if (r.options) return r.options[at(r, v) < 0 ? 0 : at(r, v) + by]?.[0] ?? null;
    if (!r.step || v === undefined) return null;
    const n = round(r, Math.max(r.from, Math.min(r.to, num(v) + by * r.step)));
    return n === num(v) ? null : n;
}
// Enter: the next choice, round and round
function next(r, v) { return r.options ? r.options[(at(r, v) + 1) % r.options.length][0] : null; }
function share(r, v) { return (num(v) - r.from) / (r.to - r.from); }
function place(r, s) { return round(r, r.from + Math.round(s * (r.to - r.from) / r.step) * r.step); }
function may(r, v) { return !!r.run && (!r.when || r.when.includes(v)); }
function command(r, v) { return r.set.split("{}").join("'" + String(v).replace(/'/g, "'\\''") + "'"); }
// every word somewhere (rows, or pages: { name, words }); a row whose name starts with it first
function find(rows, q) {
    const ts = q.toLowerCase().split(/\s+/).filter(Boolean);
    if (!ts.length) return rows;
    const hay = r => [r.under, r.name, r.words, ...(r.options ?? []).map(word)].join(" ").toLowerCase();
    const first = r => (r.name.toLowerCase().startsWith(ts[0]) ? 0 : r.name.toLowerCase().includes(ts[0]) ? 1 : 2);
    return rows.filter(r => ts.every(t => hay(r).includes(t))).map((r, i) => [first(r), i, r]).sort((a, b) => a[0] - b[0] || a[1] - b[1]).map(x => x[2]);
}
