-- Tab logos for glass-tabs (patched, pkgs/patches/glass-tabs-yotland.patch). glass.lua passes this table to
-- hl.plugin.glass_tabs.icons on every parse → edit + save = live (Hyprland autoreloads).
-- Rule: first match wins. class / title = substrings (class lowercased). icon = slug looked up as <dir>/<slug>.svg,
-- drawn as a mask in the title colour → any SVG is monochrome. glyph = Nerd Font fallback. strip = title suffix(es).
-- name = said instead of the title: a web app has one name everywhere.
-- No rule → slug guessed from the class: web app host (chrome-web.whatsapp.com_… → whatsapp), else dotted
-- segments (com.mitchellh.ghostty → ghostty). So most apps need no rule; browse slugs at simpleicons.org.
-- Zen web apps (modules/webapps.nix): class webapp-<slug>, title "<page> — <Name> in Zen Browser".
-- Two lists, slug → name: /etc/yotland/webapps.lua (yotland.webapps.apps) + ~/.local/state/yotland/webapps.lua (`webapp add`); the first wins.
-- icon = its entry in logos/names.json (shared with yot-logos), else slug minus dashes.
local root = os.getenv("YOTLAND_DIR") or "/etc/yotland/root"
local config = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local names = {}
local f = io.open(root .. "/logos/names.json")
if f then
  for app, logo in f:read("a"):gmatch('"([^"]+)"%s*:%s*"([^"]+)"') do names[app] = logo end
  f:close()
end
-- Obsidian writes its version into the title ("Note - Vault - Obsidian 1.13.7") and strip knows whole endings only → all of them
local obsidian = { " - Obsidian" }
for minor = 13, 40 do for patch = 0, 20 do obsidian[#obsidian + 1] = (" - Obsidian 1.%d.%d"):format(minor, patch) end end
local webapps = {}
for _, file in ipairs({ (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/yotland/webapps.lua", "/etc/yotland/webapps.lua" }) do
  local ok, t = pcall(dofile, file)
  for slug, name in pairs(ok and type(t) == "table" and t or {}) do webapps[slug] = name end
end
local webapp_rules = {}
for slug, name in pairs(webapps) do
  webapp_rules[#webapp_rules + 1] =
    { class = "webapp-" .. slug, icon = names[slug] or (slug:gsub("-", "")), strip = " — " .. name .. " in Zen Browser", name = name }
end
table.sort(webapp_rules, function(x, y) return #x.class > #y.class end) -- class = substring: linear-2 before linear
local M = {
  dirs = {
    config .. "/yotland/logos", -- yours (yot-logos add)
    root .. "/logos/own", -- ours: brands Simple Icons lacks
    "/etc/yotland/tab-icons", -- Simple Icons, CC0 (pkgs/simple-icons.nix)
  },
  size = 0.9, gap = 0.45, -- × title font px
  rules = {
    -- web apps (modules/webapps.nix); airtable, claude, icloud, linear, pocketcasts, substack, whatsapp, nixos: guessed
    { class = "mail.google.com", icon = "gmail", strip = " - Gmail" },
    { class = "calendar.google.com", icon = names["google-calendar"], strip = " - Google Calendar" },
    { class = "google.com__maps", icon = names["google-maps"], strip = " - Google Maps" },
    { class = "translate.google.com", icon = names["google-translate"], strip = " - Google Translate" },
    { class = "gemini.google.com", icon = names.gemini },
    { class = "chatgpt.com", icon = names.chatgpt },
    { class = "grok.com", icon = "grok" },
    { class = "luma.com", icon = "luma" },
    { class = "cad.onshape.com", icon = "onshape" },
    { class = "powerthesaurus.org", icon = names["power-thesaurus"] },
    { class = "read.readwise.io", icon = names.reader },
    { class = "vivaldi-127.0.0.1", icon = "syncthing" },
    -- apps
    { class = "zen", icon = names["app.zen_browser.zen"], strip = " — Zen Browser" },
    { class = "vivaldi-stable", icon = "vivaldi", strip = " - Vivaldi" },
    { class = "firefox", strip = " — Mozilla Firefox" },
    { class = "google-chrome", icon = names["google-chrome"], strip = " - Google Chrome" },
    { class = "code", icon = names.code, strip = " - Visual Studio Code" },
    { class = "obsidian", strip = obsidian },
    { class = "tabstack.", icon = "ghostty" }, -- the drop-down and scratch terminals
    { class = "slack", glyph = "\u{F04B1}" },
    { class = "kitty", glyph = "\u{F018D}" },
    { class = "foot", glyph = "\u{F018D}" },
    { class = "nautilus", glyph = "\u{F024B}" },
    { class = "looking-glass", glyph = "\u{F05B3}" },
  },
}
for i, r in ipairs(webapp_rules) do table.insert(M.rules, i, r) end
return M
