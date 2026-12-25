-- Tab logos for glass-tabs (patched, pkgs/patches/glass-tabs-yotland.patch). glass.lua passes this table to
-- hl.plugin.glass_tabs.icons on every parse → edit + save = live (Hyprland autoreloads).
-- Rule: first match wins. class / title = substrings (class lowercased). icon = slug looked up as <dir>/<slug>.svg,
-- drawn as a mask in the title colour → any SVG is monochrome. glyph = Nerd Font fallback. strip = title suffix(es).
-- No rule → slug guessed from the class: web app host (chrome-web.whatsapp.com_… → whatsapp), else dotted
-- segments (com.mitchellh.ghostty → ghostty). So most apps need no rule; browse slugs at simpleicons.org.
-- Zen web apps (modules/webapps.nix): class webapp-<slug>, title "<page> — <Name> in Zen Browser".
-- webapps.lua (slug → name) is generated from yotland.webapps.apps; icon = override below, else slug minus dashes.
local webapp_icon = {
  chatgpt = "openai", gemini = "googlegemini", reader = "readwise-reader",
  ["google-calendar"] = "googlecalendar", ["google-maps"] = "googlemaps", ["google-translate"] = "googletranslate",
  ["icloud-mail"] = "icloud", ["nixos-search"] = "nixos", ["power-thesaurus"] = "power-thesaurus",
  ["substack-dashboard"] = "substack", ["substack-reader"] = "substack",
}
local ok, webapps = pcall(dofile, "/etc/yotland/webapps.lua")
local webapp_rules = {}
for slug, name in pairs(ok and type(webapps) == "table" and webapps or {}) do
  webapp_rules[#webapp_rules + 1] =
    { class = "webapp-" .. slug, icon = webapp_icon[slug] or (slug:gsub("-", "")), strip = " — " .. name .. " in Zen Browser" }
end
local M = {
  dirs = {
    (os.getenv("YOTLAND_DIR") or "/etc/yotland/root") .. "/hypr/tab-icons", -- ours: brands Simple Icons lacks (live, no rebuild)
    "/etc/yotland/tab-icons", -- Simple Icons, CC0 (pkgs/simple-icons.nix)
  },
  size = 0.9, gap = 0.45, -- × title font px
  rules = {
    -- web apps (modules/webapps.nix); airtable, claude, icloud, linear, pocketcasts, substack, whatsapp, nixos: guessed
    { class = "mail.google.com", icon = "gmail", strip = " - Gmail" },
    { class = "calendar.google.com", icon = "googlecalendar", strip = " - Google Calendar" },
    { class = "google.com__maps", icon = "googlemaps", strip = " - Google Maps" },
    { class = "translate.google.com", icon = "googletranslate", strip = " - Google Translate" },
    { class = "gemini.google.com", icon = "googlegemini" },
    { class = "chatgpt.com", icon = "openai" },
    { class = "grok.com", icon = "grok" },
    { class = "luma.com", icon = "luma" },
    { class = "cad.onshape.com", icon = "onshape" },
    { class = "powerthesaurus.org", icon = "power-thesaurus" },
    { class = "read.readwise.io", icon = "readwise-reader" },
    { class = "vivaldi-127.0.0.1", icon = "syncthing" },
    -- apps
    { class = "zen", icon = "zenbrowser", strip = " — Zen Browser" },
    { class = "vivaldi-stable", icon = "vivaldi", strip = " - Vivaldi" },
    { class = "firefox", strip = " — Mozilla Firefox" },
    { class = "google-chrome", icon = "googlechrome", strip = " - Google Chrome" },
    { class = "code", icon = "vscode", strip = " - Visual Studio Code" },
    { class = "obsidian", strip = " - Obsidian" },
    { class = "slack", glyph = "\u{F04B1}" },
    { class = "kitty", glyph = "\u{F018D}" },
    { class = "foot", glyph = "\u{F018D}" },
    { class = "nautilus", glyph = "\u{F024B}" },
    { class = "looking-glass", glyph = "\u{F05B3}" },
  },
}
for i, r in ipairs(webapp_rules) do table.insert(M.rules, i, r) end
return M
