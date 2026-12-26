-- Liquid glass for Hyprland ≥0.56. Loaded by hyprland.lua via pcall(require, "glass").
--   hyprglass 0.8.1  → DMS bar, dock, popouts, modals, which-key (layers only; windows off)
--   glass-tabs       → frosted groupbar with app icons (patched hypr-glass-tabs, see TABS)
-- Plugins are built by the flake against the running Hyprland: /etc/yotland/hypr-plugins/.
-- ENABLED / TABS take effect at next login only (session marker below). Never hot-load/unload
-- (0.6.4 segfaulted on unload). Off-switch = ENABLED = false + relogin.
local ENABLED = true
local TABS = true -- glass-tabs groupbar (next login, like ENABLED)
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
if hg then
  -- whitelist as plain string options, not hg.layer(): these apply on every parse, no reload dance
  local popups = {
    "dms:dock", "dms:popout", "dms:slideout", "dms:modal", "dms:spotlight", "dms:power-menu",
    "dms:notification-popup", "dms:toast", "dms:tooltip", "dms:tray-menu-window", "dms:tray-overflow-menu",
    -- matched whole, so every DMS popup by name (1.6.2: grep 'amespace: "dms:' in its QML); one left out = blur, no tint
    "dms:control-center", "dms:dash", "dms:notification-center-popout", "dms:notification-center-modal", "dms:battery",
    "dms:clipboard", "dms:clipboard-popout", "dms:process-list-popout", "dms:system-update", "dms:vpn", "dms:layout",
    "dms:app-launcher", "dms:power-profiles", "dms:color-picker", "dms:keybinds", "dms:confirm-modal", "dms:input-modal",
    "dms:wifi-password", "dms:network-info", "dms:network-info-wired", "dms:bluetooth-pairing",
    "wlr_which_key",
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
  -- bar pill = DMS fill (sc #1c1c1e, α = pill_fill, set by bin/glass-level) over this glass tint. Seen tint
  -- 1-(1-a_hg)(1-a_dms) = .30 | .48 (G2) | .76. DMS α floors at .25: near the mask threshold (dms:bar=0.05)
  -- AA corners drop out of the alpha mask while the 1px outline survives → dotted corners (2026-10-09).
  local pill_fill = seg(0.25, 0.35, 0.45) -- light laid under the pill; bin/glass-level › hyprglass() subtracts it, keep both the same
  local pill_tint = 1 - (1 - seg(0.30, 0.48, 0.76)) / (1 - pill_fill) -- .07 | .20 | .56
  local tint = function(rgb, a) return rgb * 256 + math.floor(math.max(0, math.min(1, a)) * 255 + 0.5) end -- 0xRRGGBBAA
  hg.preset("calm", {
    inherits = "subtle",
    blur_strength = lerp(1.0, 2.6), -- 1.8 @ default
    refraction_strength = 0.45,
    chromatic_aberration = 0.1,
    fresnel_strength = lerp(0.5, 0.3), -- rim brighter as glass clears
    specular_strength = lerp(0.7, 0.3),
    edge_thickness = 0.08,
    lens_distortion = 0.2,
    dark = { tint_color = tint(0x1c1c1e, lerp(0.15, 0.35)), brightness = 0.8, saturation = 1.15, vibrancy = 0.3, adaptive_dim = lerp(0.6, 0.4) },
    light = { tint_color = tint(0xf2f2f7, lerp(0.2, 0.55)), brightness = 1.05, saturation = 1.1, vibrancy = 0.2, adaptive_dim = 0 },
  })

  -- bar pills ≈ VS Code window glass (0.85 dark over blur): backdrop hue shows through, not flat grey
  hg.preset("pill", {
    inherits = "calm",
    dark = { tint_color = tint(0x1c1c1e, pill_tint), brightness = 1.0, saturation = 1.2, vibrancy = 0.3, adaptive_dim = 0.1 },
    light = { tint_color = tint(0xf2f2f7, seg(0.15, 0.30, 0.55)), brightness = 1.05, saturation = 1.15, vibrancy = 0.2, adaptive_dim = 0 }, -- = tabs: pale frost
  })

  -- follow DMS light/dark (DMS mode change reloads config → re-read), like glass-tabs below
  local f = io.open(os.getenv("HOME") .. "/.cache/DankMaterialShell/dms-colors.json", "r")
  local mode = f and f:read("a"):match('"mode"%s*:%s*"(%w+)"'); if f then f:close() end

  hg.config({
    enabled = false, -- windows: off (opaque apps)
    default_theme = mode == "light" and "light" or "dark",
    default_preset = "calm",
    layers = {
      enabled = true,
      namespaces = "dms:bar," .. table.concat(popups, ","), -- empty = ALL layers (wallpaper too): never leave empty
      namespace_mask_thresholds = table.concat(thresholds, ","),
      mask_mode = "auto", -- ext-background-effect region if the client asks (0.56), else alpha
      namespace_presets = "dms:bar:pill,dms:dock:pill", -- dock = same glass as the bar pills. ns:preset, split at LAST ":" (was "dms:bar=pill" → never matched, bar used calm until 2026-10-09)
      namespace_mask_modes = "dms:bar=alpha,dms:dock=alpha", -- DMS blur region = whole layer box → band / square slab; alpha = pills, rounded dock
      live_resample_fps = 30, -- moving wallpaper behind the bar: cap re-renders
    },
  })
end

---------------- glass-tabs: groupbar ----------------
-- Patched (pkgs/patches/glass-tabs-yotland.patch): monochrome app logo per class (tab-icons.lua), app-name suffix dropped,
-- left-aligned interface font, fade instead of "…". Own loader, not upstream load.lua: skips its drag.lua
-- (Super+LMB slot-swap would override our mouse binds). hyprland.lua drops native groupbar paint when loaded.
local gt = plugins .. "glass-tabs/" -- → /etc/yotland/hypr-plugins/glass-tabs
if session.tabs and exists(gt .. "glass-tabs.so") then
  hl.plugin.load(gt .. "glass-tabs.so") -- every parse (declarative)
  if hl.plugin.glass_tabs then -- loads after the first parse; Hyprland parses again
    dofile(gt .. "style.lua") -- native bar keeps layout + input, paints nothing
    local ui = dofile(lua_root .. "/hypr/design.lua")
    hl.config({ group = { groupbar = { height = ui.pill, disable_when_only = true } } }) -- = DMS bar pill (style.lua: 31); 1 tab → no bar, plugin skips it too
    local f = io.open(os.getenv("HOME") .. "/.cache/DankMaterialShell/dms-colors.json", "r")
    local mode = f and f:read("a"):match('"mode"%s*:%s*"(%w+)"'); if f then f:close() end
    hl.plugin.glass_tabs.theme(mode == "light") -- DMS mode change reloads config → re-read
    if hl.plugin.glass_tabs.icons then -- builds before 2026-10-09 lack it
      hl.plugin.glass_tabs.icons(dofile(lua_root .. "/hypr/tab-icons.lua"))
    end
  end
end
