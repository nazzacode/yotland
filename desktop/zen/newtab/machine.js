// The browser's side of the new tab page. Loaded by zen/config.js (chrome-privileged), put in place by bin/zen-skin:
// <profile>/chrome/newtab. startHome(dir, LOG) → { url, soon(ms), refresh() }.
// Nothing here opens a connection, but for the page pictures and missing icons, and those only to the bookmarked page itself, without cookies.
//   address   resource://yotland-home/index.html = this folder (config.js maps it). Web pages can't link to or load it; extensions (Vimium, Dark
//             Reader …) don't run in it, so its keys and colours are its own
//   data.js   window.HOME = { marks, icons }: written when Zen is idle after start and 0.8 s after a bookmark, tag or icon changes. 0600
//   pages/    <guid>.jpg: a picture of a bookmarked page as a stranger sees it (no cookies). See "pictures"
//   folders   "Home" in the bookmarks menu, made once. See TREE
//   bridge    pin = the bookmark tag "home"; tags; open a bookmark in a new tab (window.open under Shift makes a window). Inside the Home folder
//             only: a new link, a new folder, another name, take one off. Taken off = moved to the folder "Off the home page" in Other
//             Bookmarks, and `back` puts it where it was. Nothing is ever deleted from here
// Prefs: zz.home (off = Zen as shipped), zz.home.icons (on), zz.home.pictures (off; the first look at the pictures turns it on). zz.home.folders, zz.home.folders-done: the folders were made.
/* exported startHome */
var startHome = function (dir, LOG) {
  const HOST = "yotland-home", HOME = `resource://${HOST}/index.html`, PIN = "home", ICON_MAX = 48000;
  const { PlacesUtils } = ChromeUtils.importESModule("resource://gre/modules/PlacesUtils.sys.mjs");
  const { setTimeout, clearTimeout } = ChromeUtils.importESModule("resource://gre/modules/Timer.sys.mjs");
  const { IOUtils, PathUtils, fetch, AbortController, TextDecoder, URL, btoa } = Cu.getGlobalForObject(PlacesUtils);
  const at = (...p) => PathUtils.join(dir.path, ...p);
  const guard = (what, f) => async (...a) => { try { return await f(...a); } catch (e) { LOG(`home ${what} ${e}`); return null; } };

  // ── bookmarks → data.js
  const ROOTS = ["toolbar_____", "menu________", "unfiled_____", "mobile______"], TAGS = "tags________";
  let marks = [], written = null, top = null, homes = []; // top = where the Home folder is, by name; homes = it and the folders in it, empty ones too
  const rows = async (db, sql, ...cols) => (await db.execute(sql)).map(r => cols.map(c => r.getResultByName(c)));
  const read = async () => {
    const db = await PlacesUtils.promiseDBConnection();
    const folders = await rows(db, "SELECT id, guid, parent, title, position FROM moz_bookmarks WHERE type = 2", "id", "guid", "parent", "title", "position");
    const links = await rows(db, `SELECT b.guid, b.parent, b.title, b.position, b.dateAdded AS added, h.url FROM moz_bookmarks b
      JOIN moz_places h ON h.id = b.fk WHERE b.type = 1 ORDER BY b.position`, "guid", "parent", "title", "added", "url");
    const byId = new Map(folders.map(([id, guid, parent, title, pos]) => [id, { guid, parent, title: title || "", pos }]));
    const path = id => { const f = byId.get(id); return !f || ROOTS.includes(f.guid) ? [] : [...path(f.parent), f]; };
    const root = id => { const f = byId.get(id); return !f || ROOTS.includes(f.guid) ? f?.guid : root(f.parent); };
    const order = id => [ROOTS.indexOf(root(id)), ...path(id).map(f => f.pos)];
    const tagOf = id => { const f = byId.get(id); return f && byId.get(f.parent)?.guid === TAGS ? f.title : null; };
    const tags = new Map();
    links.forEach(([, parent, , , url]) => { const t = tagOf(parent); if (t) tags.set(url, [...(tags.get(url) ?? []), t]); });
    const cmp = (a, b) => { for (let i = 0; i < Math.max(a.length, b.length); i++) if ((a[i] ?? -1) !== (b[i] ?? -1)) return (a[i] ?? -1) - (b[i] ?? -1); return 0; };
    const seen = new Set();
    const homeAt = folders.find(([, guid]) => guid === HOME_FOLDER)?.[0], inHome = id => { const f = byId.get(id); return !!f && (id === homeAt || inHome(f.parent)); };
    top = homeAt ? path(homeAt).map(f => f.title).join(" / ") : null;
    homes = homeAt ? folders.filter(([id]) => inHome(id) || id === homeAt).sort((a, b) => cmp(order(a[0]), order(b[0]))).map(([id, guid]) => ({ id: guid, to: path(id).map(f => f.title).join(" / ") })) : [];
    return links.filter(([, parent, , , url]) => !tagOf(parent) && /^https?:/.test(url))
      .map(([guid, parent, title, added, url]) => ({ m: { id: guid, title: (title || "").trim(), url, folder: path(parent).map(f => f.title).join(" / "), tags: tags.get(url) ?? [], added: Math.floor(added / 1000) }, o: [homeAt && inHome(parent) ? 0 : 1, ...order(parent)] }))
      .sort((a, b) => cmp(a.o, b.o)).map(x => x.m)
      .filter(m => !seen.has(m.url) && seen.add(m.url)); // the same page kept twice = one row
  };
  const icon = async url => { try {
    const spec = (await PlacesUtils.favicons.getFaviconForPage(Services.io.newURI(url), 32))?.dataURI?.spec;
    return spec && spec.startsWith("data:image/") && spec.length < ICON_MAX ? spec : null;
  } catch { return null; } };
  const save = async (path, data) => { // private before it has its name
    const tmp = path + ".tmp";
    await (typeof data === "string" ? IOUtils.writeUTF8(tmp, data) : IOUtils.write(tmp, data));
    await IOUtils.setPermissions(tmp, 0o600, false);
    await IOUtils.move(tmp, path);
  };
  const pictures = async () => new Map(await Promise.all((await IOUtils.exists(at("pages")) ? await IOUtils.getChildren(at("pages")) : [])
    .filter(p => p.endsWith(".jpg")).map(async p => [PathUtils.filename(p).slice(0, -4), (await IOUtils.stat(p)).lastModified])));
  const write = guard("data", async () => {
    const next = await read(), icons = [], index = new Map(), pics = await pictures();
    for (const m of next) {
      const spec = await icon(m.url);
      if (spec && !index.has(spec)) index.set(spec, icons.push(spec) - 1);
      if (spec) m.icon = index.get(spec);
      if (pics.has(m.id) && pictureOk(m)) m.pic = `pages/${m.id}.jpg?${pics.get(m.id)}`;
    }
    marks = next;
    const keep = new Set(next.filter(m => m.pic).map(m => m.id)); // unbookmarked, or no longer allowed → its picture goes too
    await Promise.all([...pics.keys()].filter(id => !keep.has(id)).map(id => IOUtils.remove(at("pages", id + ".jpg"))));
    const text = `window.HOME = ${JSON.stringify({ marks: next, icons, top, folders: homes })};\n`;
    written ??= await IOUtils.readUTF8(at("data.js")).catch(() => "");
    if (text === written) return;
    await save(at("data.js"), text);
    written = text;
    bridge.live.forEach(a => { try { a.sendAsyncMessage("changed"); } catch { bridge.live.delete(a); } });
  });
  let timer = null;
  let last = Promise.resolve();
  const refresh = () => last = last.then(write); // one after the other: they share a file
  const soon = (ms = 800) => { clearTimeout(timer); timer = setTimeout(() => ChromeUtils.idleDispatch(refresh, { timeout: 5000 }), ms); };

  // ── folders. Made once, as ordinary bookmarks: from then on they are yours to edit, and Sync carries them. Fixed guids, never to be changed
  // or used again: two computers that both make them hold the same bookmarks, which Sync joins instead of doubling. Deleted = stays deleted,
  // here (zz.home.folders) and on a computer that starts for the first time later (zz.home.folders-done, carried by Sync).
  const HOME_FOLDER = "yotHome_____", MADE = "zz.home.folders", MADE_ANYWHERE = "zz.home.folders-done", MORE = "zz.home.folders-2", MORE_ANYWHERE = "zz.home.folders-2-done", SWAP = "zz.home.folders-3", SWAP_ANYWHERE = "zz.home.folders-3-done";
  // [title, guid, [[name, address, number], …], number of its first link]: the numbers are in the guids
  const TREE = [
    ["News", "yotHomeNews_", [["Hacker News", "https://news.ycombinator.com"], ["Marginal Revolution", "https://marginalrevolution.com"], ["LessWrong", "https://www.lesswrong.com"],
      ["Astral Codex Ten", "https://www.astralcodexten.com"], ["Slate Star Codex", "https://slatestarcodex.com"], ["Gwern", "https://gwern.net"]], 0],
    ["Reading", "yotHomeRead_", [["Works in Progress", "https://worksinprogress.co"], ["Substack", "https://substack.com"], ["Hacker News books", "https://hacker-recommended-books.vercel.app"], ["Five Books", "https://fivebooks.com"]], 6],
    ["Design", "yotHomeDesi_", [["Designeer", "https://designeer.xyz", 13], ["Pinterest", "https://www.pinterest.com", 30], ["FLORA", "https://flora.ai", 31]]],
    ["Interfaces", "yotHomeIntf_", [["Ink & Switch", "https://www.inkandswitch.com"], ["Maggie Appleton", "https://maggieappleton.com"]], 19],
  ];
  // Came later, by the same rule and with marks of their own: added once to a Home folder that is there. Projects = mine.json beside this file
  // ([[name, address], …], yotland.zen.mine), for the pages of whoever owns the computer; no file, no folder.
  const EVERYDAY = ["Everyday", "yotHomeDay__", [["YouTube", "https://www.youtube.com"], ["WhatsApp", "https://web.whatsapp.com"], ["Gmail", "https://mail.google.com"], ["Maps", "https://www.google.com/maps"],
    ["Wikipedia", "https://en.wikipedia.org"], ["GitHub", "https://github.com"], ["Spotify", "https://open.spotify.com"], ["Reddit", "https://www.reddit.com"], ["BBC News", "https://www.bbc.co.uk/news"]]];
  const pref = (name, v) => v === undefined ? Services.prefs.getBoolPref(name, false) : Services.prefs.setBoolPref(name, v);
  for (const m of [MADE_ANYWHERE, MORE_ANYWHERE, SWAP_ANYWHERE]) Services.prefs.getDefaultBranch("").setBoolPref("services.sync.prefs.sync." + m, true); // Sync takes a pref along only if told so on both sides
  const linkId = n => `yotHomeL${String(n).padStart(2, "0")}__`;
  const folders = guard("folders", async () => {
    const { bookmarks: B } = PlacesUtils, made = () => { pref(MADE, true); pref(MADE_ANYWHERE, true); };
    if (pref(MADE) || pref(MADE_ANYWHERE)) return made();
    const old = await Promise.all([HOME_FOLDER, ...TREE.map(f => f[1])].map(guid => B.fetch(guid)));
    if (old.some(Boolean)) return made(); // Sync brought them
    await B.insertTree({ guid: B.menuGuid, children: [{ guid: HOME_FOLDER, type: B.TYPE_FOLDER, title: "Home", children: TREE.map(([title, guid, links, from]) => ({ guid, type: B.TYPE_FOLDER, title,
      children: links.map(([name, url, n], i) => ({ guid: linkId(n ?? from + i), title: name, url })) })) }] });
    pref(SWAP, true); pref(SWAP_ANYWHERE, true);
    return made();
  });
  const more = guard("more folders", async () => {
    const { bookmarks: B } = PlacesUtils, made = () => { pref(MORE, true); pref(MORE_ANYWHERE, true); };
    if (pref(MORE) || pref(MORE_ANYWHERE) || !await B.fetch(HOME_FOLDER)) return made(); // Home was deleted: nothing comes back
    const mine = await IOUtils.readJSON(at("mine.json")).catch(() => []);
    for (const [title, guid, links, id] of [[...EVERYDAY, "D"], ["Projects", "yotHomeMine_", mine, "M"]]) { // each goes to the front: the last one stands first
      if (!links.length || await B.fetch(guid)) continue; // Sync brought it
      await B.insertTree({ guid: HOME_FOLDER, children: [{ guid, type: B.TYPE_FOLDER, title, children: links.map(([name, url], i) => ({ guid: `yotHome${id}${String(i).padStart(2, "0")}__`, title: name, url })) }] });
      await B.update({ guid, parentGuid: HOME_FOLDER, index: 0 });
    }
    return made();
  });
  // 2026-12-28: Design was nine links; three replace them, once. Only what this file had put there goes, to "Off the home page", as with the cross
  const swap = guard("design folder", async () => {
    const { bookmarks: B } = PlacesUtils, [, guid, links] = TREE.find(f => f[0] === "Design"), made = () => { pref(SWAP, true); pref(SWAP_ANYWHERE, true); };
    if (pref(SWAP) || pref(SWAP_ANYWHERE) || !await B.fetch(guid)) return made();
    for (let n = 10; n < 19; n++) if (!links.some(l => l[2] === n) && (await B.fetch(linkId(n)))?.parentGuid === guid) await takeOff(linkId(n));
    for (const [title, url, n] of links) if (!await B.fetch(linkId(n))) await B.insert({ guid: linkId(n), parentGuid: guid, title, url });
    return made();
  });
  const OFF = "yotHomeOff__";
  const takeOff = async guid => {
    const { bookmarks: B } = PlacesUtils;
    if (!await B.fetch(OFF)) await B.insert({ guid: OFF, parentGuid: B.unfiledGuid, type: B.TYPE_FOLDER, title: "Off the home page" });
    await B.update({ guid, parentGuid: OFF, index: B.DEFAULT_INDEX });
  };
  const all = async () => { await folders(); await more(); await swap(); };
  const syncOn = () => !!Services.prefs.getStringPref("services.sync.username", "");
  if (!pref(MADE) || !pref(MORE) || !pref(SWAP)) { // Sync on → only after it has brought what the other computer has
    const synced = () => { try {
      const { Weave } = ChromeUtils.importESModule("resource://services-sync/main.sys.mjs");
      if (["bookmarks", "prefs"].some(e => /^error/.test(Weave.Status.engines[e] ?? ""))) return; // next time
      Services.obs.removeObserver(synced, "weave:service:sync:finish"); all();
    } catch (e) { LOG("home synced " + e); } };
    if (syncOn()) Services.obs.addObserver(synced, "weave:service:sync:finish");
    else setTimeout(() => { if (syncOn()) Services.obs.addObserver(synced, "weave:service:sync:finish"); else all(); }, 4000);
  }

  // ── pictures. Of each bookmark that may have one, as a stranger sees it: Firefox's own background browser, with a cookie jar of its own that is
  // emptied after every page, no history. One at a time, while you are away from the browser and the computer is not on battery; again after a month.
  // Host, path or title that looks private → never. Too wide on purpose: a missing picture costs nothing.
  const NO_HOST = new RegExp(["bank", "natwest", "barclays", "hsbc", "lloyds", "halifax", "santander", "monzo", "starling", "revolut\\.", "nationwide", "tsb\\.", "paypal", "stripe",
    "wise\\.com", "amex", "americanexpress", "klarna", "coinbase", "kraken", "binance", "trading", "invest", "pension", "vanguard", "hargreaves", "mortgage", "loan", "insur", "tax", "hmrc", "payroll", "finance",
    "health", "nhs", "clinic", "hospital", "doctor", "patient", "medic", "pharma", "therap", "dentist",
    "(^|\\.)gov\\b", "(^|\\.)gob\\.", "(^|\\.)gouv\\.", "\\.mil$", "council", "police", "court", "visa", "passport", "embassy",
    "job", "career", "recruit", "linkedin", "indeed", "glassdoor", "greenhouse\\.io", "lever\\.co", "workday", "ashbyhq", "workable", "totaljobs", "reed\\.co",
    "dating", "tinder", "hinge", "bumble", "okcupid", "grindr", "feeld", "(^|\\.)match\\.com", "badoo", "thursday",
    "mail", "outlook", "proton", "zoho", "inbox", "office", "messages", "messenger", "whatsapp", "telegram", "signal", "slack", "discord", "teams\\.",
    "vault", "password", "bitwarden", "lastpass", "auth", "login", "accounts?\\.", "^id\\.", "^sso\\."].join("|"), "i");
  const NO_TEXT = /vault|password|bitwarden|bank|payroll|salary|payslip|health|medical|therapy|inbox|webmail|chatwoot|log.?in|sign.?in|sign.?up|oauth|checkout|billing|invoice|passport|\bvisa\b|dating|\bjobs?\b|careers?\b/i;
  const OWN_NET = /^(localhost|[\d.]+|\[.*|[^.]+)$|\.(local|home|lan|internal|localhost|test|ts\.net)$/i;
  const secret = s => /^[0-9a-f-]{16,}$/i.test(s) && /\d/.test(s) || /[A-Za-z0-9_]{16,}/.test(s) && /\d/.test(s) || /^[\w-]{20,}$/.test(s) && /\d/.test(s) && /[A-Z]/.test(s) && /[a-z]/.test(s)
    || /^(share|shared|invite|invitation|token|reset|verify|confirm|unsubscribe|magic|private|preview)$/i.test(s); // a path that is a key
  const pictureOk = ({ url, title }) => { try {
    const u = Services.io.newURI(url), path = decodeURIComponent(u.pathQueryRef);
    return u.schemeIs("https") && !u.userPass && !u.query && !u.ref && !OWN_NET.test(u.host) && !NO_HOST.test(u.host) && !NO_TEXT.test(path) && !NO_TEXT.test(title) && !path.split("/").some(secret);
  } catch { return false; } };
  const AGE = 30 * 864e5, AGAIN = 7 * 864e5, AWAY = 120e3, PAUSE = 20e3, LOOK = 5 * 60e3, WAIT = 25e3;
  const idle = Cc["@mozilla.org/widget/useridleservice;1"].getService(Ci.nsIUserIdleService);
  const POWER = "/sys/class/power_supply";
  const plugged = async (where = POWER) => { try { // can't tell → no pictures
    const say = async (d, f) => (await IOUtils.readUTF8(PathUtils.join(d, f)).catch(() => "")).trim();
    const all = (await Promise.all((await IOUtils.getChildren(where)).map(async d => ({ type: await say(d, "type"), online: await say(d, "online"), status: await say(d, "status"), scope: await say(d, "scope") })))).filter(x => x.scope !== "Device"); // a mouse has a battery too
    const own = all.filter(x => x.type === "Battery");
    return !own.length || !own.some(x => x.status === "Discharging") && all.some(x => x.online === "1");
  } catch { return false; } };
  const get = (url, type) => { // the whole answer within WAIT, or null
    const stop = new AbortController(), t = setTimeout(() => stop.abort(), WAIT);
    return fetch(url, { credentials: "omit", referrerPolicy: "no-referrer", cache: "no-store", signal: stop.signal })
      .then(async r => r.ok && type.test(r.headers.get("content-type") ?? "") ? { url: r.url, type: r.headers.get("content-type").split(";")[0], data: new Uint8Array(await r.arrayBuffer()) } : null)
      .catch(() => null).finally(() => clearTimeout(t));
  };
  const giveIcon = async (m, page, html) => { // never been there → no icon yet: the one the page names
    const tag = (html.match(/<link\b[^>]*>/gi) ?? []).filter(t => /\brel\s*=\s*["']?[^"'>]*\bicon\b/i.test(t) && !/mask-icon/i.test(t)).map(t => t.match(/\bhref\s*=\s*(?:"([^"]+)"|'([^']+)'|([^\s>]+))/i)).filter(Boolean).map(x => (x[1] ?? x[2] ?? x[3]).replaceAll("&amp;", "&"));
    for (const href of [...tag, "/favicon.ico"].slice(0, 4)) {
      const uri = new URL(href, page), r = uri.protocol === "https:" ? await get(uri.href, /^image\//) : null, data = r?.data;
      if (!data?.length || data.length > 3e5) continue;
      const spec = `data:${r.type};base64,${btoa(Array.from(data, c => String.fromCharCode(c)).join(""))}`;
      try { await PlacesUtils.favicons.setFaviconForPage(Services.io.newURI(m.url), Services.io.newURI(uri.href), Services.io.newURI(spec)); return; } catch { /* not an icon after all */ }
    }
  };
  const during = (o, name, f) => { const had = Object.hasOwn(o, name), old = o[name]; o[name] = function (...a) { return f.call(this, old, ...a); }; return () => { if (had) o[name] = old; else delete o[name]; }; };
  const capture = async url => { // → the picture and where the page ended up; null = it didn't load
    if (!Services.prefs.getBoolPref("privacy.usercontext.about_newtab_segregation.enabled", false)) return null; // its own cookie jar hangs on this
    const { BackgroundPageThumbs: T } = ChromeUtils.importESModule("resource://gre/modules/BackgroundPageThumbs.sys.mjs"), { PageThumbs } = ChromeUtils.importESModule("resource://gre/modules/PageThumbs.sys.mjs");
    const undo = [ // Firefox's tile is small and cut at the sides: a laptop's window instead, whole
      during(T, "_ensureBrowser", function (old) { old.call(this); Object.assign(this._thumbBrowser.style, { width: "1280px", height: "800px" }); }),
      during(PageThumbs, "captureToCanvas", function (old, b, c, args, ...more) { return old.call(this, b, c, args?.isBackgroundThumb ? { ...args, fullScale: true } : args, ...more); }),
    ];
    try { return await new Promise(done => T.capture(url, { dontStore: true, contentType: "image/png", timeout: WAIT, onDone: (_u, _reason, info) => done(info?.data ? info : null) })); }
    finally { undo.forEach(f => f()); }
  };
  const small = async data => { // twice a card, from the top of the page
    const win = Services.wm.getMostRecentWindow("navigator:browser"), W = 640, H = 400;
    if (!win) return null;
    const c = win.document.createElementNS("http://www.w3.org/1999/xhtml", "canvas"), g = c.getContext("2d"), pic = await win.createImageBitmap(new win.Blob([data])), k = W / pic.width;
    Object.assign(c, { width: W, height: H });
    g.fillStyle = win.matchMedia("(prefers-color-scheme: dark)").matches ? "#1c1c1e" : "#f8f8fa"; g.fillRect(0, 0, W, H);
    g.imageSmoothingQuality = "high"; g.drawImage(pic, 0, 0, W, pic.height * k);
    return new Uint8Array(await (await new Promise(r => c.toBlob(r, "image/jpeg", 0.82))).arrayBuffer());
  };
  const picture = async m => { // looked at first without a picture: an error page, a login or another site is not worth one
    const r = await get(m.url, /html/);
    if (!r || !pictureOk({ url: r.url, title: "" })) return false;
    const html = new TextDecoder().decode(r.data.subarray(0, 4e5));
    if (!(await icon(m.url))) await giveIcon(m, r.url, html).catch(() => {});
    const shot = await capture(m.url);
    if (!shot || !pictureOk({ url: shot.finalUrl, title: "" }) || !marks.some(x => x.id === m.id)) return false;
    const data = await small(shot.data);
    if (!data) return false;
    await IOUtils.makeDirectory(at("pages"), { permissions: 0o700 });
    await save(at("pages", m.id + ".jpg"), data);
    return true;
  };
  // icons: a page on the front page you have not been to yet has none. One look at it as a stranger (no cookies), a minute after the start, once a week at most
  const icons = guard("icons", async (list = marks.filter(m => top && (m.folder === top || m.folder.startsWith(top + " / ")))) => {
    const old = await IOUtils.readJSON(at("icons.json")).catch(() => ({})), now = Date.now(), asked = Object.fromEntries(Object.entries(old).filter(([, t]) => now - t < AGAIN));
    for (const m of list) {
      if (!Services.prefs.getBoolPref("zz.home.icons", true) || Services.io.offline || asked[m.id] || !pictureOk(m) || await icon(m.url)) continue;
      asked[m.id] = now;
      const r = await get(m.url, /html/);
      if (r && pictureOk({ url: r.url, title: "" })) await giveIcon(m, r.url, new TextDecoder().decode(r.data.subarray(0, 4e5))).catch(() => {});
    }
    await save(at("icons.json"), JSON.stringify(asked));
    return refresh();
  });
  setTimeout(icons, 60e3);
  const tried = async () => IOUtils.readJSON(at("pages", "tried.json")).catch(() => ({}));
  const due = async () => { // the front page first
    const have = await pictures(), t = await tried(), now = Date.now();
    return marks.filter(m => pictureOk(m) && now - (have.get(m.id) ?? 0) > AGE && now - (t[m.id] ?? 0) > AGAIN);
  };
  const free = async () => Services.prefs.getBoolPref("zz.home.pictures", false) && !Services.io.offline && idle.idleTime > AWAY && await plugged();
  let busy = false;
  const album = guard("pictures", async (may = free, pause = PAUSE) => {
    if (busy) return;
    busy = true;
    try {
      while (await may()) {
        const [m] = await due();
        if (!m) break;
        const ok = await picture(m).catch(e => { LOG(`home picture ${e}`); return false; });
        if (!ok) { await IOUtils.makeDirectory(at("pages"), { permissions: 0o700 }); const ids = new Set(marks.map(x => x.id)); await save(at("pages", "tried.json"), JSON.stringify({ ...Object.fromEntries(Object.entries(await tried()).filter(([id]) => ids.has(id))), [m.id]: Date.now() })); }
        await refresh();
        await new Promise(r => setTimeout(r, pause));
      }
    } finally { busy = false; }
  });
  const lookAgain = () => { album(); setTimeout(lookAgain, LOOK); };
  setTimeout(lookAgain, LOOK);
  IOUtils.remove(at("thumbs"), { recursive: true, ignoreAbsent: true }).catch(() => {}); // the first version's, taken from pages you were signed in to

  // ── bridge. Everything the page says is checked here, in the parent
  const plain = s => typeof s === "string" ? s.normalize("NFC").replace(/[\p{Cc}\p{Cf},]/gu, " ").replace(/\s+/g, " ").trim() : null;
  const cleanTags = list => { // null = refused
    if (!Array.isArray(list) || list.length > 20) return null;
    const out = list.map(plain);
    return out.some(t => !t || t.length > 40) ? null : [...new Map(out.map(t => [t.toLowerCase(), t])).values()].filter(t => t.toLowerCase() !== PIN);
  };
  const setTags = (m, want) => {
    const uri = Services.io.newURI(m.url), have = PlacesUtils.tagging.getTagsForURI(uri), low = l => new Set(l.map(t => t.toLowerCase()));
    const gone = have.filter(t => !low(want).has(t.toLowerCase())), fresh = want.filter(t => !low(have).has(t.toLowerCase()));
    if (gone.length) PlacesUtils.tagging.untagURI(uri, gone);
    if (fresh.length) PlacesUtils.tagging.tagURI(uri, fresh);
  };
  // the Home folder, changed from the page
  const GUID = /^[\w-]{12}$/, was = new Map(); // was: what was taken off → where it stood, till Zen closes
  const inside = guid => GUID.test(guid) && homes.some(f => f.id === guid);
  const nameFor = async url => { // an open tab, the history, or one look at the page as a stranger; private-looking ones are not looked at
    for (const w of Services.wm.getEnumerator("navigator:browser")) { const t = w.gBrowser?.tabs.find(x => x.linkedBrowser.currentURI?.spec === url && !w.PrivateBrowsingUtils?.isWindowPrivate(w)); if (t?.label) return plain(t.label); }
    const seen = plain((await PlacesUtils.history.fetch(url).catch(() => null))?.title ?? "");
    if (seen) return seen;
    const r = pictureOk({ url, title: "" }) && await get(url, /html/), html = r ? new TextDecoder().decode(r.data.subarray(0, 4e5)) : "";
    const win = Services.wm.getMostRecentWindow("navigator:browser");
    return html && win ? plain(new win.DOMParser().parseFromString(html, "text/html").title) : "";
  };
  const shorter = s => s.length <= 60 ? s : s.slice(0, 59).trim() + "…";
  const EDIT = {
    add: async q => {
      const { bookmarks: B } = PlacesUtils;
      let uri; try { uri = new URL(String(q.url).trim()); } catch { return { ok: false, why: "address" }; }
      if (!/^https?:$/.test(uri.protocol) || uri.username || uri.password || uri.href.length > 2000 || !inside(q.to)) return { ok: false, why: "address" };
      const url = uri.href, twin = marks.find(m => m.url === url && (m.folder === top || m.folder.startsWith(top + " / ")));
      if (twin) return { ok: false, why: "twin", at: twin.folder };
      const site = uri.host.replace(/^www\./, ""), { guid } = await B.insert({ parentGuid: q.to, title: site, url });
      await refresh();
      (async () => { // the name and the icon come a moment later
        const name = shorter(await nameFor(url));
        if (name && (await B.fetch(guid))?.title === site) await B.update({ guid, title: name });
        await refresh(); await icons(marks.filter(m => m.id === guid));
      })().catch(e => LOG("home name " + e));
      return { ok: true, id: guid };
    },
    folder: async q => {
      const { bookmarks: B } = PlacesUtils, title = plain(q.title), home = homes.find(f => f.id === HOME_FOLDER);
      if (!title || title.length > 40 || !home || homes.some(f => f.to.toLowerCase() === `${home.to} / ${title}`.toLowerCase())) return { ok: false, why: "name" };
      const { guid } = await B.insert({ parentGuid: HOME_FOLDER, type: B.TYPE_FOLDER, title });
      await refresh(); return { ok: true, id: guid };
    },
    name: async q => {
      const title = plain(q.title), it = GUID.test(q.id) && q.id !== HOME_FOLDER && await PlacesUtils.bookmarks.fetch(q.id);
      if (!title || title.length > 200 || !it || !inside(it.parentGuid)) return { ok: false, why: "name" };
      await PlacesUtils.bookmarks.update({ guid: q.id, title }); await refresh(); return { ok: true };
    },
    off: async q => {
      const { bookmarks: B } = PlacesUtils, it = GUID.test(q.id) && q.id !== HOME_FOLDER && await B.fetch(q.id);
      if (!it || !inside(it.parentGuid)) return { ok: false };
      was.set(it.guid, { parentGuid: it.parentGuid, index: it.index });
      await takeOff(it.guid); await refresh(); return { ok: true };
    },
    back: async q => {
      const { bookmarks: B } = PlacesUtils, to = was.get(q.id);
      if (!to || !await B.fetch(q.id) || !await B.fetch(to.parentGuid)) return { ok: false };
      await B.update({ guid: q.id, ...to }); was.delete(q.id); await refresh(); return { ok: true };
    },
  };
  const ask = (json, from) => {
    if (from.url !== HOME || from.origin !== `resource://${HOST}` || !from.top || from.priv) return { ok: false };
    let q; try { q = JSON.parse(json); } catch { return { ok: false }; }
    if (q?.do === "hello") return { ok: true, hello: true };
    if (q?.do === "pictures") { // you look at the Cards view: from now on they are taken. A no in about:config stays a no
      if (from.gesture && !Services.prefs.prefHasUserValue("zz.home.pictures")) Services.prefs.setBoolPref("zz.home.pictures", true);
      return { ok: !!from.gesture };
    }
    if (Object.hasOwn(EDIT, q?.do ?? "")) return from.gesture && top ? EDIT[q.do](q).catch(e => { LOG(`home ${q.do} ${e}`); return { ok: false }; }) : { ok: false };
    const m = typeof q?.id === "string" && /^[\w-]{12}$/.test(q.id) && marks.find(x => x.id === q.id);
    if (!m || !from.gesture) return { ok: false };
    if (q.do === "open") { from.win?.openWebLinkIn(m.url, "tab", { inBackground: q.behind === true }); return { ok: true }; }
    const have = PlacesUtils.tagging.getTagsForURI(Services.io.newURI(m.url)), pinned = have.some(t => t.toLowerCase() === PIN);
    if (q.do === "pin" && typeof q.on === "boolean") setTags(m, [...have.filter(t => t.toLowerCase() !== PIN), ...(q.on ? [PIN] : [])]);
    else if (q.do === "tags") { const t = cleanTags(q.tags); if (!t) return { ok: false }; setTags(m, [...t, ...(pinned ? [PIN] : [])]); }
    else return { ok: false };
    soon(0);
    return { ok: true };
  };
  // Zen keeps compiled modules between starts and only looks at its own version: bridge.sys.mjs changed → drop that cache once
  const mod = dir.clone(); mod.append("bridge.sys.mjs");
  const stamp = String(mod.lastModifiedTime);
  if (Services.prefs.getStringPref("zz.home.bridge", "") !== stamp) {
    Services.obs.notifyObservers(null, "startupcache-invalidate");
    Services.prefs.setStringPref("zz.home.bridge", stamp);
  }
  const { bridge } = ChromeUtils.importESModule(`resource://${HOST}/bridge.sys.mjs`);
  bridge.ask = ask;
  const actor = { esModuleURI: `resource://${HOST}/bridge.sys.mjs` };
  try { ChromeUtils.unregisterWindowActor("YotlandHome"); } catch { /* first time */ }
  ChromeUtils.registerWindowActor("YotlandHome", {
    parent: actor, child: { ...actor, events: { "yotland-home": { wantUntrusted: true, capture: true } } },
    matches: [`resource://${HOST}/*`], remoteTypes: ["webIsolated"], // this address has a process of its own; no site shares it (no Fission → read only)
    safeForUntrustedWebProcess: true, // Firefox's word for "checked for use outside its own pages": see ask()
  });

  // ── listen
  PlacesUtils.observers.addListener(["bookmark-added", "bookmark-removed", "bookmark-moved", "bookmark-title-changed", "bookmark-url-changed", "bookmark-tags-changed"], () => soon());
  PlacesUtils.observers.addListener(["favicon-changed"], ev => { if (ev.some(e => marks.some(m => m.url === e.url))) soon(3000); });
  return { url: HOME, soon, refresh, test: { ask, cleanTags, pictureOk, plugged, capture, album, due, icons, marks: () => marks } };
};
