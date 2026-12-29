// New tab: a quote, your folders open under it, as lines or as pictures → all bookmarks (#all, #all/<folder>, #all/#<tag>). Data: data.js (machine.js writes it), quotes.js (window.QUOTES, if you make one).
// Pin = the bookmark tag "home". Changes go to the browser over one event; no answer (a plain web page) → read only, or
// HOME.demo = a copy to play with, nothing kept.
const PIN = "home", VIEWS = ["table", "list", "cards"], STEP = 200;
const app = document.getElementById("app"), root = document.documentElement;
const $ = (s, el = app) => el.querySelector(s), $$ = (s, el = app) => [...el.querySelectorAll(s)];
const esc = s => String(s).replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
const store = { get: k => { try { return localStorage.getItem(k); } catch { return null; } }, set: (k, v) => { try { localStorage.setItem(k, v); } catch { /* private */ } } };
const say = t => { document.getElementById("say").textContent = t; };

// ── data
const load = () => { const h = window.HOME ?? { marks: [], icons: [] };
  return h.marks.map(m => { const site = host(m.url);
    return { ...m, site, title: m.title || site, tags: m.tags.filter(t => t.toLowerCase() !== PIN).sort((a, b) => a.localeCompare(b)),
      pin: m.tags.some(t => t.toLowerCase() === PIN), icon: h.icons?.[m.icon] ?? null }; }); };
const host = url => { try { return new URL(url).host.replace(/^www\./, ""); } catch { return url; } };
let marks = load(), live = false, can = !!window.HOME?.demo; // live: the browser answers. can: pin and tag
const S = { q: "", sort: null, view: VIEWS.includes(store.get("view")) ? store.get("view") : "table" };
const count = (list, key) => list.reduce((m, x) => { [key(x)].flat().forEach(k => m.set(k, (m.get(k) ?? 0) + 1)); return m; }, new Map());
const LOOSE = "Not in a folder";
const folderOf = m => m.folder || LOOSE;
const last = f => f.split(" / ").pop();
const words = q => q.toLowerCase().split(/\s+/).filter(Boolean);
const match = (m, q) => { const hay = [m.title, m.url, m.folder, ...m.tags].join(" ").toLowerCase(); // #tag = that tag, anything else = anywhere
  return words(q).every(w => w[0] === "#" && w[1] ? m.tags.some(t => t.toLowerCase().replaceAll(" ", "-").startsWith(w.slice(1))) : hay.includes(w)); };
const SORT = { title: (a, b) => a.title.localeCompare(b.title), site: (a, b) => a.site.localeCompare(b.site), added: (a, b) => b.added - a.added };
const place = () => { const [, all, at = ""] = decodeURIComponent(location.hash).match(/^#(all)(?:\/(.*))?$/) ?? []; return { all: !!all, at }; };
const hits = () => { const { at } = place();
  const l = marks.filter(m => (!at || (at[0] === "#" ? m.tags.includes(at.slice(1)) : folderOf(m) === at)) && match(m, S.q));
  return S.sort ? l.toSorted((a, b) => SORT[S.sort.by](a, b) * S.sort.dir) : l; };
const date = t => new Date(t).toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric" }).replace("Sept", "Sep");

// ── pieces
const SVG = { // Lucide (ISC)
  table: '<path d="M3 5h18M3 12h18M3 19h18"/>', list: '<path d="M4 6h6M14 6h6M4 12h6M14 12h6M4 18h6M14 18h6"/>',
  cards: '<rect width="7" height="7" x="3" y="3" rx="1"/><rect width="7" height="7" x="14" y="3" rx="1"/><rect width="7" height="7" x="14" y="14" rx="1"/><rect width="7" height="7" x="3" y="14" rx="1"/>',
  pin: '<path d="M12 17v5M9 10.76a2 2 0 0 1-1.11 1.79l-1.78.9A2 2 0 0 0 5 15.24V16a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-.76a2 2 0 0 0-1.11-1.79l-1.78-.9A2 2 0 0 1 15 10.76V7a1 1 0 0 1 1-1 2 2 0 0 0 0-4H8a2 2 0 0 0 0 4 1 1 0 0 1 1 1z"/>',
  plus: '<path d="M12 5v14M5 12h14"/>', cross: '<path d="M18 6 6 18M6 6l12 12"/>', pen: '<path d="M21.2 6.8a1 1 0 0 0-4-4L3.8 16.2a2 2 0 0 0-.5.8l-1.3 4.4a.5.5 0 0 0 .6.6l4.4-1.3a2 2 0 0 0 .8-.5z"/>',
  back: '<path d="m15 18-6-6 6-6"/>', fold: '<path d="m6 9 6 6 6-6"/>' };
const svg = n => `<svg viewBox="0 0 24 24" aria-hidden="true">${SVG[n]}</svg>`;
const letter = m => esc((m.site.match(/[\p{L}\p{N}]/u)?.[0] ?? "·").toUpperCase());
const hue = s => [...s].reduce((a, c) => (a * 31 + c.charCodeAt(0)) % 360, 7); // no icon: a letter, and a colour of its own under the pointer
const icon = m => m.icon ? `<img class="ic" src="${esc(m.icon)}" alt="" width="16" height="16">` : `<b class="ic" style="--h:${hue(m.site)}" aria-hidden="true">${letter(m)}</b>`;
const pinButton = m => can ? `<button class="pin" type="button" tabindex="-1" aria-pressed="${m.pin}" aria-label="Pin ${esc(m.title)} to home" title="Pin to home (p)">${svg("pin")}</button>` : m.pin ? `<i class="pin on">${svg("pin")}</i>` : "";
const tagCell = m => `<span class="tags">${m.tags.map(t => `<a href="#all/${encodeURIComponent("#" + t)}" tabindex="-1">${esc(t)}</a>`).join("")}${can ? `<button class="tag" type="button" tabindex="-1" aria-label="Edit tags of ${esc(m.title)}" title="Edit tags (t)">${m.tags.length ? "edit" : "add tag"}</button>` : ""}</span>`;
const link = (m, inner) => `<a class="go" href="${esc(m.url)}" title="${esc(m.title)}">${inner}</a>`;

// ── home
const FIRST = 6;
const base = () => window.HOME?.top;
const at2id = to => window.HOME?.folders?.find(f => f.to === to)?.id;
const nest = (list, at) => { // folders as they stand in the bookmarks, folders inside folders, empty ones too
  const all = [...(window.HOME?.folders ?? []).map(f => ({ folder: f.to })), ...list];
  const kids = [...new Set(all.filter(m => m.folder.startsWith(at ? at + " / " : "")).map(m => m.folder.slice(at ? at.length + 3 : 0).split(" / ")[0]).filter(Boolean))];
  return kids.map(k => { const to = at ? at + " / " + k : k; return { name: k, to, id: at2id(to), list: list.filter(m => m.folder === to), kids: nest(list, to) }; });
};
const groups = () => { // what is inside the folder "Home". None → up to 5 folders, the first few of each; fewer than 3 → what came last as well
  const pins = marks.filter(m => m.pin), top = pins.length ? [{ name: "Pinned", to: "", list: pins, kids: [] }] : [];
  const mine = base() ? nest(marks, base()) : [], loose = base() ? marks.filter(m => m.folder === base()) : [];
  if (mine.length || loose.length) return [...top, ...loose.length ? [{ name: last(base()), to: base(), id: at2id(base()), list: loose, kids: [] }] : [], ...mine];
  const own = [...count(marks.filter(m => m.folder), folderOf).keys()].filter(f => f !== "Mozilla Firefox").slice(0, 5).map(f => ({ name: last(f), to: f, list: marks.filter(m => m.folder === f).slice(0, FIRST), kids: [] }));
  const twin = (m, i, l) => l.findIndex(x => x.title === m.title && x.site === m.site) === i; // three versions of one page: the newest
  const rest = own.length >= 3 ? [] : marks.filter(m => !own.some(g => g.to === m.folder) && m.folder !== "Mozilla Firefox").sort(SORT.added).filter(twin).slice(0, 2 * FIRST);
  return [...top, ...own, ...rest.length ? [{ name: "Recent", to: "", list: rest, kids: [] }] : []];
};
const tall = g => 1.5 + g.list.length + (edit?.add === g.id && g.id ? 1 : 0) + g.kids.reduce((n, k) => n + tall(k), 0);
const room = () => Math.max(1, Math.floor((innerWidth / (parseFloat(getComputedStyle(app).getPropertyValue("--z")) || 1) - 36) / 258)); // columns of 230 and the 28 between that fit
const columns = g => { // one fewer than there are folders, 5 at most, and no more than fit: the two shortest neighbours share one
  const cols = g.map(x => [x]), sum = c => c.reduce((n, x) => n + tall(x), 0), most = Math.min(5, room(), g.length > 3 ? g.length - 1 : g.length);
  while (cols.length > most) { const i = cols.slice(1).map((c, k) => sum(cols[k]) + sum(c)).reduce((b, x, k, l) => x < l[b] ? k : b, 0); cols.splice(i, 2, [...cols[i], ...cols[i + 1]]); }
  return cols;
};
const quote = (() => { const l = window.QUOTES ?? []; if (!l.length) return null; // walks a shuffled day's set, so none comes twice in a row
  const n = (Number(store.get("quote") ?? Math.floor(Math.random() * l.length)) + 1) % l.length; store.set("quote", n); return l[n]; })();
let shut = new Set(JSON.parse(store.get("shut") ?? "[]")), pics = store.get("home") === "pictures";
const card = m => link(m, `<span class="pic">${m.pic ? `<img src="${esc(m.pic)}" alt="" loading="lazy">` : icon(m)}</span><span class="name">${m.pic ? icon(m) : ""}<span>${esc(m.title)}</span></span>`);
const flat = g => g.flatMap(x => [...x.list.length || x.id ? [{ ...x, kids: [] }] : [], ...flat(x.kids)]); // pictures: every folder with something in it, side by side while they fit
// changed right here: + on a folder = a new link, F2 or the pen = another name, Delete or the cross = off the page (kept in Other Bookmarks, Undo puts it back)
let edit = null; // { add: folder } | { name: link or folder } | { folder: true }
const field = (label, hint, value = "") => `<input class="edit" spellcheck="false" autocomplete="off" aria-label="${label}" placeholder="${hint}" value="${esc(value)}">`;
const tool = (what, id, label, key = "") => `<button type="button" class="tool" tabindex="-1" data-${what}="${id}" aria-label="${esc(label)}" title="${esc(label)}${key && ` (${key})`}">${svg({ add: "plus", name: "pen", off: "cross" }[what])}</button>`;
const line = m => edit?.name === m.id ? `<div class="ln">${icon(m)}${field("Name", "Name", m.title)}</div>`
  : `<div class="ln" data-id="${m.id}">${link(m, `${icon(m)}<span>${esc(m.title)}</span>`)}${live && base() ? tool("name", m.id, "Rename", "F2") + tool("off", m.id, "Take off the page", "Delete") : ""}</div>`;
const folder = g => { const on = live && g.id, shutOne = shut.has(g.to || g.name) && edit?.add !== g.id;
  return `<section style="--k:${Math.max(1, g.list.length)}"><h2>${on && edit?.name === g.id ? field("Name of the folder", "Name", g.name) : `<button type="button" data-fold="${esc(g.to || g.name)}" aria-expanded="${!shutOne}" title="Middle click: open all in tabs">${svg("fold")}${esc(g.name)}</button>${on ? tool("add", g.id, `Add a link to ${g.name}`, "a") + (g.to === base() ? "" : tool("name", g.id, "Rename", "F2") + tool("off", g.id, "Take off the page", "Delete")) : ""}`}</h2>
  <div class="in"><div class="${pics ? "cards" : "links"}">${g.list.map(m => pics ? card(m) : line(m)).join("")}</div>${on && edit?.add === g.id ? `<div class="ln">${field("Address of the new link", "Paste an address")}</div>` : ""}${g.kids.map(folder).join("")}</div></section>`; };
const drawHome = () => {
  app.className = "home";
  const old = $(".edit"), typed = old && old.dataset.for === JSON.stringify(edit) ? [old.value, old.selectionStart, old.selectionEnd] : null;
  const g = groups(), cols = pics ? [flat(g)] : columns(g);
  const by = quote && `${esc(quote.author)}, <cite>${esc(quote.title)}</cite>`;
  app.style.setProperty("--n", cols.length);
  app.innerHTML = `${quote ? `<figure class="quote"><blockquote>${esc(quote.text.replace(/^["“]|["”]$/g, ""))}</blockquote><figcaption>${/^https:\/\/read\.readwise\.io\//.test(quote.url ?? "") ? `<a href="${esc(quote.url)}" title="Open in Reader">${by}</a>` : by}</figcaption></figure>` : ""}
    <div class="below"><div class="views" role="group" aria-label="Show as">${[["list", "table", !pics], ["pictures", "cards", pics]].map(([n, i, on]) => `<button type="button" data-home="${n}" aria-pressed="${on}" aria-label="${n}" title="${n[0].toUpperCase() + n.slice(1)}">${svg(i)}</button>`).join("")}</div><div class="folders">${cols.map(c => `<div>${c.map(folder).join("")}</div>`).join("")}</div>
    <div class="ends"><a class="all" href="#all">All bookmarks<span>${marks.length}</span></a>${live && base() ? edit?.folder ? `<div class="ln">${field("Name of the new folder", "Name of the folder")}</div>` : `<button type="button" class="all" data-new>${svg("plus")}New folder</button>` : ""}</div></div>`;
  ink();
  const i = $(".edit"); if (!i) return;
  i.dataset.for = JSON.stringify(edit);
  if (typed) { i.value = typed[0]; i.focus({ preventScroll: true }); i.setSelectionRange(typed[1], typed[2]); } else { i.focus(); i.select(); }
};
const start = what => { edit = what; drawHome(); };
const stop = id => { edit = null; drawHome(); (id && ($(`[data-id="${id}"] a.go`) ?? $(`[data-add="${id}"]`)?.closest("h2").querySelector("[data-fold]")))?.focus({ preventScroll: true }); };
const address = t => { t = t.trim(); try { const u = new URL(/^[a-z][a-z\d+.-]*:\/\//i.test(t) ? t : "https://" + t); return !/\s/.test(t) && /^https?:$/.test(u.protocol) && (/[.]|^localhost$|^\[/.test(u.hostname)) ? u.href : null; } catch { return null; } };
let noteEnds = 0;
const note = (text, undo) => { say(text); const n = document.getElementById("note"); clearTimeout(noteEnds); // what happened, for a moment, and the way back
  n.replaceChildren(text, ...undo ? [Object.assign(document.createElement("button"), { type: "button", textContent: "Undo", onclick: () => { n.hidden = true; undo(); } })] : []); n.hidden = false; noteEnds = setTimeout(() => { n.hidden = true; }, undo ? 9000 : 3500); };
const save = async i => { // Enter
  const what = edit, v = i.value.trim();
  if (!v) return stop(what.name);
  if (what.add) {
    const url = address(v);
    if (!url) return note("That is not an address");
    const a = await tell({ do: "add", to: what.add, url });
    if (!a.ok) return note(a.why === "twin" ? `Already in ${last(a.at)}` : "Not saved");
    if ($(".edit") === i) i.value = ""; // the field stays, for the next one. Esc ends it
    return say("Added");
  }
  const a = await tell(what.folder ? { do: "folder", title: v } : { do: "name", id: what.name, title: v });
  if (!a.ok) return note(what.folder ? "There is one with that name" : "Not saved");
  edit = what.folder ? { add: a.id } : null; // a new folder asks for its first link
  return fresh(() => what.name && stop(what.name));
};
const off = async (id, name) => { const a = await tell({ do: "off", id }); if (a.ok) note(`${name} is off the page`, () => tell({ do: "back", id })); else note("Not changed"); };
app.addEventListener("keydown", e => { if (place().all) return;
  const i = e.target.matches(".edit") && e.target, el = e.target.closest?.("a.go, [data-fold]");
  if (i) { e.stopPropagation(); if (e.key === "Enter" && !e.isComposing) { e.preventDefault(); save(i); } else if (e.key === "Escape") { e.preventDefault(); stop(edit.name ?? edit.add); } return; }
  if (!live || !el || e.ctrlKey || e.altKey || e.metaKey) return;
  const t = { a: "add", F2: "name", Delete: "off" }[e.key], b = t && ((el.matches("a.go") && t !== "add" ? el.closest(".ln") : el.closest("section").querySelector("h2")) ?? el).querySelector(`[data-${t}]`);
  if (b) { e.preventDefault(); e.stopPropagation(); b.click(); }
});
app.addEventListener("auxclick", e => { // middle click on a folder's name: all its links, each in a tab behind this one
  const b = e.button === 1 && live && e.target.closest("[data-fold]");
  if (b) { e.preventDefault(); $$("a.go", b.closest("section")).map(markOf).filter(Boolean).forEach(m => tell({ do: "open", id: m.id, behind: true })); }
});
app.addEventListener("focusout", e => { if (!place().all && e.target.matches(".edit") && !e.target.value.trim() && document.hasFocus()) setTimeout(() => { if (edit && document.activeElement !== $(".edit") && !$(".edit")?.value.trim()) stop(); }); });

let fits = room(); // a narrower window: fewer columns, never a second row of them (that left uneven gaps)
addEventListener("resize", () => { if (fits !== (fits = room()) && app.className === "home" && !pics) drawHome(); });

// ── all bookmarks
const row = { // the link comes first in each: rows are found by it
  table: m => `<tr data-id="${m.id}"><td>${link(m, `${icon(m)}<span>${esc(m.title)}</span>`)}</td><td class="site">${esc(m.site)}</td><td class="tagc">${tagCell(m)}</td><td class="pinc">${pinButton(m)}</td><td class="num"><time datetime="${new Date(m.added).toISOString().slice(0, 10)}">${date(m.added)}</time></td></tr>`,
  list: m => `<li data-id="${m.id}">${link(m, `${icon(m)}<span>${esc(m.title)}</span><small>${esc(m.site)}</small>`)}${pinButton(m)}</li>`,
  cards: m => `<li data-id="${m.id}">${link(m, `<span class="pic">${m.pic ? `<img src="${esc(m.pic)}" alt="" loading="lazy">` : `${icon(m)}`}</span><span class="name">${m.pic ? icon(m) : ""}<span>${esc(m.title)}</span></span><small>${esc(m.site)}</small>`)}<div class="foot">${tagCell(m)}${pinButton(m)}</div></li>`,
};
const head = (by, name, cls = "") => { const on = S.sort?.by === by, up = by === "added" ? -1 : 1;
  return `<th scope="col" class="${cls}" ${on ? `aria-sort="${S.sort.dir * up > 0 ? "ascending" : "descending"}"` : ""}><button type="button" data-sort="${by}">${name}</button></th>`; };
const shell = { table: b => `<table><thead><tr>${head("title", "Title")}${head("site", "Site", "site")}<th scope="col" class="tagc">Tags</th><th class="pinc"><span class="unseen">Pinned</span></th>${head("added", "Added", "num")}</tr></thead><tbody>${b}</tbody></table>`,
  list: b => `<ul class="lines">${b}</ul>`, cards: b => `${marks.some(m => m.pic) ? "" : `<p class="none">Pictures come in while you are away from the computer.</p>`}<ul class="cards">${b}</ul>` };
let shown = [], drawn = 0;
const more = () => { const next = shown.slice(drawn, drawn + STEP); drawn += next.length;
  $("tbody, .lines, .cards")?.insertAdjacentHTML("beforeend", next.map(row[S.view]).join("")); ink(); };
const eye = new IntersectionObserver(e => { if (e.some(x => x.isIntersecting) && drawn < shown.length) more(); }, { rootMargin: "800px" });
const drawHits = () => {
  shown = hits(); drawn = 0; eye.disconnect(); $(".hits").scrollTop = 0;
  $(".hits").innerHTML = shown.length ? shell[S.view]("") : `<p class="none">${marks.length ? "Nothing by that name." : "No bookmarks yet. Ctrl+D keeps a page."}</p>`;
  if (shown.length) more();
  if (drawn < shown.length) eye.observe($(".hits").appendChild(Object.assign(document.createElement("div"), { className: "end" })));
  $(".n").textContent = shown.length; $(".hits").classList.toggle("typed", !!S.q);
};
const drawAll = () => {
  const { at } = place(), folders = count(marks, folderOf), tags = [...count(marks, m => m.tags)].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).slice(0, 14);
  const side = (to, name, n) => `<a href="#all${to ? "/" + encodeURIComponent(to) : ""}" ${to === at ? 'aria-current="true"' : ""}><span>${esc(name)}</span><span>${n}</span></a>`;
  app.className = "everything";
  app.innerHTML = `<header><a class="back" href="#" aria-label="Back to home" title="Home (Esc)">${svg("back")}<span>Home</span></a>
      <div class="find"><input type="text" placeholder="Search bookmarks" aria-label="Search bookmarks" autocomplete="off" spellcheck="false" value="${esc(S.q)}">
      <span class="n" aria-live="polite"></span>
      <div class="views" role="group" aria-label="View">${VIEWS.map(v => `<button type="button" data-view="${v}" aria-pressed="${v === S.view}" aria-label="${v}" title="${v[0].toUpperCase() + v.slice(1)}">${svg(v)}</button>`).join("")}</div></div></header>
    <nav aria-label="Folders">${side("", "All", marks.length)}${[...folders].filter(([f]) => f !== LOOSE).map(([f, n]) => side(f, f, n)).join("")}${folders.has(LOOSE) && folders.size > 1 ? side(LOOSE, LOOSE, folders.get(LOOSE)) : ""}
      ${tags.length ? `<h2>Tags</h2>${tags.map(([t, n]) => side("#" + t, t, n)).join("")}` : ""}</nav>
    <div class="hits" tabindex="-1"></div>`;
  drawHits();
};
const draw = () => { document.title = place().all ? "Bookmarks" : "New tab"; (place().all ? drawAll : drawHome)(); };

// Grey icons: a black mark on dark glass (GitHub) or a white one on light would vanish → measure once, turn it over
const seen = new Map(), pad = Object.assign(document.createElement("canvas"), { width: 16, height: 16 }), ctx = pad.getContext("2d", { willReadFrequently: true });
const tone = img => { if (seen.has(img.src)) return seen.get(img.src);
  ctx.clearRect(0, 0, 16, 16); ctx.drawImage(img, 0, 0, 16, 16);
  const px = [], d = ctx.getImageData(0, 0, 16, 16).data;
  for (let i = 0; i < d.length; i += 4) if (d[i + 3] > 100) px.push(d[i] * .3 + d[i + 1] * .59 + d[i + 2] * .11);
  px.sort((a, b) => a - b); const p = q => px[Math.floor((px.length - 1) * q)] ?? 128; // a light sign on a dark tile reads on both grounds: leave it
  const t = p(.95) < 105 ? "black" : p(.05) > 175 ? "white" : ""; seen.set(img.src, t); return t; };
const ink = () => $$("img.ic").forEach(img => { const set = () => { try { const t = tone(img); if (t) img.classList.add(t); } catch { /* no picture */ } };
  if (img.complete && img.naturalWidth) set(); else { img.onload = set; img.onerror = () => { img.style.visibility = "hidden"; }; } });

// ── browser
const waiting = [];
document.addEventListener("yotland-home-answer", e => { let a; try { a = JSON.parse(e.detail); } catch { return; }
  if (a.changed) return reload();
  const done = waiting.shift(); done?.(a); });
const tell = q => new Promise(r => { waiting.push(r); document.dispatchEvent(new CustomEvent("yotland-home", { detail: JSON.stringify(q) })); });
const fresh = then => { const s = document.createElement("script"); s.src = "data.js?" + Date.now(); s.onload = () => { s.remove(); if (place().all && $(".edit")) return; marks = load(); keep(draw); then?.(); }; document.head.append(s); };
const reload = () => fresh();
const keep = f => { // redraw, same row or same place in the search field
  const a = document.activeElement, id = a?.closest?.("[data-id]")?.dataset.id, i = rows().indexOf(a), inp = a?.matches?.("header input") ? [a.selectionStart, a.selectionEnd] : null, y = $(".hits")?.scrollTop ?? 0, n = drawn;
  f();
  while ($(".hits") && drawn < Math.min(n, shown.length)) more();
  if (inp) { const el = $("header input"); el?.focus({ preventScroll: true }); el?.setSelectionRange(...inp); }
  else if (id) (rows().find(x => x.closest("[data-id]")?.dataset.id === id) ?? rows()[Math.min(i, rows().length - 1)])?.focus({ preventScroll: true });
  $(".hits")?.scrollTo(0, y);
};
const change = async (m, q, next) => {
  const a = window.HOME?.demo ? { ok: true } : await tell(q);
  if (!a.ok) return say("Not saved");
  marks = marks.map(x => x.id === m.id ? { ...x, ...next } : x); keep(place().all ? drawAll : drawHome); return undefined;
};
const pin = m => change(m, { do: "pin", id: m.id, on: !m.pin }, { pin: !m.pin }).then(() => say(m.pin ? "Unpinned" : "Pinned"));
const editTags = (m, el) => {
  const cell = $(".tags", el);
  if (!cell) return;
  const known = [...count(marks, x => x.tags).keys()].sort();
  cell.outerHTML = `<input class="edit" aria-label="Tags of ${esc(m.title)}, with commas between" placeholder="tag, tag" list="known" value="${esc(m.tags.join(", "))}"><datalist id="known">${known.map(t => `<option value="${esc(t)}">`).join("")}</datalist>`;
  const i = $(".edit", el); let over = false; i.focus(); i.setSelectionRange(i.value.length, i.value.length);
  const back = () => keepRow(m.id);
  const done = async ok => { if (over) return; over = true;
    const tags = [...new Set(i.value.split(",").map(t => t.trim()).filter(t => t && t.toLowerCase() !== PIN))];
    if (ok && tags.join() !== m.tags.join()) { i.disabled = true; await change(m, { do: "tags", id: m.id, tags }, { tags }); } else drawAll();
    back(); };
  i.onkeydown = e => { e.stopPropagation(); if (e.key === "Enter" || e.key === "Escape") { e.preventDefault(); done(e.key === "Enter"); } };
  i.onblur = () => { if (document.hasFocus()) done(true); };
};
const keepRow = id => rows().find(x => x.closest("[data-id]")?.dataset.id === id)?.focus();

// ── keys and clicks
const rows = () => $$(place().all ? ".hits a.go" : "a.go, h2 [data-fold], .all");
const box = el => (place().all && el.closest("[data-id]") || el).getBoundingClientRect();
const step = (dir, els = rows()) => { // by what is where on screen, so one rule serves rows, columns and cards
  const i = els.indexOf(document.activeElement);
  if (i < 0) { els[0]?.focus(); return true; }
  const a = box(els[i]), up = dir === "ArrowUp", down = dir === "ArrowDown", cx = r => (r.left + r.right) / 2, cy = r => (r.top + r.bottom) / 2;
  const far = r => up || down ? (up ? cy(a) - cy(r) : cy(r) - cy(a)) : dir === "ArrowLeft" ? cx(a) - cx(r) : cx(r) - cx(a);
  const off = r => up || down ? Math.abs(r.left - a.left) : Math.abs(cy(r) - cy(a));
  const best = els.map(el => ({ el, r: box(el) })).filter(({ r }) => far(r) > 3 && (up || down || off(r) < a.height)).sort((x, y) => far(x.r) + off(x.r) * 3 - far(y.r) - off(y.r) * 3)[0];
  if (best) { best.el.focus(); best.el.scrollIntoView({ block: "nearest" }); }
  return !!best;
};
const open = async (a, tab) => { const m = marks.find(x => x.url === a.getAttribute("href"));
  if (!tab) a.click(); else if (!live || !(await tell({ do: "open", id: m.id })).ok) window.open(a.href, "_blank", "noopener"); };
const go = hash => { if (location.hash !== hash) location.hash = hash; };
const markOf = a => marks.find(m => m.url === a.getAttribute("href"));
const markAt = el => marks.find(m => m.id === el?.closest?.("[data-id]")?.dataset.id);
const home = () => history.replaceState(null, "", location.pathname + location.search);
const leave = () => { S.q = ""; home(); draw(); $("a.all")?.focus({ preventScroll: true }); };
addEventListener("keydown", e => {
  if (e.ctrlKey || e.altKey || e.metaKey || e.isComposing) return;
  const { all } = place(), at = document.activeElement, field = at?.matches?.("header input"), arrow = e.key.startsWith("Arrow");
  const did = () => e.preventDefault();
  if (!all) {
    if (e.key === "b" || e.key === "/") { did(); go("#all"); }
    else if (arrow) { did(); step(e.key); }
    else if (e.key === "Enter" && e.shiftKey && at?.matches?.("a.go")) { did(); open(at, true); }
    return;
  }
  if (e.key === "Escape") { did(); if (S.q) { S.q = ""; $("header input").value = ""; drawHits(); $("header input").focus(); } else leave(); return; }
  if (e.key === "Enter") { const a = field ? rows()[0] : at?.matches?.("a.go") ? at : null; if (a && (field || e.shiftKey)) { did(); open(a, e.shiftKey); } return; }
  if (field) { if (e.key === "ArrowDown") { did(); rows()[0]?.focus(); } return; }
  if (arrow) { did(); if (!step(e.key) && e.key === "ArrowUp") $("header input").focus(); return; }
  if (e.key === "/") { did(); $("header input").select(); return; }
  const m = can && at?.matches?.("a.go") && markAt(at);
  if (m && e.key === "p") { did(); pin(m); }
  if (m && e.key === "t") { did(); editTags(m, at.closest("[data-id]")); }
});
app.addEventListener("input", e => { if (e.target.matches("header input")) { S.q = e.target.value; drawHits(); } });
app.addEventListener("click", e => {
  const b = e.target.closest("button"), m = markAt(e.target);
  if (e.target.closest(".back")) { e.preventDefault(); return leave(); }
  if (!b) return undefined;
  if (b.dataset.add) return start({ add: b.dataset.add });
  if (b.dataset.name) return start({ name: b.dataset.name });
  if ("new" in b.dataset) return start({ folder: true });
  if (b.dataset.off) return off(b.dataset.off, (b.closest(".ln")?.querySelector("a.go span") ?? b.closest("h2").querySelector("[data-fold]")).textContent);
  if (b.dataset.fold) { shut = shut.symmetricDifference(new Set([b.dataset.fold])); store.set("shut", JSON.stringify([...shut])); return b.setAttribute("aria-expanded", !shut.has(b.dataset.fold)); }
  if (b.dataset.home) { pics = b.dataset.home === "pictures"; store.set("home", b.dataset.home); if (pics) tell({ do: "pictures" }); drawHome(); return $(`[data-home=${b.dataset.home}]`).focus({ preventScroll: true }); }
  if (b.dataset.view) { S.view = b.dataset.view; store.set("view", S.view); if (S.view === "cards") tell({ do: "pictures" }); $$(".views button").forEach(x => x.setAttribute("aria-pressed", x === b)); return drawHits(); }
  if (b.dataset.sort) { const by = b.dataset.sort; S.sort = S.sort?.by !== by ? { by, dir: 1 } : S.sort.dir > 0 ? { by, dir: -1 } : null; drawHits(); return $(`[data-sort=${by}]`).focus(); }
  if (b.matches(".pin")) return pin(m);
  if (b.matches(".tag")) return editTags(m, b.closest("[data-id]"));
  return undefined;
});
addEventListener("hashchange", () => { edit = null; draw(); if (place().all) $("header input").focus({ preventScroll: true }); scrollTo(0, 0); });

// ── start. data-tz-glass: the desktop's glass level reaches the page through chrome/yotland-page-glass.css
const light = matchMedia("(prefers-color-scheme: light)"), theme = () => { root.dataset.tzGlass = light.matches ? "light" : "dark"; };
theme(); light.addEventListener("change", theme);
if (window.HOME?.wall) { root.style.setProperty("--wall", `url("${window.HOME.wall}")`); root.classList.add("wall"); }
draw();
if (place().all) $("header input").focus({ preventScroll: true });
if (!can) tell({ do: "hello" }).then(a => { if (a.hello) { live = can = true; keep(draw); } });
