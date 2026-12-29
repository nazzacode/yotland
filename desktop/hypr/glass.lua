-- Liquid glass for Hyprland ≥0.56. Loaded by hyprland.lua via pcall(require, "glass").
--   hyprglass 0.8.1  → DMS bar, dock, popouts, modals (layers only; windows off)
--   glass-tabs       → frosted groupbar with app icons (patched hypr-glass-tabs, see TABS)
-- Plugins are built by the flake against the running Hyprland: /etc/yotland/hypr-plugins/.
-- ENABLED / TABS take effect at next login only (session marker below). Never hot-load/unload
-- (0.6.4 segfaulted on unload). Off-switch = ENABLED = false + relogin.
local ENABLED = true
local TABS = true -- glass-tabs groupbar (next login, like ENABLED)
local CASE = true -- tabs + window in one frame (glass-tabs-case.patch); false = the separate strip above the window. Live on reload
local lua_root = (rawget(_G, "YOT") or {}).root or os.getenv("YOTLAND_DIR") or "/etc/yotland/root" -- init.lua: repo or last-good copy

-- hl.plugin.load is declarative: after EVERY parse Hyprland loads what that parse requested and
-- unloads the rest (PluginSystem::updateConfigPlugins). So request the same set on every parse of a
-- session: decided once at login (marker per instance), flipping ENABLED mid-session = no load/unload.
local mark = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr/" .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "x") .. "/yotland-glass"
local session = (function() -- "<glass><tabs>", e.g. "11"
  local f = io.open(mark, "r")
  local v = f and f:read("l"); if f then f:close() end
  if not v then
    v = (ENABLED and "1" or "0") .. ((ENABLED and TABS) and "1" or "0")
    f = io.open(mark, "w"); if f then f:write(v); f:close() end
  end
  return { glass = v:sub(1, 1) == "1", tabs = v:sub(2, 2) == "1" }
end)()
if not session.glass then return end

local major, minor = (hl.version and hl.version() or "0.0"):match("^(%d+)%.(%d+)")
if tonumber(major or 0) == 0 and tonumber(minor or 0) < 56 then return end -- plugins are 0.56 ABI

local plugins = (os.getenv("YOTLAND_PLUGINS") or "/etc/yotland/hypr-plugins") .. "/"
local exists = function(p) local f = io.open(p, "r"); if f then f:close() end; return f ~= nil end

---------------- hyprglass: layers only ----------------
local so = plugins .. "hyprglass.so" -- → /etc/yotland/hypr-plugins/hyprglass.so
if exists(so) then hl.plugin.load(so) end -- every parse (declarative)
local hg = hl.plugin.hyprglass
local follow = {} -- what follows the glass slider while it moves: run at every parse, and by YOT_GLASS (hyprland.lua) without one
if hg then follow[1] = function()
  -- whitelist as plain string options, not hg.layer(): these apply on every parse, no reload dance
  local popups = {
    "dms:popout", "dms:slideout", "dms:modal", "dms:spotlight", "dms:power-menu",
    "dms:notification-popup", "dms:toast", "dms:tooltip", "dms:dock-peek", "dms:tray-menu-window", "dms:tray-overflow-menu",
    -- matched whole, so every DMS popup by name (1.6.2: grep 'amespace: "dms:' in its QML); one left out = blur, no tint
    "dms:control-center", "dms:dash", "dms:notification-center-popout", "dms:notification-center-modal", "dms:battery",
    "dms:clipboard", "dms:clipboard-popout", "dms:process-list-popout", "dms:system-update", "dms:vpn", "dms:layout",
    "dms:app-launcher", "dms:power-profiles", "dms:color-picker", "dms:keybinds", "dms:confirm-modal", "dms:input-modal",
    "dms:wifi-password", "dms:network-info", "dms:network-info-wired", "dms:bluetooth-pairing",
    -- drawn with Theme.popupGlass, so clear in the middle: without the plugin under them nothing would hold their text
    "dms:osd", "dms:mux", "dms:filebrowser", "dms:polkit-auth-surface", "dms:qr-generator", "dms:wifi-qrcode", "dms:switch-user-modal", "dms:plugins:plugin",
    "yotland:apgo", -- the letter menu
    "yotland:sheet", -- the shortcuts, Super+/
    "yotland:pressed", -- the keys pressed (bin/show-keys)
  }
  local thresholds = { "dms:bar=0.05" } -- bar: glass only under the widget pills (bar bg alpha 0)
  for _, ns in ipairs(popups) do thresholds[#thresholds + 1] = ns .. "=0.1" end -- skip soft shadows

  -- calm glass ≈ Apple regular Liquid Glass (dark): heavy frost, neutral grey tint, dimmed + saturated backdrop
  -- so text on it stays readable over bright wallpaper/video; refraction only at the rim
  -- glass level L ∈ [0,1] ≈ Apple's Liquid Glass slider (iOS/macOS 27; 26.1 = Clear|Tinted): 0 clear … 0.5 default (G2) … 1 tinted.
  -- One value moves everything: here tint α / blur / dim / rim; DMS pill+popup alpha via bin/glass-level.
  -- Apple rule: clearer glass → less tint, more backdrop dim + brighter rim so text keeps contrast.
  local L = (function()
    local f = io.open(os.getenv("HOME") .. "/.local/state/yotland/glass-level", "r")
    local v = f and tonumber(f:read("l") or ""); if f then f:close() end
    return math.max(0, math.min(1, v or 0.5))
  end)()
  local lerp = function(a, b) return a + (b - a) * L end -- a at L=0 (clear), b at L=1 (tinted)
  local seg = function(a, m, b) return L < 0.5 and a + (m - a) * 2 * L or m + (b - m) * (2 * L - 1) end -- a | m @ 0.5 | b
  -- bar pills + dock: solved in design/legibility.py › PILL (same numbers, tests/legibility_test.py compares). Bright backdrop is
  -- dimmed (dark mode), dark backdrop lifted (light mode), so little tint is needed and the wallpaper stays visible. DMS lays its
  -- own fill on top (≥ .25: near the mask threshold dms:bar=0.05 anti-aliased corners drop out → dotted rims).
  local pill = {
    dark  = { tint = seg(0.0, 0.05, 0.2),  dim = seg(0.35, 0.35, 0.3), boost = 0 },
    light = { tint = seg(0.1, 0.18, 0.36), dim = 0, boost = seg(0.8, 0.8, 0.6) },
  }
  -- popups lie over anything, a white page too: solved in design/legibility.py › POPUP (same test). No tint at all at L = 0
  local popup = {
    dark  = { tint = seg(0.0, 0.25, 0.35),  dim = seg(0.6, 0.5, 0.4), boost = 0 },
    light = { tint = seg(0.0, 0.375, 0.55), dim = 0, boost = seg(0.8, 0.0, 0.0) },
  }
  local tint = function(rgb, a) return rgb * 256 + math.floor(math.max(0, math.min(1, a)) * 255 + 0.5) end -- 0xRRGGBBAA
  hg.preset("calm", {
    inherits = "subtle",
    blur_strength = lerp(1.6, 3.4), -- 2.5 @ default: shapes behind a panel melt into colour
    refraction_strength = 0.45,
    chromatic_aberration = 0.1,
    fresnel_strength = lerp(0.5, 0.3), -- rim brighter as glass clears
    specular_strength = lerp(0.7, 0.3),
    edge_thickness = 0.08,
    lens_distortion = 0.2,
    dark = { tint_color = tint(0x1c1c1e, popup.dark.tint), brightness = 0.8, saturation = 1.15, vibrancy = 0.3, adaptive_dim = popup.dark.dim },
    light = { tint_color = tint(0xf2f2f7, popup.light.tint), brightness = 1.05, saturation = 1.1, vibrancy = 0.2, adaptive_dim = 0, adaptive_boost = popup.light.boost },
  })

  hg.preset("pill", {
    inherits = "calm",
    blur_strength = lerp(2.0, 3.4), -- frost: no shapes left behind the text, only colour
    dark = { tint_color = tint(0x1c1c1e, pill.dark.tint), brightness = 1.0, contrast = 1.0, saturation = 1.35, vibrancy = 0.3, adaptive_dim = pill.dark.dim },
    light = { tint_color = tint(0xf8f8fa, pill.light.tint), brightness = 1.0, contrast = 1.0, saturation = 1.35, vibrancy = 0.2, adaptive_dim = 0, adaptive_boost = pill.light.boost },
  })

  -- follow DMS light/dark. session.json, not dms-colors.json: it changes at once, also while the glass slider is dragged across
  -- the middle (bin/glass-level › dms_mode reads the same). DMS leaves out what is default: no key = dark
  local f = io.open(os.getenv("HOME") .. "/.local/state/DankMaterialShell/session.json", "r")
  local mode = f and f:read("a"):match('"isLightMode"%s*:%s*true') and "light" or "dark"; if f then f:close() end

  hg.config({
    enabled = false, -- windows: off (opaque apps)
    default_theme = mode == "light" and "light" or "dark",
    default_preset = "calm",
    layers = {
      enabled = true,
      namespaces = "dms:bar," .. table.concat(popups, ","), -- empty = ALL layers (wallpaper too): never leave empty
      namespace_mask_thresholds = table.concat(thresholds, ","),
      mask_mode = "auto", -- ext-background-effect region if the client asks (0.56), else alpha
      namespace_presets = "dms:bar:pill,dms:tooltip:pill", -- the dock is not here: icons on the picture, its shelf asks for its own blur. ns:preset, split at LAST ":"
      namespace_mask_modes = "dms:bar=alpha", -- DMS blur region = whole layer box → band; alpha = pills
      live_resample_fps = 30, -- a video wallpaper behind the bar: cap re-renders
    },
  })
end; follow[1]() end

---------------- glass-tabs: groupbar ----------------
local cased = false -- → hyprland.lua: the plugin draws the hairline of grouped windows, so theirs goes invisible
-- Patched (pkgs/patches/glass-tabs-yotland.patch): monochrome app logo per class (tab-icons.lua), app-name suffix dropped,
-- left-aligned interface font, fade instead of "…". Own loader, not upstream load.lua: skips its drag.lua
-- (Super+LMB slot-swap would override our mouse binds). hyprland.lua drops native groupbar paint when loaded.
local gt = plugins .. "glass-tabs/" -- → /etc/yotland/hypr-plugins/glass-tabs
if session.tabs and exists(gt .. "glass-tabs.so") then
  hl.plugin.load(gt .. "glass-tabs.so") -- every parse (declarative)
  if hl.plugin.glass_tabs then -- loads after the first parse; Hyprland parses again
    dofile(gt .. "style.lua") -- native bar keeps layout + input, paints nothing
    local ui = dofile(lua_root .. "/hypr/design.lua")
    local case = CASE and hl.plugin.glass_tabs.case -- plugin loaded before this look existed → strip until the next login
    hl.config({ group = { groupbar = case
      and { height = ui.tab + 2 * ui.edge, gaps_out = 0, keep_upper_gap = false, indicator_height = 0, disable_when_only = true }
      or { height = ui.tab, disable_when_only = true } } }) -- style.lua: 31; 1 tab → no bar, plugin skips it too
    local f = io.open(os.getenv("HOME") .. "/.cache/DankMaterialShell/dms-colors.json", "r")
    local mode = f and f:read("a"):match('"mode"%s*:%s*"(%w+)"'); if f then f:close() end
    hl.plugin.glass_tabs.theme(mode == "light") -- DMS mode change reloads config → re-read
    if case then
      cased = true
      follow[2] = function()
      -- the plate's tint = the solved glass (bin/glass-level writes glass.json): `sidebar`, as on the bar and in a page
      local slurp = function(p) local g = io.open(p, "r"); local t = g and g:read("a") or ""; if g then g:close() end; return t end
      local light = mode == "light"
      local tier = slurp(os.getenv("HOME") .. "/.local/state/yotland/glass.json"):match('"' .. (light and "light" or "dark") .. '"%s*:%s*(%b{})') or ""
      local tint = { rgb = tonumber(tier:match('"tint"%s*:%s*"#(%x+)"') or (light and "f8f8fa" or "1c1c1e"), 16),
        a = tonumber(tier:match('"sidebar"%s*:%s*([%d.]+)')) or (light and 0.68 or 0.45) }
      -- a terminal has its own, from its theme file. Ghostty fades its background in linear light (alpha-blending = linear-corrected),
      -- we in sRGB: so the grey that looks the same is enc(dec(bg) · α) / α
      local theme = slurp((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/ghostty/themes/yotland-" .. (light and "light" or "dark"))
      local bg, a = theme:match("\nbackground = #(%x%x%x%x%x%x)"), tonumber(theme:match("\nbackground%-opacity = ([%d.]+)"))
      local term
      if bg and a and a > 0 then
        local dec = function(v) return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
        local enc = function(v) return v <= 0.0031308 and v * 12.92 or 1.055 * v ^ (1 / 2.4) - 0.055 end
        local rgb = 0
        for h in bg:gmatch("%x%x") do rgb = rgb * 256 + math.min(255, math.floor(enc(dec(tonumber(h, 16) / 255) * a) / a * 255 + 0.5)) end
        term = { class = "ghostty", rgb = rgb, a = a }
      end
      case({ pad = ui.edge, gap = ui.gap, radius = math.max(2, ui.radius - 2), tint = tint, tints = { term } })
      end; follow[2]()
    elseif hl.plugin.glass_tabs.case then hl.plugin.glass_tabs.case(false) end
    if hl.plugin.glass_tabs.font then hl.plugin.glass_tabs.font(ui.font, ui.text) end -- live size (bin/design)
    if hl.plugin.glass_tabs.icons then
      hl.plugin.glass_tabs.icons(dofile(lua_root .. "/hypr/tab-icons.lua"))
    end
  end
end
return { cased = cased, follow = function() for _, f in pairs(follow) do f() end end }
