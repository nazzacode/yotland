// Yotland's keys and glass for Zen: bin/zen-skin puts it beside the program. Runs with the browser's own rights; the first line must be a comment.
// Ctrl+Shift+-/= : UI scale (layout.css.devPixelsPerPx) ∓0.1, live.  Ctrl+Shift+0 : reset to system (-1).
// Services is global here (importing it throws). Errors go to the pref zz.autoconfig.log.
try {
  const LOG = m => Services.prefs.setStringPref("zz.autoconfig.log", Services.prefs.getStringPref("zz.autoconfig.log", "").slice(-400) + " | " + m);
  // Layout, applied once so later UI changes stick: separate top bar, hidden at the start; the sidebar shown, not Zen's collapsed one
  // (that can't be dragged): its least width is lowered (SIDEBAR_MIN below), so dragging it thin gives squares.
  if (Services.prefs.getIntPref("zz.layout", 0) < 2) {
    Services.prefs.setBoolPref("zen.view.use-single-toolbar", false);
    Services.prefs.setBoolPref("zen.view.sidebar-expanded", true);
    Services.prefs.setBoolPref("zz.layout.bars-pending", true);
    Services.prefs.setIntPref("zz.layout", 2);
  }
  const PREF = "layout.css.devPixelsPerPx";
  const clamp = x => Math.min(3, Math.max(0.5, Math.round(x * 10) / 10));
  const cur = win => { const v = parseFloat(Services.prefs.getStringPref(PREF, "-1")); return v > 0 ? v : win.devicePixelRatio; };
  const set = v => Services.prefs.setStringPref(PREF, String(v));
  const ACT = { Minus: w => set(clamp(cur(w) - 0.1)), Equal: w => set(clamp(cur(w) + 0.1)), Digit0: () => set(-1) };
  // F18 (sent by Hyprland M-S-f = tile fullscreen, hypr/hyprland.lua; any modifiers: Super+Shift are
  // still held): fullscreen this tab's video. Chrome caller → no user gesture needed. YouTube: the player
  // element, so its controls come along; elsewhere the largest visible <video>.
  const VIDEO_FS = "data:application/javascript," + encodeURIComponent("(" + (() => {
    const d = content.document;
    if (d.fullscreenElement) return;
    const v = [...d.querySelectorAll("video")].filter(x => x.offsetWidth > 0)
      .sort((x, y) => y.offsetWidth * y.offsetHeight - x.offsetWidth * x.offsetHeight)[0];
    const el = d.querySelector("#movie_player") || v;
    if (el) el.requestFullscreen();
  }) + ")()");
  const videoFs = win => { try { win.gBrowser.selectedBrowser.messageManager.loadFrameScript(VIDEO_FS, false); } catch (err) { LOG("videoFs " + err); } };
  const hook = win => win.addEventListener("keydown", e => {
    if (e.code === "F18") { e.preventDefault(); e.stopImmediatePropagation(); return videoFs(win); }
    const f = e.ctrlKey && e.shiftKey && !e.altKey && !e.metaKey && ACT[e.code];
    if (!f) return;
    e.preventDefault(); e.stopImmediatePropagation(); f(win);
  }, true);
  // Web apps (Taskbar Tabs, no tab strip): stray tabs are invisible + steal keys. Blank → close; real URL → main window, unfocused.
  const BLANK = /^(about:(blank|newtab|home)|https:\/\/vimium\.github\.io\/new-tab|moz-extension:\/\/[^/]+\/pages\/blank\.html)/;
  // New tab + home page = <profile>/chrome/newtab, zen/newtab/machine.js does the work. Prefs are set
  // on the default branch: nothing sticks in the profile, and no page installed or zz.home = false → Zen as shipped.
  const VIMIUM_NEW = /^https:\/\/vimium\.github\.io\/new-tab/;
  // replace-newtab off = Ctrl+T makes a tab with this page and the address bar focused (on: only the floating bar, over the old page).
  // Esc in the empty address bar gives the keys to the page (Firefox does that for its new tab): b, /, arrows.
  const home = (() => { try {
    const dir = Services.dirsvc.get("UChrm", Ci.nsIFile); dir.append("newtab");
    const machine = dir.clone(); machine.append("machine.js");
    if (!machine.exists() || !Services.prefs.getBoolPref("zz.home", true)) return null;
    const scope = {};
    Services.io.getProtocolHandler("resource").QueryInterface(Ci.nsIResProtocolHandler).setSubstitution("yotland-home", Services.io.newFileURI(dir)); // not open to web pages
    Services.scriptloader.loadSubScriptWithOptions("resource://yotland-home/machine.js", { target: scope, ignoreCache: true });
    const h = scope.startHome(dir, LOG), def = Services.prefs.getDefaultBranch("");
    def.setBoolPref("zen.urlbar.replace-newtab", false);
    def.setStringPref("browser.startup.homepage", h.url);
    def.setBoolPref("browser.newtab.extensionControlled", true); // read for private windows only: Ctrl+T there stays about:privatebrowsing
    Services.obs.addObserver(function first() { Services.obs.removeObserver(first, "final-ui-startup"); // before the first window
      try { ChromeUtils.importESModule("resource:///modules/AboutNewTab.sys.mjs").AboutNewTab.newTabURL = h.url; } catch (e) { LOG("home address " + e); }
    }, "final-ui-startup");
    return h;
  } catch (e) { LOG("home " + e); return null; } })();
  const isBlank = url => BLANK.test(url) || (!!home && url.split("#")[0] === home.url);
  const homeWindow = win => {
    if (!home) return;
    const { gBrowser: gb, PrivateBrowsingUtils: P } = win;
    if (P.isWindowPrivate(win)) return gb.addTabsProgressListener({ onLocationChange: (b, _p, _r, to) => { // keeps Zen's own private page
      if (isBlank(to.spec) && to.schemeIs("resource")) win.setTimeout(() => b.fixupAndLoadURIString("about:privatebrowsing", { triggeringPrincipal: Services.scriptSecurityManager.getSystemPrincipal() }), 0);
    } });
    const add = gb.addTab; // a new tab = our page, free, the keyboard in the address bar: the command bar comes over it with the first letter or Ctrl+L. By Ctrl+T, the button, or Vimium's t (which opens a page of its own on the web, with its own box)
    gb.addTab = function (url, opts) {
      const t = VIMIUM_NEW.test(url ?? "");
      if (!t && url !== home.url) return add.apply(this, arguments);
      const tab = add.call(this, home.url, t ? { ...opts, triggeringPrincipal: Services.scriptSecurityManager.getSystemPrincipal() } : opts);
      if (t) win.setTimeout(() => { if (tab.selected) win.gURLBar.focus(); }, 0); // a tab made by an add-on gives the keyboard to the page
      return tab;
    };
    home.soon(3000); win.zzHome = home; /* tests */
  };
  const browsers = () => [...Services.wm.getEnumerator("navigator:browser")];
  const isWebapp = w => w.document.documentElement.hasAttribute("taskbartab");
  const webApps = () => ChromeUtils.importESModule("moz-src:///browser/components/taskbartabs/TaskbarTabs.sys.mjs").TaskbarTabs; // Zen 1.27: moved from resource:///modules
  // Links out of a web app window. To a site that is a web app itself → its window, opened if need be (the same app = this window): `door` stands
  // before Zen's own way out, so no tab is made and Zen does not come forward. The page gets null for it, as with rel=noopener. Else → as Zen does
  // it: a tab in Zen, in front. window.open with a size (sign-ins) is never touched. The address decides, port included; on
  // www.google.com also the first part of the path.
  let apps = []; // the registry, read when an app window opens
  const appKey = x => { try { const u = Services.io.newURI(x); return /^https?$/.test(u.scheme) ? u.hostPort + (u.host === "www.google.com" ? "/" + u.filePath.split("/")[1] : "") : null; } catch { return null; } };
  const appOf = url => { const k = appKey(url); return k && apps.find(t => appKey(t.startUrl) === k); };
  const openApp = async (win, app, url) => { try {
    const is = w => w.document.documentElement.getAttribute("taskbartab") === app.id, there = is(win) ? win : browsers().find(is);
    if (!there) return void await webApps().openWindow({ id: (await webApps().getTaskbarTab(app.id)).id, startUrl: url, userContextId: app.userContextId, shortcutRelativePath: app.shortcutRelativePath });
    there.gBrowser.selectedBrowser.fixupAndLoadURIString(url, { triggeringPrincipal: win.gBrowser.selectedBrowser.contentPrincipal });
    there.focus();
  } catch (err) { LOG("app link " + err); apps = apps.filter(a => a !== app); win.openTrustedLinkIn(url, "tab"); } }; // newer than this run of Zen
  const door = () => { // once for all windows: each page keeps the BrowserDOMWindow of its window from the start, so the class is where to stand
    const { BrowserDOMWindow: { prototype: P } } = ChromeUtils.importESModule("resource:///modules/BrowserDOMWindow.sys.mjs"), D = Ci.nsIBrowserDOMWindow;
    for (const name of ["createContentWindow", "openURI", "createContentWindowInFrame", "openURIInFrame"]) {
      const old = P[name];
      P[name] = function (uri, info, where, flags, ...rest) {
        const app = uri && this.win && isWebapp(this.win) && !(flags & D.OPEN_EXTERNAL) && ![D.OPEN_NEWWINDOW, D.OPEN_CURRENTWINDOW, D.OPEN_PRINT_BROWSER].includes(where) && appOf(uri.spec);
        if (!app) return old.call(this, uri, info, where, flags, ...rest);
        openApp(this.win, app, uri.spec);
        throw Components.Exception("opened in its web app", Cr.NS_ERROR_ABORT); // null would make Zen open a window of its own
      };
    }
  };
  try { door(); } catch (e) { LOG("door " + e); }
  const clicks = win => {
    const link = win.openLinkIn;
    win.openLinkIn = (url, where, opts) => { // middle click, the menu
      const app = /^tab|^window$/.test(where) && appOf(url);
      if (app) return void openApp(win, app, url);
      link.call(win, url, where, /^tab/.test(where) ? { ...opts, inBackground: false } : opts);
      if (/^tab/.test(where)) browsers().find(w => !isWebapp(w) && w.gBrowser.selectedBrowser.userTypedValue === url)?.focus();
    };
  };
  const rehome = (win, tab) => { // a tab made in the app window itself (an add-on)
    const { gBrowser: gb } = win, url = tab.linkedBrowser.userTypedValue || tab.linkedBrowser.currentURI.spec, app = appOf(url);
    gb.selectedTab = gb.tabs[0];
    gb.selectedBrowser.focus();
    const main = !isBlank(url) && !app && browsers().find(w => !isWebapp(w) && w.toolbar.visible && !w.PrivateBrowsingUtils.isWindowPrivate(w));
    if (main) { main.gBrowser.adoptTab(tab, { selectTab: true }); return main.focus(); }
    if (app) openApp(win, app, url); else if (!isBlank(url)) win.openTrustedLinkIn(url, "window");
    return gb.removeTab(tab, { animate: false });
  };
  const webapp = win => {
    win.gBrowser.tabContainer.addEventListener("TabOpen", e => win.setTimeout(() => {
      try { if (e.target.isConnected) rehome(win, e.target); } catch (err) { LOG("rehome " + err); }
    }, 0));
    win.IOUtils.readJSON(win.PathUtils.join(win.PathUtils.profileDir, "taskbartabs", "taskbartabs.json")).then(r => { apps = r.taskbarTabs; }).catch(err => LOG("apps " + err));
    clicks(win);
  };
  // One pinned tab in several windows (zen.window-sync.enabled = false: each window has its own copy, under one id). Zen keeps what ANY window
  // still has, and a deletion that arrives over Sync reaches only the first window. So a tab closed here came back from an old window, on every
  // computer. Closed in one window → closed in all; deleted on another computer → gone from all.
  const mains = () => browsers().filter(w => !isWebapp(w) && !w.closed && w.gBrowser && !w.PrivateBrowsingUtils.isWindowPrivate(w));
  const dropTwin = (w, id) => { try {
    const el = id && w.document.getElementById(id);
    if (el?.isZenFolder) return void el.delete();
    if (el && w.gBrowser.isTab(el) && el.pinned && !el.closing) w.gBrowser.removeTab(el, { animate: false });
  } catch (e) { LOG("twin " + e); } };
  const twins = win => win.gBrowser.tabContainer.addEventListener("TabClose", e => {
    const t = e.target;
    if (!t.pinned || !t.id || e.detail?.adoptedBy || Services.prefs.getBoolPref("zen.window-sync.enabled", true)) return; // moved to another window, or Zen does it itself
    win.setTimeout(() => mains().filter(w => w !== win).forEach(w => dropTwin(w, t.id)), 0);
  });
  // Spaces sync guard. Zen's Spaces engine (workspaces + tabs over Mozilla Sync) applies incoming records into a normal window. With only
  // web apps open every record fails, the cursor moves on, and they are lost for good. So:
  //   1. no normal window → skip the engine: cursor stays, records wait for a window
  //   2. a record still fails → next sync re-pulls everything (≤ 1 per REPULL_GAP: no loop on a bad record)
  //   3. first normal window appears → sync now, not at the next 10 min tick
  const REPULL = "zz.spaces-sync.repull", REPULL_AT = "zz.spaces-sync.repull-at", REPULL_GAP = 6 * 3600;
  const weave = () => ChromeUtils.importESModule("resource://services-sync/main.sys.mjs").Weave;
  const syncWin = () => ChromeUtils.importESModule("resource:///modules/zen/ZenWindowSync.sys.mjs").ZenWindowSync.firstSyncedWindow;
  const now = () => Math.floor(Date.now() / 1000);
  const guardSpaces = (eng, hasWin = syncWin) => {
    if (!eng || eng.zzGuard) return;
    eng.zzGuard = true;
    const sync = eng.sync, apply = eng._store.applyIncomingBatch;
    eng._store.applyIncomingBatch = async function (...a) {
      const failed = await apply.apply(this, a);
      for (const r of a[0] || []) if (r.deleted) for (const w of mains()) dropTwin(w, r.id);
      if (failed.length) { Services.prefs.setBoolPref(REPULL, true); LOG(`spaces: ${failed.length} failed → repull`); }
      return failed;
    };
    eng.sync = async function () {
      if (!hasWin()) return false;
      if (Services.prefs.getBoolPref(REPULL, false) && now() - Services.prefs.getIntPref(REPULL_AT, 0) > REPULL_GAP) {
        Services.prefs.setBoolPref(REPULL, false); Services.prefs.setIntPref(REPULL_AT, now());
        await this.resetLastSync(); LOG("spaces: full repull");
      }
      return sync.call(this);
    };
  };
  Services.obs.addObserver(() => { try {
    guardSpaces(weave().Service.engineManager.get("spaces"));
  } catch (e) { LOG("spaces guard " + e); } }, "weave:service:ready");
  const syncOnOpen = win => { try {
    if (isWebapp(win) || browsers().filter(w => !isWebapp(w)).length > 1) return;
    const W = weave();
    if (W.Status.ready) W.Service.scheduler.scheduleNextSync(3000, { why: "zz-window" });
  } catch (e) { LOG("syncOnOpen " + e); } };
  // bin/glass-level writes the glass sheets into chrome/ on every level change, bin/dms-design the menu's sizes;
  // userChrome/userContent @import them, but Zen reads those once. Here: a stat per file twice a second, and on a change
  // the sheet is registered again for every window, tab and content process. No restart, no extension permission.
  // Doubled :root = one more step of specificity than the @imported copy, which is stale from the first change on.
  const glassLive = () => {
    const sss = Cc["@mozilla.org/content/style-sheet-service;1"].getService(Ci.nsIStyleSheetService);
    const sheets = ["yotland-glass.css", "yotland-page-glass.css", "yotland-menu.css"].map(name => {
      const file = Services.dirsvc.get("UChrm", Ci.nsIFile); file.append(name);
      return { file, at: 0, uri: null };
    });
    const timer = Cc["@mozilla.org/timer;1"].createInstance(Ci.nsITimer);
    let calm = 0; // ticks without a change. While the slider moves: every 50 ms, so pages glide with the terminal; else twice a second
    const pace = () => { const d = calm < 40 ? 50 : 500; if (timer.delay !== d) timer.delay = d; };
    const tick = () => { calm++; sheets.forEach(s => { try {
      const at = s.file.exists() ? s.file.lastModifiedTime : 0;
      if (!at || at === s.at) return;
      s.at = at; calm = 0;
      const css = Cu.readUTF8File(s.file).replaceAll(":root", ":root:root");
      const uri = Services.io.newURI("data:text/css;charset=utf-8," + encodeURIComponent(css));
      if (s.uri?.spec === uri.spec) return;
      sss.loadAndRegisterSheet(uri, sss.USER_SHEET); // new one first: no frame without either
      if (s.uri && sss.sheetRegistered(s.uri, sss.USER_SHEET)) sss.unregisterSheet(s.uri, sss.USER_SHEET);
      s.uri = uri;
    } catch (e) { LOG("glassLive " + e); } }); pace(); };
    timer.initWithCallback(tick, 500, Ci.nsITimer.TYPE_REPEATING_SLACK);
    Services.obs.addObserver(() => timer, "zz-glass-hold"); // the observer list holds it: a const nobody reads is collected, and pages then follow the slider once and no more
    return timer;
  };
  const glassTimer = glassLive(); // eslint-disable-line no-unused-vars -- held: a collected timer stops
  // Bars: top bar (reload/url/extensions) and tab sidebar hide independently.
  // Panel scheme: Ctrl+[ left panel (tabs, alias F4), Ctrl+] right panel (none in Zen yet), Ctrl+U top bar,
  // Ctrl+\ all (any shown → hide all, else show all). Built on compact mode: on iff anything hidden,
  // zen.view.compact.hide-{toolbar,tabbar} pick which (Zen's CSS reads both prefs live). Hover an edge = peek.
  // Zen's own <key>s for these (compact toggle on accel+U via customKeys, sidebar expand on F4) and Firefox's
  // View Source (accel+U; zen-keys' disable was lost in the 1.24 migration) are removed so only ours fire.
  // Sidebar width: drag the edge. Zen clamps at 152px; SIDEBAR_MIN lets it go down to one square per tab.
  const SIDEBAR_MIN = 56;
  const CM = "zen.view.compact.";
  const bars = win => { const on = win.gZenCompactModeManager.preference;
    return { top: on && Services.prefs.getBoolPref(CM + "hide-toolbar"), side: on && Services.prefs.getBoolPref(CM + "hide-tabbar") }; };
  const setBars = (win, { top, side }) => {
    const m = win.gZenCompactModeManager, on = top || side;
    if (on) { Services.prefs.setBoolPref(CM + "hide-toolbar", top); Services.prefs.setBoolPref(CM + "hide-tabbar", side); }
    if (m.preference !== on) m.preference = on; else m._dispatchLayoutUpdate();
  };
  const toggleBar = (win, k) => { const b = bars(win); setBars(win, { ...b, [k]: !b[k] }); };
  const toggleAll = win => { const b = bars(win), hide = !(b.top && b.side); setBars(win, { top: hide, side: hide }); };
  // Where the tabs are: left, right, top, bottom. Three prefs, so it lasts: zz.tabs-top = a row, not a column;
  // zz.tabs-bottom = that row under the page; Zen's own right-side. <html zz-tabs="top|bottom"> while the row shows (userChrome.css): the top bar
  // may be hidden (Ctrl+U), but with the tabs hidden (Ctrl+[) Zen's own peeking column takes over.
  const ROW = "zz.tabs-top", LOW = "zz.tabs-bottom", RIGHT = "zen.tabs.vertical.right-side";
  const flag = (p, v) => v === undefined ? Services.prefs.getBoolPref(p, false) : Services.prefs.setBoolPref(p, v);
  const PLACES = { left: [0, 0, 0], right: [0, 0, 1], top: [1, 0], bottom: [1, 1] }; // row, low, right (a row leaves the side as it was)
  const place = () => flag(ROW) ? (flag(LOW) ? "bottom" : "top") : flag(RIGHT) ? "right" : "left";
  const showTabs = win => { const b = bars(win); if (b.side) setBars(win, { ...b, side: false }); };
  const setPlace = (win, to) => { [ROW, LOW, RIGHT].forEach((p, i) => PLACES[to][i] !== undefined && flag(p, !!PLACES[to][i])); showTabs(win); };
  const follow = (win, prefs, marks, draw) => { // draw now, and whenever one of these prefs or attributes of <html> changes
    new win.MutationObserver(draw).observe(win.document.documentElement, { attributes: true, attributeFilter: marks });
    prefs.forEach(p => Services.prefs.addObserver(p, draw));
    win.addEventListener("unload", () => prefs.forEach(p => Services.prefs.removeObserver(p, draw)), { once: true });
    draw();
  };
  const placeTabs = win => {
    const root = win.document.documentElement;
    const draw = () => flag(ROW) && !bars(win).side ? root.setAttribute("zz-tabs", place()) : root.removeAttribute("zz-tabs");
    follow(win, [ROW, LOW, CM + "hide-tabbar"], ["zen-compact-mode"], draw);
    // a row, closing with the pointer: widths stay until the pointer leaves the line, so the next x comes under it. The last one closed: the
    // others grow to its right edge, same reason
    const box = win.gNavToolbox, tabs = win.gBrowser.tabContainer, free = () => ["--zz-held", "--zz-open"].forEach(v => box.style.removeProperty(v));
    box.addEventListener("mouseleave", free); tabs.addEventListener("TabOpen", free);
    tabs.addEventListener("TabSelect", ({ target: t }) => root.hasAttribute("zz-tabs") && t.scrollIntoView({ inline: "nearest", block: "nearest" })); // very many: the row scrolls
    tabs.addEventListener("TabClose", ({ target: t }) => {
      if (!root.hasAttribute("zz-tabs") || t.pinned || !box.matches(":hover")) return;
      const all = [...t.parentNode.querySelectorAll(".tabbrowser-tab:not([zen-empty-tab])")].filter(x => x === t || !x.closing), n = all.length, at = x => x.getBoundingClientRect();
      const fill = at(t).right - at(all[0]).left, OPEN = 110; // the open tab is never narrower (userChrome.css)
      const last = n > 2 && all.at(-1) === t, even = fill / (n - 1);
      const held = (last ? (even >= OPEN ? even : (fill - OPEN) / (n - 2)) : at(all.find(x => !x.selected) ?? t).width) + "px";
      box.style.setProperty("--zz-held", held);
      if (all.findIndex(x => x.selected) > all.indexOf(t)) box.style.setProperty("--zz-open", held); // the open tab will come under the pointer: as wide as the others till then
    });
  };
  // No dots: a click on the space's name drops a small menu over the tabs: every space, the open one marked, its tabs counted, and "New space". A
  // real menu: arrows, Esc and a click elsewhere are Firefox's, and it opens upwards where there is no room below. Folding the pinned tabs,
  // Zen's own use of that click, is in the right-click menu
  const spaces = win => {
    const doc = win.document, W = win.gZenWorkspaces, make = (tag, id) => Object.assign(doc.createXULElement(tag), { id });
    const NAME = ".zen-current-workspace-indicator, #zen-workspaces-button > [active]"; // over the column | in the row
    const menu = make("menupopup", "zz-spaces"); menu.setAttribute("consumeoutsideclicks", "true"); doc.getElementById("mainPopupSet").append(menu); // a click on the name while open: only shut
    const item = (label, end, go, mark) => { const i = make("menuitem", ""); i.setAttribute("label", label); i.setAttribute("acceltext", end); if (mark) i.setAttribute(mark, ""); i.addEventListener("command", go); return i; };
    const count = id => [...W.allStoredTabs].filter(t => t.getAttribute("zen-workspace-id") === id && !t.closing && !t.hasAttribute("zen-empty-tab") && !t.hasAttribute("zen-essential")).length;
    win.gNavToolbox.addEventListener("click", e => { // before Zen, for which a click on the name folds the pinned tabs away
      const at = !e.button && !e.target.closest("input") && e.target.closest(NAME);
      if (!at) return;
      e.stopPropagation(); e.preventDefault();
      if (menu.state === "open") return void menu.hidePopup();
      menu.replaceChildren(...W.getWorkspaces().map(s => s.uuid === W.activeWorkspace ? item(s.name, count(s.uuid), () => {}, "zz-here") : item(s.name, count(s.uuid), () => W.changeWorkspaceWithID(s.uuid))),
        item("New space", "+", () => doc.getElementById("cmd_zenOpenWorkspaceCreation").doCommand(), "zz-add"));
      const name = at.querySelector(".zen-current-workspace-indicator-name"); // the column's line is as wide as the column: the menu would hang on its far end
      const px = n => parseInt(win.getComputedStyle(doc.documentElement).getPropertyValue(n)) || 0, inside = 9 + (px("--zz-menu-edge") || 4) + (px("--zz-menu-pad") || 8); // shadow and edge, then the row's own air: words under the name
      menu.openPopup(name ?? at, "after_start", name ? -inside : 8 - inside, name ? 10 : place() === "bottom" ? -4 : 4);
    }, true);
    doc.getElementById("zen-workspaces-button")?.addEventListener("mousedown", e => e.stopPropagation(), true); // Zen drags these to sort them
    const more = doc.getElementById("zenWorkspaceMoreActions"), fold = make("menuitem", "zz-fold-pinned"); // the fold, right click on the name
    fold.addEventListener("command", () => W.activeWorkspaceElement.collapsiblePins.toggle()); more?.append(fold);
    more?.addEventListener("popupshowing", e => { if (e.target !== more) return; const here = W.activeWorkspaceElement;
      fold.hidden = !here?.hasPinnedTabs || !more.triggerNode?.closest(NAME);
      fold.setAttribute("label", here?.collapsiblePins?.collapsed ? "Show pinned tabs" : "Fold pinned tabs"); });
  };
  // Back and forward stand with the space's name wherever the tabs are: in a row between it and the first tab, in a
  // column at the end of its line. Then the top bar has none (<html zz-arrows="row|column">, userChrome.css). Column too thin, or hidden while the top
  // bar shows: the top bar has them. Reload is the top bar's; only with that bar hidden does it join them in the column. Our own three (a button can't
  // be in two places), with Firefox's commands and icons: faint when there is nowhere to go; middle click = in a new tab; right click or a long press = the history
  const ARROWS = [["back", "Browser:BackOrBackDuplicate", "Back"], ["forward", "Browser:ForwardOrForwardDuplicate", "Forward"], ["reload", "Browser:Reload", "Reload"]];
  const HOLD_MS = 500; // as Firefox's own
  const history = (win, b) => {
    const menu = win.document.getElementById("backForwardMenu");
    let timer = 0, held = false;
    const off = () => win.clearTimeout(timer);
    b.setAttribute("context", menu.id);
    b.addEventListener("mousedown", e => { off(); held = false; if (!e.button) timer = win.setTimeout(() => { held = true; menu.openPopup(b, "after_start"); }, HOLD_MS); });
    ["mouseup", "mouseleave"].forEach(k => b.addEventListener(k, off));
    b.addEventListener("click", e => { if (!e.button && held) { e.preventDefault(); e.stopPropagation(); } held = false; }, true); // the letting go is no click
    b.addEventListener("auxclick", e => win.checkForMiddleClick(b, e));
  };
  const arrows = win => {
    const doc = win.document, root = doc.documentElement, box = Object.assign(doc.createXULElement("hbox"), { id: "zz-nav" });
    box.append(...ARROWS.map(([id, command, tip]) => {
      const b = Object.assign(doc.createXULElement("toolbarbutton"), { id: "zz-" + id, className: "toolbarbutton-1" });
      b.setAttribute("command", command); b.setAttribute("tooltiptext", tip); if (id !== "reload") history(win, b);
      b.style.listStyleImage = win.getComputedStyle(doc.getElementById(id + "-button")).listStyleImage;
      return b;
    }));
    doc.getElementById("zen-sidebar-foot-buttons").after(box);
    let thin = false;
    const draw = () => { const b = bars(win), at = root.hasAttribute("zz-tabs") ? "row" : !thin && (b.top || !b.side) ? "column" : "";
      if (at !== (root.getAttribute("zz-arrows") ?? "")) at ? root.setAttribute("zz-arrows", at) : root.removeAttribute("zz-arrows"); };
    follow(win, [CM + "hide-toolbar", CM + "hide-tabbar"], ["zz-tabs", "zen-compact-mode"], draw);
    new win.ResizeObserver(([e]) => { thin = e.contentRect.width < 170; draw(); }).observe(win.gNavToolbox);
  };
  // plus: + at the end of the row, a new tab like Ctrl+T (in a column New Tab is the first line)
  const plus = win => {
    const b = Object.assign(win.document.createXULElement("toolbarbutton"), { id: "zz-new", className: "toolbarbutton-1" });
    b.setAttribute("command", "cmd_newNavigatorTab"); b.setAttribute("tooltiptext", "New tab"); b.style.listStyleImage = "url(chrome://browser/skin/zen-icons/plus.svg)";
    win.document.getElementById("zen-sidebar-foot-buttons").after(b);
  };
  // The extensions stand in the top bar as icons, as in any Firefox; its own toolbar takes out those that do not fit. The three dots at the far
  // right hold the rest: extensions without an icon in the bar, then Zen's own menu (they take the place of its button). A click drops a list, looks as the spaces' menu:
  // icon, name, the badge (a blocker's number) at the right. A line opens the extension's own panel under the dots, or does what its button does. With the bar away
  // (tabs in a row) there are none.
  const dots = win => {
    const doc = win.document, CUI = win.CustomizableUI;
    const { ExtensionParent: { apiManager, IconDetails } } = ChromeUtils.importESModule("resource://gre/modules/ExtensionParent.sys.mjs");
    const menu = Object.assign(doc.createXULElement("menupopup"), { id: "zz-exts" }); menu.setAttribute("consumeoutsideclicks", "true"); doc.getElementById("mainPopupSet").append(menu);
    const item = (label, go, { icon, end = "", off } = {}) => { const i = doc.createXULElement("menuitem"); i.className = "menuitem-iconic"; i.setAttribute("label", label); i.setAttribute("acceltext", end);
      if (icon) i.setAttribute("image", icon); else i.setAttribute("zz-add", ""); if (off) i.setAttribute("disabled", "true"); i.addEventListener("command", go); return i; };
    const inBar = a => { const e = CUI.getWidget(a.id)?.forWindow(win)?.node; return !!e?.closest("#nav-bar") && !e.closest("panel") && e.getBoundingClientRect().width > 0; };
    const list = at => {
      const tab = win.gBrowser.selectedTab, order = [CUI.AREA_NAVBAR, CUI.AREA_ADDONS].flatMap(a => CUI.getWidgetIdsInArea(a)), rank = a => (order.indexOf(a.id) + 1) || order.length + 1;
      const dark = win.matchMedia("(prefers-color-scheme: dark)").matches;
      return win.gUnifiedExtensions.getActivePolicies().map(p => [p, apiManager.global.browserActionFor(p.extension)]).filter(([, a]) => a && !inBar(a)).sort(([, a], [, b]) => rank(a) - rank(b)).map(([p, a]) => {
        const get = k => a.action.getProperty(tab, k), { icon } = IconDetails.getPreferredIcon(get("icon"), p.extension, 16 * win.devicePixelRatio);
        return item(p.name, () => win.PanelUI.showSubView(a.viewId, at), { icon: icon?.default ? icon[dark ? "dark" : "light"] : icon, end: get("badgeText") ?? "", off: !get("enabled") });
      });
    };
    const b = Object.assign(doc.createXULElement("toolbarbutton"), { id: "zz-dots", className: "toolbarbutton-1" });
    b.setAttribute("tooltiptext", "More"); b.style.listStyleImage = "url(chrome://browser/skin/zen-icons/menu.svg)";
    b.addEventListener("command", () => {
      menu.replaceChildren(...list(b), item("Manage extensions", () => win.BrowserAddonUI.openAddonsMgr("addons://list/extension")), item("Zen’s menu", async () => { await win.PanelUI.ensureReady(); win.PanelMultiView.openPopup(win.PanelUI.panel, b, { position: "bottomright topright" }); }));
      menu.openPopup(b, "after_end", 0, 4);
    });
    doc.getElementById("PanelUI-button").after(b);
  };
  const plain = e => !e.shiftKey && !e.altKey && !e.metaKey;
  const BAR_KEYS = [
    [e => e.ctrlKey && plain(e) && e.code === "KeyU", w => toggleBar(w, "top")],
    [e => e.ctrlKey && plain(e) && e.code === "BracketLeft", w => toggleBar(w, "side")],
    [e => !e.ctrlKey && plain(e) && e.key === "F4", w => toggleBar(w, "side")],
    [e => e.ctrlKey && plain(e) && e.code === "Backslash", toggleAll],
    // Ctrl+Shift+\ = tabs in a row (top or bottom, as last chosen) ↔ at the side
    [e => e.ctrlKey && e.shiftKey && !e.altKey && !e.metaKey && e.code === "Backslash", w => { flag(ROW, !flag(ROW)); showTabs(w); }],
    // Ctrl+Space = command bar: Zen's urlbar palette, same as Ctrl+L
    [e => e.ctrlKey && plain(e) && e.code === "Space", w => w.document.getElementById("Browser:OpenLocation").doCommand()],
  ];
  const barKeys = win => {
    ["key_viewSource", "zen-compact-mode-toggle", "zen-toggle-sidebar"].forEach(id => win.document.getElementById(id)?.remove());
    win.zzBars = { get: () => bars(win), set: b => setBars(win, b), toggle: k => toggleBar(win, k) };
    // top bar: no hover peek (Ctrl+U, or Ctrl+L / Ctrl+T focusing the urlbar, still show it); sidebar keeps its peek
    const cm = win.gZenCompactModeManager, setExpand = cm._setElementExpandAttribute;
    cm._setElementExpandAttribute = function (el, value, attr = "zen-has-hover") {
      if (value && attr === "zen-has-hover" && el?.id === "zen-appcontent-navbar-wrapper") return;
      return setExpand.call(this, el, value, attr);
    };
    placeTabs(win); spaces(win); arrows(win); plus(win); dots(win);
    const vt = win.gZenVerticalTabsManager;
    vt.getSidebarMinWidth = () => SIDEBAR_MIN; vt._updateMaxWidth();
    if (Services.prefs.getBoolPref("zz.layout.bars-pending", false)) win.setTimeout(() => { try {
      setBars(win, { top: true, side: false }); Services.prefs.setBoolPref("zz.layout.bars-pending", false);
    } catch (err) { LOG("bars-pending " + err); } }, 2500);
    // Alt+J / Alt+K = down / up the command bar's result list (plain j/k type); only while the list is open
    win.addEventListener("keydown", e => {
      const d = e.altKey && !e.ctrlKey && !e.shiftKey && !e.metaKey && { KeyJ: 1, KeyK: -1 }[e.code];
      if (!d || !win.gURLBar.view.isOpen) return;
      e.preventDefault(); e.stopImmediatePropagation();
      try { win.gURLBar.view.selectBy(1, { reverse: d < 0 }); } catch (err) { LOG("listNav " + err); }
    }, true);
    win.addEventListener("keydown", e => {
      const hit = BAR_KEYS.find(([m]) => m(e));
      if (!hit) return;
      e.preventDefault(); e.stopImmediatePropagation();
      try { hit[1](win); } catch (err) { LOG("bars " + err); }
    }, true);
  };
  // Ctrl+Tab, Ctrl+Shift+Tab (and Alt+H/K, Alt+J/L): the tabs that stand in the bar, in its order, a picture of the chosen one beside them.
  // It goes there when the key is let go; Esc = stay. Here in the window and not in an add-on: a page tells
  // an add-on about the key only while it has the keyboard, so from the address bar or a Firefox page it hung for 4 s, and add-ons see the tabs of every space.
  const SHOW_MS = 90, PIC_W = 420; // a quick tap goes without a panel
  const inBar = win => { const W = win.gZenWorkspaces, row = win.document.documentElement.hasAttribute("zz-tabs");
    return win.gBrowser.visibleTabs.filter(t => t.selected || !t.closing && !t.hidden && !t.hasAttribute("zen-empty-tab") && !t.hasAttribute("zen-glance-tab")
      && (t.hasAttribute("zen-essential") ? !row : t.getAttribute("zen-workspace-id") === W.activeWorkspace)
      && !(t.pinned && !t.hasAttribute("zen-essential") && W.activeWorkspaceElement?.collapsiblePins?.collapsed)
      && (t.hasAttribute("folder-active") || !t.parentElement?.closest("zen-folder[collapsed], tab-group[collapsed]"))); };
  const switcher = win => {
    const doc = win.document, el = (cls, ...kids) => { const n = doc.createElement("div"); n.className = cls; n.append(...kids); return n; };
    const pics = new WeakMap(); // tab → its last picture
    let on = null; // { tabs, at, mod, box, rows, pic, timer }
    const close = () => { win.clearTimeout(on?.timer); on?.box?.remove(); on = null; };
    const go = () => { const t = on?.tabs[on.at]; close(); if (t?.isConnected && !t.closing) win.gBrowser.selectedTab = t; };
    const picture = async t => { try {
      const g = t.linkedPanel && t.linkedBrowser.browsingContext?.currentWindowGlobal; if (!g) return; // asleep: its icon
      const map = await g.drawSnapshot(null, PIC_W * win.devicePixelRatio / Math.max(1, win.gBrowser.selectedBrowser.clientWidth), win.getComputedStyle(on.pic).outlineColor);
      const c = doc.createElement("canvas"); c.width = map.width; c.height = map.height; c.getContext("2d").drawImage(map, 0, 0); map.close();
      pics.set(t, c); if (on?.tabs[on.at] === t) on.pic?.replaceChildren(c);
    } catch (err) { if (!/Abort|discard/i.test(err)) LOG("switcher " + err); } };
    const draw = () => {
      const t = on.tabs[on.at];
      if (!on.box) {
        on.rows = on.tabs.map((x, i) => { const img = doc.createElement("img"); img.src = x.getAttribute("image") || "chrome://global/skin/icons/defaultFavicon.svg";
          const r = el("zz-row", img, el("zz-name", x.label)); r.addEventListener("mousedown", e => { e.preventDefault(); if (on) { on.at = i; go(); } }); return r; });
        on.pic = el("zz-pic"); on.box = el("", on.pic, el("zz-list", ...on.rows)); on.box.id = "zz-switch"; doc.documentElement.append(on.box);
      }
      on.rows.forEach((r, i) => r.toggleAttribute("zz-on", i === on.at)); on.rows[on.at].scrollIntoView({ block: "nearest" });
      const icon = doc.createElement("img"); icon.src = t.getAttribute("image") || "chrome://global/skin/icons/defaultFavicon.svg";
      on.pic.replaceChildren(pics.get(t) ?? icon); picture(t);
    };
    const step = (by, mod) => {
      if (!on) {
        const tabs = inBar(win), at = tabs.indexOf(win.gBrowser.selectedTab); if (tabs.length < 2) return;
        on = { tabs, at: Math.max(0, at), mod, timer: win.setTimeout(() => on && draw(), SHOW_MS) };
      }
      on.at = (on.at + by + on.tabs.length) % on.tabs.length;
      if (on.box) draw();
    };
    const which = e => e.metaKey ? 0 : e.ctrlKey && !e.altKey && ["Tab", "F9"].includes(e.key) ? (e.shiftKey ? -1 : 1)
      : e.altKey && !e.ctrlKey && !e.shiftKey && !win.gURLBar.view.isOpen ? ({ KeyH: -1, KeyK: -1, KeyL: 1, KeyJ: 1 })[e.code] ?? 0 : 0;
    const held = e => on.mod === "Alt" ? e.altKey : e.ctrlKey, stop = e => { e.preventDefault(); e.stopImmediatePropagation(); };
    win.addEventListener("keydown", e => { try {
      const by = which(e);
      if (by) { stop(e); return step(by, e.altKey ? "Alt" : "Control"); }
      if (on && e.key === "Escape") { stop(e); return close(); }
      if (on && !held(e) && e.key !== on.mod) go(); // the letting go was missed
    } catch (err) { close(); LOG("switcher " + err); } }, true);
    win.addEventListener("keyup", e => { if (on && (e.key === on.mod || !held(e))) { stop(e); go(); } }, true);
    win.addEventListener("mousemove", e => on && !held(e) && go(), true);
    win.addEventListener("deactivate", () => on && go());
    win.gBrowser.tabContainer.addEventListener("TabClose", ({ target: t }) => on?.tabs.includes(t) && close());
    win.zzSwitch = () => on && { tabs: on.tabs.map(t => t.label), at: on.at, shown: !!on.box }; // tests
  };
  // yy = copy this tab's address, everywhere. The Vimium extension does that too, but not on sites it is switched off for, nor on Firefox's own
  // pages, nor while a side tab has the keyboard. Here: y twice with no text field in use (the window's IME state knows, also for a field inside
  // the page). The keys still reach the page. If Vimium's own notice is there and the address is on the clipboard, it did the copying: one
  // notice, not two. C-S-c (Zen) copies too, also from inside a text field.
  const YY_MS = 600, VIMIUM_DONE_MS = 450;
  const yank = win => {
    let last = 0;
    const url = () => win.gBrowser.currentURI.displaySpec;
    const typing = () => win.gURLBar.focused || win.windowUtils.IMEStatus !== Ci.nsIDOMWindowUtils.IME_STATUS_DISABLED;
    const held = () => { try { const t = Cc["@mozilla.org/widget/transferable;1"].createInstance(Ci.nsITransferable), o = {}; t.init(null); t.addDataFlavor("text/plain");
      Services.clipboard.getData(t, Services.clipboard.kGlobalClipboard); t.getTransferData("text/plain", o); return o.value.QueryInterface(Ci.nsISupportsString).data; } catch { return null; } };
    const vimium = () => win.document.activeElement === win.gBrowser.selectedBrowser && held() === win.gBrowser.currentURI.spec
      && win.gBrowser.selectedBrowser.browsingContext.getAllBrowsingContextsInSubtree().some(c => /^moz-extension:.*\/pages\/hud_page\.html/.test(c.currentWindowGlobal?.documentURI.spec ?? ""));
    win.addEventListener("keydown", e => { try {
      if (e.key !== "y" || e.ctrlKey || e.altKey || e.metaKey || e.repeat || typing()) return void (last = 0);
      const twice = e.timeStamp - last < YY_MS;
      last = twice ? 0 : e.timeStamp;
      if (!twice || !/^(https?|file|ftp):/.test(url())) return;
      const was = url();
      win.setTimeout(() => { if (!vimium() && url() === was) win.document.getElementById("cmd_zenCopyCurrentURL").doCommand(); }, VIMIUM_DONE_MS);
    } catch (err) { LOG("yank " + err); } }, true);
  };
  // Command bar (C-l, C-Space) finds open tabs in every space and window, by title, address or space name, straight
  // under the line for what was typed; Enter there goes to the tab. Nothing typed = the tabs used last. "% " first = tabs only. Zen's own search knows the space you are in, by title.
  const TAB_ROWS = 6;
  const tabRows = (words, here) => {
    const at = (text, w) => { const i = text.indexOf(w); return i < 0 ? 0 : i === 0 || /[^\p{L}\p{N}]/u.test(text[i - 1]) ? 2 : 1; };
    return [...Services.wm.getEnumerator("navigator:browser")].filter(w => w.gBrowserInit?.delayedStartupFinished && !isWebapp(w) && !w.PrivateBrowsingUtils.isWindowPrivate(w)).flatMap(w => {
      const spaces = w.gZenWorkspaces, names = new Map((spaces?.getWorkspaces?.() ?? []).map(s => [s.uuid, s.name]));
      return [...(spaces?.allStoredTabs ?? w.gBrowser.tabs)].filter(t => t !== here && !t.closing && !t.hasAttribute("zen-empty-tab")).map(tab => {
        const url = tab.linkedBrowser?.currentURI?.spec ?? "", title = tab.zenStaticLabel || tab.label || url, id = tab.getAttribute("zen-workspace-id");
        const space = id && id !== here?.getAttribute("zen-workspace-id") ? names.get(id) ?? "" : "";
        const parts = [title.toLowerCase(), url.replace(/^\w+:\/+(www\.)?/, "").toLowerCase(), (names.get(id) ?? "").toLowerCase()];
        const scores = words.map(x => 3 * at(parts[0], x) || 2 * at(parts[1], x) || at(parts[2], x));
        return { tab, url, title, space, score: scores.every(Boolean) ? scores.reduce((a, b) => a + b, 1) : 0 };
      });
    }).filter(r => r.score && !isBlank(r.url) && r.url !== "about:blank").sort((a, b) => b.score - a.score || b.tab.lastAccessed - a.tab.lastAccessed)
      .filter((r, i, all) => all.findIndex(x => x.url === r.url) === i);
  };
  let tabSearchOn = false;
  const tabSearch = () => { if (tabSearchOn) return; tabSearchOn = true; try {
    const { UrlbarProvider, UrlbarUtils } = ChromeUtils.importESModule("moz-src:///browser/components/urlbar/UrlbarUtils.sys.mjs");
    const { ProvidersManager } = ChromeUtils.importESModule("moz-src:///browser/components/urlbar/UrlbarProvidersManager.sys.mjs");
    const { UrlbarShared: S } = ChromeUtils.importESModule("chrome://browser/content/urlbar/UrlbarShared.mjs");
    const { UrlbarResult } = ChromeUtils.importESModule("chrome://browser/content/urlbar/UrlbarResult.mjs");
    const hereTab = () => Services.wm.getMostRecentWindow("navigator:browser")?.gBrowser?.selectedTab;
    const words = q => q.tokens.map(t => t.lowerCaseValue).filter(w => w !== "%");
    // group OMNIBOX = the slot right after the typed line: filled before history, so a tab is never dropped as history's double. Zen's actions
    // are then pushed in above it ("tomato" → "Toggle Compact Mode") → open tabs go back up, all else keeps its order
    const manager = ProvidersManager.getInstanceForSap("urlbar"), muxer = manager.muxers.get("UnifiedComplete"), sort = muxer.sort;
    muxer.sort = function (q, ...rest) {
      const done = sort.call(this, q, ...rest), all = q.results, tab = r => !r.heuristic && r.type === S.RESULT_TYPE.TAB_SWITCH;
      const move = r => r.providerName === "YotlandTabPlace", about = words(q).some(w => "tabs".startsWith(w)); // "tab…" = about tabs: those first
      const rank = r => r.heuristic ? 0 : move(r) ? (about ? 1 : 3) : tab(r) ? 2 : 4;
      if (all?.some(r => tab(r) || move(r))) q.results = [0, 1, 2, 3, 4].flatMap(n => all.filter(r => rank(r) === n));
      return done;
    };
    manager.registerProvider(new class extends UrlbarProvider {
      get name() { return "YotlandOpenTabs"; }
      get type() { return S.PROVIDER_TYPE.PROFILE; }
      async isActive(q) { return !q.isPrivate && q.sources.includes(S.RESULT_SOURCE.TABS) && (!q.searchMode || q.searchMode.source === S.RESULT_SOURCE.TABS); }
      // nothing typed: Firefox's "top sites" (priority 1) would have the list to itself
      getPriority(q) { return !words(q).length && !q.searchMode && tabRows([], hereTab()).length ? 2 : 0; }
      async startQuery(q, add) {
        const here = hereTab();
        tabRows(words(q), here).slice(0, q.searchMode ? q.maxResults : TAB_ROWS).forEach(r => add(this, new UrlbarResult({
          type: S.RESULT_TYPE.TAB_SWITCH, source: S.RESULT_SOURCE.TABS, group: S.RESULT_GROUP.OMNIBOX,
          payload: { url: r.url, title: r.space ? `${r.title}  ·  ${r.space}` : r.title, icon: S.getIconForUrl(r.url), userContext: UrlbarUtils.getUserContextData(r.tab.userContextId || 0), tabGroup: r.tab.group?.id ?? null },
          highlights: { url: S.HIGHLIGHT.TYPED, title: S.HIGHLIGHT.TYPED },
        })));
      }
    }());
    // "tab", "left", "side", "tabs bottom", ... → Tabs on the left / right / at the top / bottom. Zen's list has only "Toggle Tabs on Right" (gone:
    // it does nothing while the tabs are in a row), and its search can't find "top" inside a longer name. Rows are drawn by Zen's own code, so they match
    const { makeActionResult, actionViewUpdate, actionViewTemplate } = ChromeUtils.importESModule("resource:///modules/ZenUBActionsProvider.sys.mjs");
    const { globalActions } = ChromeUtils.importESModule("resource:///modules/ZenUBGlobalActions.sys.mjs");
    const zens = globalActions.find(a => a.command === "cmd_zenToggleTabsOnRight"); if (zens) zens.isAvailable = () => false;
    const icon = bar => "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" fill="none" stroke="#98989d" stroke-width="1.3"><rect x="1.65" y="2.65" width="12.7" height="10.7" rx="2.2"/><path d="${bar}"/></svg>`);
    const MOVES = [["left", "Tabs on the left", "M5.7 3v10", "side column"], ["right", "Tabs on the right", "M10.3 3v10", "side column"], ["top", "Tabs at the top", "M2 6h12", "row"], ["bottom", "Tabs at the bottom", "M2 10h12", "row"]]
      .map(([to, label, bar, more]) => ({ to, label, icon: icon(bar), keys: `${label} ${more} tabbar bar place position move`.toLowerCase().split(" ") }));
    manager.registerProvider(new class extends UrlbarProvider {
      get name() { return "YotlandTabPlace"; }
      get type() { return S.PROVIDER_TYPE.PROFILE; }
      async isActive(q) { return words(q).some(w => w.length > 2) && (!q.searchMode || q.searchMode.source === S.RESULT_SOURCE.ZEN_ACTIONS); }
      async startQuery(q, add) {
        const win = Services.wm.getMostRecentWindow("navigator:browser"), here = place();
        MOVES.filter(m => words(q).every(w => m.keys.some(k => k.startsWith(w)))).forEach((m, i) => add(this, makeActionResult(win, {
          label: m.label, icon: m.icon, command: w => setPlace(w, m.to), extraPayload: { shortcutContent: m.to === here ? "now" : "" } }, { query: q.searchString, suggestedIndex: 1 + i })));
      }
      getViewUpdate(r) { return actionViewUpdate(r); }
      getViewTemplate() { return actionViewTemplate(); }
      onEngagement(_q, _c, { result, element }) { const win = element.documentGlobal ?? element.ownerGlobal; win.gBrowser.selectedBrowser.focus(); result.payload.zenCommand(win); }
    }());
  } catch (e) { LOG("tabSearch " + e); } };
  // Extensions stand in the top bar for good, shown or hidden: nothing moves between bars. Until 2026-12-28 they stood under the tabs; brought back once, and once all the
  // others from Firefox's own panel too. One put elsewhere by hand stays there. Bitwarden, if you have it, is shown from the start.
  const extensions = win => { try {
    const CUI = win.CustomizableUI, once = (pref, ids) => { if (Services.prefs.getBoolPref(pref, false) || !ids.length) return; ids.forEach(id => CUI.addWidgetToArea(id, CUI.AREA_NAVBAR)); Services.prefs.setBoolPref(pref, true); };
    const BITWARDEN = "_446900e4-71c2-419f-a6a7-df9c091e268b_-browser-action";
    once("zz.pin.bitwarden", CUI.getPlacementOfWidget(BITWARDEN) ? [BITWARDEN] : []);
    once("zz.ext.top", CUI.getWidgetIdsInArea("zen-sidebar-foot-buttons").filter(id => id.endsWith("-browser-action")));
    once("zz.ext.all", CUI.getWidgetIdsInArea(CUI.AREA_ADDONS).filter(id => id.endsWith("-browser-action")));
  } catch (err) { LOG("extensions " + err); } };
  Services.obs.addObserver(win => {
    hook(win);
    if (isWebapp(win)) return webapp(win);
    twins(win); barKeys(win); switcher(win); yank(win); tabSearch(); homeWindow(win); syncOnOpen(win);
    win.setTimeout(() => { extensions(win); linkRoute(win); }, 3000);
  }, "browser-delayed-startup-finished");
} catch (e) { Services.prefs.setStringPref("zz.autoconfig.log", "ERR " + e); }
