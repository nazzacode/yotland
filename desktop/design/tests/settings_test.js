// The settings: node desktop/design/tests/settings_test.js. Every row's command is really run, with every value, in a throwaway home;
// whatever would reach the desktop (dms, hyprctl, pkill, systemd, wallpick …) is a stand-in that only takes what the real one knows
const fs = require("fs"), os = require("os"), path = require("path"), assert = require("assert"), { spawnSync } = require("child_process");
const DOT = path.resolve(__dirname, "../.."), dir = DOT + "/design/settings/", read = f => fs.readFileSync(f, "utf8");
const S = new Function(read(dir + "rows.js").replace(".pragma library", "") + "; return { pages, kind, isOn, over, text, step, next, share, place, may, command, find, at, plain };")();
const rows = JSON.parse(read(dir + "rows.json")), qml = read(dir + "SettingsModal.qml"), by = Object.fromEntries(rows.map(r => [r.id, r]));
let n = 0;
const ok = (x, why) => { n++; assert(x, why); }, same = (a, b, why) => { n++; assert.deepStrictEqual(a, b, why); };

// ---- the list
same(new Set(rows.map(r => r.id)).size, rows.length, "an id twice");
const heads = rows.map(r => r.page + "/" + (r.under ?? ""));
same(new Set(heads).size, heads.filter((h, i) => heads[i - 1] !== h).length, "a group in two places");
const live = qml.match(/property var live: \(\{([\s\S]*?)\}\)/)[1];
for (const r of rows) {
    ok(S.pages.some(p => p.id === r.page), r.id + ": on no page");
    if (r.live) ok(new RegExp(`\\b${r.live}:`).test(live), r.id + ": not live in SettingsModal.qml");
    if (r.set) ok((r.live || r.now) && r.set.includes("{}") && (r.options || r.step), r.id + ": half a row");
    ok(r.set || r.run || r.now, r.id + ": does nothing");
    if (r.run) ok(r.does, r.id + ": a button without a name");
}
for (const l of read(DOT + "/leader/tree.lua").matchAll(/page\("(\w+)"\)/g)) ok(S.pages.some(p => p.id === l[1]) || by[l[1]], "the leader opens no such page: " + l[1]);
// Qt's own JavaScript is older than node's, and does not hand out `const` of a library: both only show on a screen
const files = fs.readdirSync(dir).filter(f => /\.(qml|js)$/.test(f)).map(f => read(dir + f)).join("\n");
ok(!/fromEntries|structuredClone|\.at\(-/.test(files), "not in Qt's JavaScript");
for (const [, f] of files.matchAll(/\bS\.(\w+)/g)) ok(new RegExp(`^(var|function) ${f}\\b`, "m").test(read(dir + "rows.js")), "Qt cannot see " + f);

// ---- left, right, words
same([S.step(by.mode, "light", 1), S.step(by.mode, "dark", 1), S.next(by.mode, "dark")], ["dark", null, "light"]);
same([S.step(by.glass, .3, 1), S.step(by.glass, 1, 1), S.step(by.glass, .05, -1), S.step(by.size, 1.15, -1)], [.4, null, 0, 1.1]);
same([S.text(by.size, 1.15), S.text(by.dock, "true"), S.text(by.moves, "1"), S.text(by.spaces, "12")], ["115%", "One per program", "Off", "12"]);
same(S.text(by.wallpaper, "/x/lake-tahoe.mp4"), "Lake tahoe");
same([S.plain(by.quiet, "true"), S.step(by.lock, "1800", 1), S.step(by.lock, "1234", 1)], ["enableDoNotDisturbIndefinitely", "3600", "300"]);
same([S.may(by.update, "ok"), S.may(by.update, "due"), S.may(by.keys)], [false, true, true]);
same([S.kind(by.listen), S.kind(by.mode), S.kind(by.top), S.isOn(by.top, "visible"), S.over(by.top, "visible"), S.over(by.quiet, "false")], ["switch", "choice", "switch", true, "hide", "enableDoNotDisturbIndefinitely"]);
same(S.command(by.font, "it's"), "design font 'it'\\''s'");
for (const [q, id] of [["lock", "lock"], ["dark", "mode"], ["tasks", "todo"], ["dnd", "quiet"], ["keys", "keys"], ["wallp", "wallpaper"], ["suspend", "sleep"]]) same(S.find(rows, q)[0]?.id, id, "search: " + q);
same(S.find(rows, "zzz"), []); same(S.find(rows, " "), rows);
for (const r of rows.filter(r => r.step)) for (let v = r.from; v !== null; v = S.step(r, v, 1)) same(S.place(r, S.share(r, v)), v, r.id + ": the slider lands beside " + v);

// ---- every command, run
const tmp = fs.mkdtempSync(os.tmpdir() + "/settings-test-"), bin = tmp + "/stand-ins", dot = tmp + "/yotland", state = tmp + "/.local/state/yotland";
process.on("exit", () => fs.rmSync(tmp, { recursive: true, force: true }));
for (const d of [bin, state, tmp + "/.config/DankMaterialShell", tmp + "/run/nix-sync", tmp + "/.local/state/wallpick"]) fs.mkdirSync(d, { recursive: true });
fs.cpSync(DOT, dot, { recursive: true, verbatimSymlinks: true });
fs.writeFileSync(tmp + "/.config/DankMaterialShell/settings.json", '{"barConfigs": [{"id": "default"}]}');
fs.writeFileSync(tmp + "/run/nix-sync/state", "due 2\n");
fs.writeFileSync(tmp + "/.local/state/wallpick/current", "/w/lake.mp4\n"); // bar-ink: no thumbnail of it, so it leaves the letters
const program = (f, text) => fs.writeFileSync(f, "#!/bin/sh\n" + text + "\n", { mode: 0o755 });
for (const f of ["hyprctl", "pkill", "killall", "systemctl", "systemd-run", "notify-send", "ghostty", "xdg-open", "nix-sync", "qs"]) program(`${bin}/${f}`, `echo "${f} $*" >> ${tmp}/asked`);
program(bin + "/yot-logos", `case "$1" in soft|off) mkdir -p ${state}/icons; echo "$1" > ${state}/icons/choice ;; *) exit 2 ;; esac`);
program(bin + "/wallpick", `f=${tmp}/frozen; case "$1 $2" in "list "*) printf 'cur\\t/w/lake.mp4\\t%s\\n' "$([ -f $f ] && echo 1 || echo 0)" ;; "freeze on") touch $f ;; "freeze off") rm -f $f ;; " ") ;; *) exit 2 ;; esac`);
program(bin + "/powerprofilesctl", `case "$1" in get) cat ${tmp}/power ;; set) echo "$2" > ${tmp}/power ;; *) exit 2 ;; esac`);
program(bin + "/dms", `[ "$1 $2" = "ipc call" ] || exit 2; shift 2; k=${tmp}/dms; mkdir -p $k
case "$1 $2" in
  "theme light"|"theme dark") echo $2 > $k/theme ;; "theme getMode") cat $k/theme ;;
  "bar reveal"|"bar hide") [ "$3" = index ] || exit 2; [ "$4" = 0 ] && { [ $2 = hide ] && echo hidden > $k/bar || echo visible > $k/bar; echo BAR_SUCCESS; } ;; "bar status") cat $k/bar ;;
  "bar setPosition") [ "$3" = index ] || exit 2; case $5 in top|bottom) ;; *) exit 2 ;; esac; [ "$4" = 0 ] && { echo $5 > $k/place; echo BAR_SUCCESS; }; exit 0 ;; "bar getPosition") cat $k/place ;;
  "dock reveal") echo true > $k/showDock ;; "dock hide") echo false > $k/showDock ;;
  "settings set") case $3 in dockGroupByApp|dockSmartAutoHide|lockScreenShowMediaPlayer) case $4 in true|false) ;; *) exit 2 ;; esac ;; acLockTimeout|batteryLockTimeout|notificationTimeoutNormal|acMonitorTimeout|acSuspendTimeout|batteryMonitorTimeout|batterySuspendTimeout) [ "$4" -ge 0 ] || exit 2 ;; *) exit 2 ;; esac; echo $4 > $k/$3 ;;
  "settings get") cat $k/$3 ;; "settings open") ;;
  "notifications disableDoNotDisturb") echo false > $k/dnd ;; "notifications enableDoNotDisturbIndefinitely") echo true > $k/dnd ;; "notifications getDoNotDisturb") cat $k/dnd ;;
  *) echo "dms knows no $*" >&2; exit 2 ;;
esac`);
fs.symlinkSync(spawnSync("python3", ["-c", "import sys; print(sys.executable)"], { encoding: "utf8" }).stdout.trim(), bin + "/python3");
const env = { HOME: tmp, GLASS_HOME: tmp + "/glass", XDG_RUNTIME_DIR: tmp + "/run", PATH: `${bin}:${process.env.PATH}`, PYTHONDONTWRITEBYTECODE: "1", YOTLAND_DIR: dot };
fs.mkdirSync(env.GLASS_HOME + "/.local/state/yotland", { recursive: true });
const sh = cmd => {
    const r = spawnSync("sh", ["-c", `B=${dot}/bin; S="\${XDG_STATE_HOME:-$HOME/.local/state}/yotland"; PATH="${bin}:$B:$PATH"; ` + cmd], { env, encoding: "utf8", timeout: 60000 });
    ok(r.status === 0 && !/not found|Traceback/.test(r.stderr), `${cmd}\n  → ${r.status} ${r.stderr}`);
    return r.stdout.trim();
};
for (const r of rows) {
    const all = r.options ? r.options.map(o => o[0]) : r.step ? [r.from, S.place(r, .5), r.to] : [];
    for (const v of all) {
        sh(S.command(r, v));
        if (r.now) same(String(S.plain(r, sh(r.now))), String(v), `${r.id}: set to ${v}`);
    }
    if (r.live && ["size"].includes(r.id)) { sh(S.command(r, r.from)); same(Number(sh("design " + r.id)), r.from, r.id); }
    if (["ws"].includes(r.id)) same(JSON.parse(read(state + "/bar.json"))[r.id], all.at(-1), r.id);
    if (r.id === "version") continue; // the file is made by the build
    if (!r.set && r.now) sh(r.now);
    if (r.run) sh(r.run);
}
same(S.text(by.update, sh(by.update.now)), "Ready");
ok(/apgo settings|sheet/.test(read(tmp + "/asked")), "the key sheet");
console.log(n + " checks ok, " + rows.length + " settings");
