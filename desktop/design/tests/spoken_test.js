// What is said or typed in Super+D: node desktop/design/tests/spoken_test.js
const fs = require("fs"), assert = require("assert");
const S = new Function(fs.readFileSync(__dirname + "/../qml/spoken.js", "utf8").replace(".pragma library", "") + "; return { read, sure, program };")();
const NAMES = ["Linear", "Substack", "Zen", "VS Code", "T3 Code", "Ghostty", "Files", "Obsidian", "Spotify", "Google Calendar", "Google Maps", "ChatGPT", "Chatwoot", "Gmail", "Settings", "Reader", "Nextcloud"];
let n = 1;
assert(!/\/[a-z]*u[a-z]*\.|fromEntries|structuredClone|\.at\(|\?<[=!]/.test(fs.readFileSync(__dirname + "/../qml/spoken.js", "utf8")), "not in Qt's JavaScript");
const read = (t, said = true, names = NAMES) => S.read(t, () => names, said);
const is = (t, want, said) => { const got = read(t, said); for (const k in want) { n++; assert.deepStrictEqual(got[k], want[k], `"${t}" ${said === false ? "typed" : "said"}: ${k} = ${JSON.stringify(got[k])}, not ${JSON.stringify(want[k])}`); } };
const opens = (t, name) => { is(t, { kind: "open", query: name, name, run: true, ask: false }); is(t, { kind: "open", query: name, run: false, ask: false }, false); };
const leaves = (t, id, query, run) => { is(t, { kind: "leave", id, query, run, ask: false }); is(t, { kind: "leave", id, run: false, ask: false }, false); };

// ---- programs
opens("Open Linear for me.", "Linear");
opens("open my Substack draft", "Substack");
opens("Hey Yotland, can you open Linear for me please?", "Linear");
opens("could you please launch the Spotify app", "Spotify");
opens("Yotty, show me my calendar", "Google Calendar");
opens("start Ghostty", "Ghostty");
opens("open chat woot", "Chatwoot");
opens("Open up files.", "Files");
opens("okay yacht land open gmail now", "Gmail");
opens("launch chat GPT", "ChatGPT");
is("open code", { kind: "open", query: "code", name: "", run: false });      // two of them: you choose
is("open google", { kind: "open", query: "google", run: false });
is("open the budget spreadsheet", { kind: "open", query: "budget spreadsheet", run: false, ask: false }); // no program: a search, never a question
is("open linear algebra notes", { kind: "open", run: false });
is("open lin", { kind: "open", query: "lin", run: false }, false);

n++; assert.strictEqual(read("Yotland, open my Substack draft.", true, ["Substack Dashboard", "Substack Reader", "Files"]).name, "Substack Dashboard"); // his two
n++; assert.strictEqual(read("open substack", true, ["Substack Dashboard", "Substack Reader"]).name, ""); // you choose
n++; assert.strictEqual(read("open my draft", true, ["Substack Dashboard", "Substack Reader"]).name, "");

// ---- ways to leave: only the lock and sleep by themselves
leaves("log me out", "logout", "log out", false);
leaves("Log out.", "logout", "log out", false);
leaves("can you sign me out please", "logout", "log out", false);
leaves("lock the screen", "lock", "lock", true);
leaves("Good night, Yotland.", "lock", "lock", true);
leaves("goodnight", "lock", "lock", true);
leaves("lock", "lock", "lock", false);
leaves("go to sleep", "sleep", "sleep", true);
leaves("Restart the computer.", "restart", "restart", false);
leaves("please shut down", "off", "power off", false);
leaves("turn the computer off", "off", "power off", false);
leaves("hey yotland shut down my laptop", "off", "power off", false);

// ---- on the way there: nothing to look for yet, nothing to ask
for (const t of ["Hey", "hey yotland", "can you", "Can you open", "Open", "open my", "could you please open the"]) is(t, { kind: "wait", query: "", run: false, ask: false });

// ---- searches stay as they are, typed ones to the letter
for (const t of ["the witness", "open source licence", "my notes", "open", "show", "linear", "please", "startup ideas", "start menu", "show jumping", "lock picking guide", "good night moon", "hey jude", "turn off the lights", "restart the router", "/etc/nixos", "!mail", "linear.app", "log out of github", "3 * 4", ""])
    is(t, { kind: "search", query: t, run: false, ask: true }, false);
is("The Witness.", { kind: "search", query: "The Witness", run: false, ask: false });
is("open source licence", { kind: "search", query: "open source licence", run: false, ask: false });
is("My notes", { kind: "search", query: "My notes", run: false });
is("the people in the next room are talking", { kind: "search", run: false, ask: false }); // overheard: not sent anywhere
is("Linear.", { kind: "search", query: "Linear", run: false });

// ---- questions go on to Claude, said or typed, word for word
for (const t of ["What is the capital of Peru?", "how do I exit vim", "Show me how to rename a branch", "what's the time in Lima", "Can you tell me what day it is?"]) { is(t, { kind: "search", query: t, ask: true, run: false }); is(t, { kind: "search", query: t, ask: true, run: false }, false); }
is("show the difference between two files", { kind: "search", ask: true }, false);

// ---- a request, said: goes to bin/ask whole, though it is no question; talk that only passes by does not
for (const t of ["Yotty, cue the music.", "Yachty, set the volume to 30.", "light mode", "Name this workspace web.", "do not disturb"]) is(t, { kind: "search", ask: true, query: t }, true);
is("so I told him last week", { kind: "search", ask: false }, true);

// ---- a program that is called "Open …"
n++; assert.strictEqual(read("open webui", false, ["Open WebUI"]).query, "open webui");

// ---- the row under Enter must be the one that was said
const app = (name, type = "app") => ({ id: name.toLowerCase(), name, type }), row = id => ({ id: "desk:" + id, name: "Lock", type: "desk" });
const sure = (t, item, want, said = true) => { n++; assert.strictEqual(S.sure(read(t, said), item), want, t + " → " + item?.name); };
sure("Open Linear for me.", app("Linear"), true); sure("Open Linear for me.", app("Obsidian"), false); sure("Open Linear for me.", app("Linear", "clipboard"), false); sure("Open Linear for me.", null, false);
sure("open linear", app("Linear"), false, false); sure("lock the screen", row("lock"), true); sure("lock the screen", row("off"), false);
for (const [t, id] of [["log me out", "logout"], ["restart", "restart"], ["shut down", "off"]]) sure(t, row(id), false);
console.log(n + " checks ok");
