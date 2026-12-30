-- Yotland v0 · Hyprland 0.55 Lua config
-- Run by init.lua. With yotland.liveDir set, save = reload in ~1 s;
-- a broken save keeps the last good config + toasts the error.
-- API stubs: <hyprland pkg>/share/hypr/stubs/hl.meta.lua · examples: hyprland src example/layouts/

-- Loaded by init.lua, which sets YOT = { root, broken }: root = where the Lua modules live (repo, or the
-- last-good copy when the repo is broken). Still runs standalone (host not rebuilt yet: link points here).
local yot = rawget(_G, "YOT")
local root = (yot and yot.root) or os.getenv("YOTLAND_DIR") or "/etc/yotland/root"
local base = os.getenv("YOTLAND_DIR") or "/etc/yotland/root" -- bin/, dms/ …: always the real tree, also when Lua runs from last-good
local arpeggio = base .. "/arpeggio"
local tabstack_dir = base .. "/tabstack" -- the layout, the scratch layer, mouse resize
-- machine + parts, written by the NixOS module (yotland.host, yotland.<part>.enable); every field has a default here
local set = (function()
  local ok, t = pcall(dofile, os.getenv("YOTLAND_SETTINGS") or "/etc/yotland/settings.lua")
  return ok and type(t) == "table" and t or {}
end)()
local part = function(k) return (set.parts or {})[k] ~= false end
-- ~/.config/yotland/<name>, if it exists: tree.lua (your leader menu), keys.lua (your keys, in the sheet), user.lua (binds, rules, monitors)
local user_file = function(name)
  local x = os.getenv("XDG_CONFIG_HOME")
  local p = ((x and x ~= "") and x or ((os.getenv("HOME") or "") .. "/.config")) .. "/yotland/" .. name
  local f = io.open(p, "r")
  if f then f:close(); return p end
end
-- require() siblings straight from the repo: a pull adds new modules before the rebuild links them.
package.path = root .. "/hypr/?.lua;" .. package.path

---------------- palette (DMS theme) ----------------
-- One colour source: DMS's dms-colors.json (same as apgo/cheatsheet). DMS theme / mode change
-- rewrites dms/colors.lua → config reload → re-read here. Fallbacks = Yotland dark (dms/yotland-theme.json).
-- Apple rule: accent only for focus/selection; large fills stay neutral glass, text near-opaque.
local c = (function()
  local p = {
    primary = "0a84ff", outline = "636366",
    surface = "1c1c1e", surface_variant = "3a3a3c", on_surface = "f5f5f7", error = "ff453a",
  }
  local f = io.open((os.getenv("HOME") or "") .. "/.cache/DankMaterialShell/dms-colors.json", "r")
  local j = f and f:read("a") or ""
  if f then f:close() end
  local mode = j:match('"mode"%s*:%s*"(%w+)"') or "dark"
  local block = j:match('"colors"%s*:%s*{.-"' .. mode .. '"%s*:%s*(%b{})')
  for k, hex in (block or ""):gmatch('"([%w_]+)"%s*:%s*"#(%x+)"') do p[k] = hex end
  return {
    accent  = p.primary,
    tab     = p.surface,
    tab_on  = p.surface_variant,
    fg      = p.on_surface,
    bad     = p.error,
    light   = mode == "light",
  }
end)()
-- One size source: design/tokens.json (spec: SPEC.md there)
local ui = dofile(root .. "/hypr/design.lua")
local rgba = function(hex, a) return "rgba(" .. hex .. (a or "ff") .. ")" end

---------------- programs ----------------
local terminal    = set.terminal or "ghostty"
-- a plain `ghostty` asks the one that runs for a window and leaves at once: about one press in eight was lost. +new-window waits for the answer
local new_terminal = terminal == "ghostty" and "ghostty +new-window || ghostty" or terminal
local fileManager = set.files or "nautilus --new-window"
local dms         = function(target, fn) return "dms ipc call " .. target .. " " .. (fn or "toggle") end
local launcher    = part("bar") and dms("spotlight") or "fuzzel" -- modules/session.nix installs it when the bar is off
-- toasts via DMS (glass, themed) instead of Hyprland's native overlay
local sh_q = function(x) return "'" .. (tostring(x):gsub("'", "'\\''")) .. "'" end
local function notify(title, body, o)
  o = o or {}
  hl.exec_cmd("notify-send -a Yotland" .. (o.urgent and " -u critical" or "") .. (o.ms and " -t " .. o.ms or "")
    .. " " .. sh_q(title) .. (body and " " .. sh_q(body) or ""))
end
local short = function(e) return (tostring(e):gsub("^%S*/", "")) end -- a toast shows ~45 characters: no path before file:line
-- a module failed at load: init.lua swaps in the last-good config; standalone → toast
local function broken(what, err)
  if yot then yot.broken(what, err) else notify(what .. " failed", tostring(err), { urgent = true }) end
end
-- Lua hook/timer errors → same toasts. Unwrapped, Hyprland pops its native "Runtime error in lua" overlay,
-- which debug.suppress_errors doesn't cover. Wraps before scratch.lua etc. register (shared global hl).
local guard = function(what, f)
  return function(...)
    local ok, r = pcall(f, ...)
    if ok then return r end
    notify("Lua error · " .. what, tostring(r), { urgent = true })
  end
end
local hl_on, hl_timer = hl.on, hl.timer
hl.on = function(ev, f, ...) return hl_on(ev, guard(ev, f), ...) end
hl.timer = function(f, ...) return hl_timer(guard("timer", f), ...) end
-- The bar can draw every workspace with its windows (DMS WorkspaceOutlines). Hyprland has no event for "a tile changed size" →
-- one "custom>>shape" shortly after a layout has placed windows, at most four a second during a drag
local shape_due = false
local function shape()
  if shape_due then return end
  shape_due = true
  hl.timer(function() shape_due = false; hl.dispatch(hl.dsp.event("shape")) end, { timeout = 250, type = "oneshot" })
end
local add_layout = hl.layout.register
hl.layout.register = function(name, l)
  local place = l.recalculate
  l.recalculate = function(ctx) shape(); return place(ctx) end
  return add_layout(name, l)
end
local arp_shell = arpeggio .. "/shell"

---------------- host ----------------
-- per-machine differences, from settings.lua. gaps = default (M-BackSpace resets; live state in
-- ~/.local/state/yotland/gaps): iv/ih inner, v/h outer
local host = {
  kb = set.keyboard or "us", kb_options = set.keyboard_options or "", scale = set.scale or "auto",
  light = set.profile == "light", software = set.profile == "software",
  gaps = set.gaps or { iv = 40, v = 82, ih = 40, h = 82 },
}

---------------- monitors ----------------
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = host.scale })
-- auto draws a 1080p laptop at 1.5 (more than 140 dots an inch), room for 1280×720: up to 1200 lines stay at 1
if host.scale == "auto" then
  local ok, p = pcall(io.popen, "grep -sHm1 x ${YOTLAND_DRM:-/sys/class/drm}/card*-*/modes")
  for l in (ok and p) and p:lines() or function() end do
    local out, h = l:match("/card%d+%-([^/]+)/modes:%d+x(%d+)")
    if out and tonumber(h) <= 1200 then hl.monitor({ output = out, mode = "preferred", position = "auto", scale = 1 }) end
  end
end
for _, m in ipairs(set.monitors or {}) do hl.monitor(m) end -- yotland.host.monitors; DMS Displays (dms/outputs.lua) loads later and wins
-- workspaces: hex labels 0..b on Hyprland ids 1..12 (ids must be ≥1), label = hex(id-1); M-0..b.
-- 12 unless you say otherwise: WS = 1 to 16 (workspaces.lua, bin/yot-workspaces).
-- All of them always exist, so the DMS bar switcher lists them, empty ones too. Bar shows the name = label.
-- names (M-S-n) persist in ~/.local/state/yotland/shared/workspace-names.json { "1": "0 code" } (id → name).
-- shared/ can be a synced folder → same names on every computer; ws-names-watch reapplies on change
local WS = dofile(root .. "/hypr/workspaces.lua")
local label = function(id) return (id >= 1 and id <= WS) and ("%x"):format(id - 1) or nil end
local state_dir = (function()
  local x = os.getenv("XDG_STATE_HOME")
  return ((x and x ~= "") and x or (os.getenv("HOME") .. "/.local/state")) .. "/yotland"
end)()
local names = (function()
  local root = state_dir
  local dir = root .. "/shared"
  local path = dir .. "/workspace-names.json"
  local legacy = root .. "/workspace-names.json" -- pre-sync per-host file, read until first save
  local exists = function(p) local f = io.open(p, "r"); if f then f:close() end; return f ~= nil end
  local esc = function(s) return (s:gsub('[%c"\\]', function(c) return ("\\u%04x"):format(c:byte()) end)) end
  local unesc = function(s)
    return (s:gsub("\\u(%x%x%x%x)", function(h) return string.char(tonumber(h, 16) % 256) end):gsub('\\(["\\/])', "%1"))
  end
  local load = function()
    local f, t = io.open(path, "r") or io.open(legacy, "r"), {}
    if not f then return t end
    for k, v in (f:read("*a") or ""):gmatch('"(%d+)"%s*:%s*"(.-)"%s*[,}]') do t[k] = unesc(v) end
    f:close()
    return t
  end
  local save = function(t)
    local ks = {}
    for k in pairs(t) do ks[#ks + 1] = k end
    table.sort(ks, function(a, b) return tonumber(a) < tonumber(b) end)
    local rows = {}
    for _, k in ipairs(ks) do rows[#rows + 1] = ('  "%s": "%s"'):format(k, esc(t[k])) end
    pcall(os.execute, "mkdir -p '" .. dir .. "'")
    local f = io.open(path .. ".tmp", "w")
    if not f then return end
    f:write(#rows == 0 and "{}\n" or "{\n" .. table.concat(rows, ",\n") .. "\n}\n")
    f:close()
    os.rename(path .. ".tmp", path)
  end
  -- name == label/id or "" → cleared
  local set = function(id, name)
    local t, k = load(), tostring(id)
    local v = (name ~= "" and name ~= k and name ~= label(id)) and name or nil
    if t[k] == v and exists(path) then return end -- no-op write would ping-pong through a synced folder
    t[k] = v
    save(t)
  end
  return { load = load, set = set }
end)()
local saved = names.load()
local hex_ws = function(ws) return ws and ws.id >= 1 and ws.id <= WS end
-- every workspace belongs to a screen (home: ws → screen) and its rule says so. Without that Hyprland pulls all of them onto the
-- focused screen at every reload and whenever a screen connects. Unplugged: they visit the screen left and go home when it is back,
-- on any port (known by maker and serial number; two of the same: by port). Kept for this login, a reload forgets everything else
local home, HOMES = {}, (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/yotland-screens"
pcall(function() for l in io.lines(HOMES) do local id, s = l:match("^(%d+)\t(.+)$"); if id then home[tonumber(id)] = s end end end)
local function screen(m)
  local d, same = m.description or "", 0
  for _, o in ipairs(hl.get_monitors() or {}) do if o.description == d then same = same + 1 end end
  return d ~= "" and same < 2 and "desc:" .. d or m.name
end
-- moved by hand = its home from now on; away because its screen is gone = still at home there
local function learn()
  local here, new = {}, false
  for _, m in ipairs(hl.get_monitors() or {}) do here[screen(m)] = m.name end
  for _, ws in ipairs(hl.get_workspaces() or {}) do
    local m, h = hex_ws(ws) and ws.monitor, home[ws.id]
    if m and m.name ~= "FALLBACK" and (not h or here[h] and here[h] ~= m.name) then home[ws.id], new = screen(m), true end
  end
  if not new then return false end
  local f = io.open(HOMES, "w")
  if f then for id, s in pairs(home) do f:write(id, "\t", s, "\n") end; f:close() end
  return true
end
-- the screen its rule names: home, or the one it visits while home is unplugged (Hyprland drops a workspace whose screen is missing)
local function at(id)
  local ws, first = hl.get_workspace(id), nil
  for _, m in ipairs(hl.get_monitors() or {}) do
    if screen(m) == home[id] then return home[id] end
    if not first or ws and ws.monitor and ws.monitor.name == m.name then first = screen(m) end
  end
  return first
end
-- all in one go: Hyprland looks at the rules once this returns
local pinned = {}
local function pin_ws(back)
  if not back then learn() end
  local now, new = {}, false
  for id = 1, WS do now[id] = at(id); new = new or now[id] ~= pinned[id] end
  if new then for id, s in pairs(now) do hl.workspace_rule({ workspace = tostring(id), monitor = s }) end; pinned = now end
end
pcall(learn)
for i = 1, WS do
  pinned[i] = at(i)
  hl.workspace_rule({ workspace = tostring(i), persistent = true, default_name = saved[tostring(i)] or label(i), monitor = pinned[i] })
end
hl.on("workspace.move_to_monitor", function() hl.timer(function() pin_ws() end, { timeout = 300, type = "oneshot" }) end) -- by then a screen that left is off the list
hl.on("monitor.added", function() pcall(pin_ws, true) end) -- at once: right after this Hyprland puts every workspace where its rule says
-- no stray ws: all of 1..WS exist, so a new/returning output gets a fresh id (13, 14…) and shows that.
-- → a screen showing a stray adopts a hex ws: what it showed last if that lives there (sleep/replug), else the highest
-- empty hidden one (2nd screen). Stray's windows follow; the empty stray dies. Keyboard focus stays put.
local last_ws = (function() local ws = hl.get_active_workspace(); return hex_ws(ws) and ws.id or ws and ws.id > WS and WS or 1 end)()
local last_on = {} -- screen → the workspace it showed last
hl.on("workspace.active", function(ws) if hex_ws(ws) and ws.monitor and ws.monitor.name ~= "FALLBACK" then last_ws = ws.id; if home[ws.id] == screen(ws.monitor) then last_on[home[ws.id]] = ws.id end end end)
local function adopt(name)
  local mon = name and name ~= "FALLBACK" and hl.get_monitor(name)
  local stray = mon and mon.active_workspace
  if not stray or stray.id < 1 or hex_ws(stray) then return end
  local wins, target = hl.get_workspace_windows(stray.id) or {}, nil
  for _, id in ipairs(#wins == 0 and { last_on[screen(mon)] or 0, last_ws } or {}) do
    local back = id > 0 and hl.get_workspace(id)
    if not target and back and back.monitor and back.monitor.name == name then target = id end
  end
  if not target then
    local shown = {}
    for _, m in ipairs(hl.get_monitors() or {}) do if m.active_workspace then shown[m.active_workspace.id] = true end end
    for id = WS, 1, -1 do
      if not shown[id] and hl.get_workspace(id) and #(hl.get_workspace_windows(id) or {}) == 0 then target = id; break end
    end
  end
  if not target then return end
  local focused = (hl.get_active_monitor() or {}).name
  hl.dispatch(hl.dsp.workspace.move({ workspace = target, monitor = name }))
  for _, w in ipairs(wins) do hl.dispatch(hl.dsp.window.move({ workspace = target, follow = false, window = "address:" .. w.address })) end
  hl.dispatch(hl.dsp.focus({ workspace = target }))
  if focused and focused ~= name then hl.dispatch(hl.dsp.focus({ monitor = focused })) end
end
local function adopt_all() for _, m in ipairs(hl.get_monitors() or {}) do pcall(adopt, m.name) end end
-- the last workspace of a screen sent to the other one leaves a stray behind, with no screen added and no reload (28 December 2026: it was named, as if it was 5)
hl.on("workspace.active", function(ws) if ws and ws.id > WS then hl.timer(adopt_all, { timeout = 100, type = "oneshot" }) end end)
-- fewer than before the reload: what sat on the ones now gone goes to the last one left (and joins its tabs).
-- Before adopt: that would scatter it
local function gather()
  local left = {}
  for _, ws in ipairs(hl.get_workspaces() or {}) do
    if ws.id > WS then for _, w in ipairs(hl.get_workspace_windows(ws.id) or {}) do left[#left + 1] = w.address end end
  end
  for _, a in ipairs(left) do yotland_send(a, WS) end
end
local bar_screen = part("bar") and (base .. "/bin/bar-screen") or "true" -- full DMS bar on one screen, the workspaces alone on the rest
hl.on("monitor.added", function() hl.timer(function() adopt_all(); hl.exec_cmd(bar_screen) end, { timeout = 300, type = "oneshot" }) end)
-- reload re-homes every persistent ws onto one screen → snapshot ws → screen
-- + what each screen showed, put it back after
local function snapshot()
  local home, shown = {}, {}
  pcall(function()
    for _, ws in ipairs(hl.get_workspaces() or {}) do if hex_ws(ws) and ws.monitor then home[ws.id] = ws.monitor.name end end
    for _, m in ipairs(hl.get_monitors() or {}) do if hex_ws(m.active_workspace) then shown[m.name] = m.active_workspace.id end end
  end)
  return { home = home, shown = shown }
end
local function rehome(snap)
  local focused = (hl.get_active_monitor() or {}).name
  for id, name in pairs(snap.home) do
    local ws = hl.get_workspace(id)
    if ws and ws.monitor and ws.monitor.name ~= name and hl.get_monitor(name) then
      hl.dispatch(hl.dsp.workspace.move({ workspace = id, monitor = name }))
    end
  end
  for name, id in pairs(snap.shown) do
    local m = hl.get_monitor(name)
    if m and m.active_workspace and m.active_workspace.id ~= id and name ~= focused then hl.dispatch(hl.dsp.focus({ workspace = id })) end
  end
  if focused and snap.shown[focused] then hl.dispatch(hl.dsp.focus({ workspace = snap.shown[focused] })) end
  adopt_all()
end
local snap0 = snapshot()
hl.on("config.reloaded", function() hl.timer(function() local ok, err = pcall(gather); pcall(rehome, snap0); pin_ws(); if not ok then error(err) end end, { timeout = 300, type = "oneshot" }) end) -- re-homing lands after the event

---------------- env ----------------
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Adwaita") -- plain arrow; unset = Hyprland-logo fallback
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
hl.env("QT_QPA_PLATFORMTHEME_QT6", "gtk3")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

---------------- shell: Dux 1.6.2, "dms" (DankMaterialShell until 2.0) ----------------
-- when the shell crashes dms ends with it (pkgs/dms-shell.nix), and nothing else restarts them: no bar, launcher, lock or wallpaper until the next login
-- Hyprland may not answer for a while at a slow first start (a USB stick, no graphics card): only a minute of silence means it is gone
local keep_bar = [[n=0; while [ -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]; do
  if hyprctl version >/dev/null 2>&1; then n=0
    pgrep -fx "[^ ]*dms run( .*)?" >/dev/null || { pkill -f "[q]uickshell -p [^ ]*/danklinux-shell/"; QS_DISABLE_CRASH_HANDLER=1 dms run; }
  else n=$((n + 1)); [ $n -lt 20 ] || break; fi
  sleep 3; done]]
hl.on("hyprland.start", function()
  -- since NixOS 26.11 the portal (dark mode for apps, file pickers, screen sharing) runs only inside graphical-session.target.
  -- Stop first: a target left over from the last login still has that login's display
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP; systemctl --user stop yotland-session.target; systemctl --user start yotland-session.target")
  hl.exec_cmd("echo Xft.dpi: " .. math.floor(96 * (tonumber(host.scale) or 1) + 0.5) .. " | xrdb -merge") -- pairs with xwayland.force_zero_scaling
  -- adopt the keyring GDM's PAM unlocked at login; else it dies and Vivaldi dbus-spawns a locked one → password prompt
  hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
  if part("bar") then hl.exec_cmd(base .. "/bin/dms-design; " .. bar_screen .. "; " .. keep_bar) end -- tokens → DMS settings first
  if part("leader") then hl.exec_cmd("qs -p " .. arp_shell .. " -n -d") end -- leader popup (M-space) + M-/ key sheet
  -- first login only: where to start
  hl.exec_cmd(base .. "/bin/welcome " .. (part("leader")
    and sh_q((set.tap_super == false and "Super+Space" or "Tap Super") .. " for the menu.") .. " 'Super+/ shows every key.' " .. sh_q("qs ipc -p " .. arp_shell .. " call apgo sheet")
    or "'Super+Enter opens a terminal.' 'Super+D opens the launcher.'"))
  if part("wallpaper") then hl.exec_cmd(base .. "/bin/wallpaper" .. (host.software and " still" or "")) end -- the last pick; its shelf waits, shut: Super+W opens it at once
  hl.exec_cmd("ws-names-watch") -- workspace names synced from other hosts → apply live
end)

-- systemd env heal: every Hyprland start imports its WAYLAND_DISPLAY into systemd, so a nested test instance left
-- behind hijacks it and the portal can no longer open a display. A reload puts this instance's values back.
local env_heal = [[systemctl --user show-environment | grep -qx "WAYLAND_DISPLAY=$WAYLAND_DISPLAY" || {
  dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP
  systemctl --user reset-failed xdg-desktop-portal-gtk xdg-desktop-portal-hyprland; }]]
hl.on("config.reloaded", function() hl.exec_cmd(env_heal) end)
-- light/dark switch reloads the config: DMS holds one alpha for both modes → write it again for this one (sync itself never reloads)
hl.on("config.reloaded", function() hl.exec_cmd("sleep 0.5; " .. base .. "/bin/glass-level sync >/dev/null") end)

-- DMS writes these on first run; absent until then, so don't hard-fail
for _, m in ipairs({ "dms.colors", "dms.layout", "dms.outputs" }) do pcall(require, m) end

hl.layer_rule({ name = "dms-glass", match = { namespace = "^dms:.*" }, no_anim = true, blur = true, ignore_alpha = 0.05 }) -- rules full-match: "^dms" alone never matched
hl.layer_rule({ name = "dock", match = { namespace = "^dock-icons$" }, no_anim = true }) -- blur only where the shell asks: under a shelf (bars set ground shelf)
hl.layer_rule({ name = "dock-plain", match = { namespace = "^dms:dock$" }, blur = false }) -- its name until 2026-12-27: a shell not restarted since
hl.layer_rule({ name = "plain-bar", match = { namespace = "^bar-plain$" }, no_anim = true }) -- bars style plain: no blur, the scrim is a gradient
hl.layer_rule({ name = "cheatsheet-glass", match = { namespace = "^yotland:.*$" }, no_anim = true, blur = true, ignore_alpha = 0.05 }) -- menu + M-/ sheet
hl.layer_rule({ name = "todo-plain", match = { namespace = "^yotland:todo$" }, blur = false }) -- its shade fades out sideways: blurred, the wallpaper had a hard line where the shade ends
hl.layer_rule({ name = "wipe-plain", match = { namespace = "^yotland:wipe$" }, blur = false }) -- a still of the screen (dms-glass-wipe.patch)
hl.layer_rule({ name = "overview-plain", match = { namespace = "^yotland:overview$" }, blur = false }) -- it covers everything; blurring a large screen behind it costs 50-100 ms a frame on a laptop
hl.layer_rule({ name = "wallpaper-noanim", match = { namespace = "^(neowall.*|mpvpaper|wallpaper.*)$" }, no_anim = true }) -- neowall abort → layer unmap fade snapshot → Hyprland 0.56.2 assert in beginSimple → crash → safe mode
local _, glass
if part("glass") then _, glass = pcall(require, "glass") end -- liquid glass plugin (glass.lua); above rules stay as fallback if it's absent

---------------- look: calm glass ----------------
hl.config({
  general = {
    gaps_in = 4,  -- defaults; `gaps` below overrides from saved state
    gaps_out = 10,
    border_size = 1, -- focus = hairline + deeper shadow (macOS), no accent colour
    col = {
      active_border   = rgba(c.fg, "59"),
      inactive_border = rgba(c.fg, "14"),
    },
    resize_on_border = true,
    layout = part("layout") and "lua:tabstack" or "dwindle", -- ours, below; the only one, on every ws
  },
  dwindle = { preserve_split = true },
  decoration = {
    rounding = ui.radius, -- = DMS cornerRadius (bar pills, popouts)
    rounding_power = 2,
    active_opacity = 1.0,
    inactive_opacity = 0.94,
    dim_special = 0, -- scratch layer: windows below stay bright
    shadow = { enabled = true, range = 22, render_power = 3, color = 0x99000000, color_inactive = 0x33000000 },
    blur = {
      enabled = true,
      size = 9, -- wider not more passes: same GPU cost (light profile = 2 passes)
      passes = 3,
      vibrancy = 0.25,
      new_optimizations = true,
      popups = true,
      input_methods = true, input_methods_ignorealpha = 0.3, -- a small window at the caret: input methods, dictation
    },
  },
  animations = { enabled = true },
  cursor = { no_hardware_cursors = 1 }, -- hw cursor plane left a frozen ghost cursor (PRIME)
  misc = {
    force_default_wallpaper = 0,
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    background_color = "rgb(1c2330)", -- seen only without a wallpaper
    lockdead_screen_delay = 5000, -- a slow computer takes over a second to draw the lock screen; until then Hyprland says it died
    focus_on_activate = true, -- app "activate" requests (e.g. VSCode reopening an already-open folder) switch focus
    allow_session_lock_restore = true, -- DMS (locker) died while locked → stuck dead lock; lets a restarted DMS re-take the lock
  },
  ecosystem = { no_update_news = true }, -- "Hyprland updated … rebuild your plugins": the flake pins all of it
  xwayland = { force_zero_scaling = true }, -- X apps render at native res, not blurry-upscaled at 1.25; DPI via Xft.dpi below
  binds = { movefocus_cycles_groupfirst = true }, -- h/l walk tabs, then on to the neighbour window
  input = {
    kb_layout = host.kb,
    kb_options = host.kb_options,
    follow_mouse = 1,
    special_fallthrough = true, -- floating-only special ws (scratch) does not block clicks on the ws below
  },
})

---------------- tabs (native groups) ----------------
-- tabs in one frame with the window (glass.lua › CASE): glass-tabs draws the hairline around both, in general.col's colours. The
-- window's own then has α 0, and two different greys, because Hyprland times the focus fade by this colour changing.
local cased = type(glass) == "table" and glass.cased
hl.config({
  group = {
    col = {
      border_active   = cased and "rgba(ffffff00)" or rgba(c.fg, "59"),
      border_inactive = cased and "rgba(00000000)" or rgba(c.fg, "14"),
    },
    auto_group = part("layout"), -- new windows join the focused group (tabs by default, see hook below)
    drag_into_group = 2, -- tab in by dropping on the tab bar only: body drops re-slot (tabstack col_drop)
    groupbar = hl.plugin.glass_tabs and {} or { -- glass-tabs (glass.lua) paints the bar itself
      enabled = true,
      disable_when_only = true, -- 0.56: no bar on a single tab
      render_titles = true,
      font_family = ui.font .. ", JetBrainsMono Nerd Font Propo", -- Propo: icon glyphs in titles (VSCode 󰨞) get true widths
      font_size = ui.text, -- = DMS bar pill text (dms-design)
      font_weight_active = "medium",
      font_weight_inactive = "normal",
      height = ui.tab,
      gradients = true,
      -- sit flush on the border, top corners rounded like the window: bar + window read as one tab stack
      gaps_out = 0,
      gaps_in = 2,
      keep_upper_gap = false,
      rounding = ui.radius,
      round_only_edges = true,
      gradient_rounding = ui.radius,
      gradient_round_only_edges = true,
      blur = true,
      indicator_height = 0,
      text_color = rgba(c.fg),
      text_color_inactive = rgba(c.fg, "a6"), -- ≈ Apple secondary label
      col = {
        active   = rgba(c.tab_on, "e6"), -- selected tab = lighter neutral (Safari), not accent
        inactive = rgba(c.tab, "b3"),
      },
    },
  },
})

-- Tabs by default: a new window never reflows the layout, it opens as a tab on the focused window.
-- Every tiled window is a group (1 tab = no bar, disable_when_only) → auto_group always has a target.
-- Sweep on open/reload re-groups windows split out (leader w o, M-t) so the next open tabs onto them too.
-- Limit: windows opened silently on an unfocused workspace don't join (auto_group follows focus).
local no_tab = { ["gcr-prompter"] = true, ["Gcr-prompter"] = true }
local function tabify(w)
  if not part("layout") then return end
  local ws = w and w.workspace
  if not ws or ws.id < 1 then return end -- special ws
  if w.floating or w.pinned or w.group or no_tab[w.class] then return end
  pcall(hl.dispatch, hl.dsp.group.toggle({ window = w }))
end
local function tabify_ws(id) for _, o in ipairs(hl.get_workspace_windows(id) or {}) do tabify(o) end end
hl.on("window.open", function(w)
  tabify(w)
  if w and w.workspace then tabify_ws(w.workspace.id) end
end)
hl.on("config.reloaded", function() for _, ws in ipairs(hl.get_workspaces() or {}) do tabify_ws(ws.id) end end)

-- light render profile (yotland.host.profile = "light"): for weak integrated GPUs at high resolution, where blur on
-- every inactive window + 3 passes + shadows pins the GPU and animations crawl.
-- "software" (virtual machines without a GPU): no blur, no shadow, no animations.
if host.software then
  hl.config({ decoration = { inactive_opacity = 1.0, shadow = { enabled = false }, blur = { enabled = false } }, animations = { enabled = false } })
  -- without a GPU a new layer (launcher, popup) can stay undrawn until the next input event → act out a few: the pointer
  -- "moves" to where it is
  hl.on("layer.opened", function()
    for _, ms in ipairs({ 50, 200, 500, 1000, 2000 }) do
      hl.timer(function() local at = hl.get_cursor_pos(); if at then hl.dispatch(hl.dsp.cursor.move({ x = at.x, y = at.y })) end end, { timeout = ms, type = "oneshot" })
    end
  end)
elseif host.light then
  hl.config({ decoration = { inactive_opacity = 1.0, shadow = { enabled = false }, blur = { passes = 2, vibrancy = 0 } } })
end
-- light-mode frost = Apple/WinUI recipe (apple.com saturate(180%) blur(20px) over rgba(250,250,252,.8);
-- acrylic blur 30, sat 1.25, noise 2%): heavy blur (no shapes survive) + saturated backdrop so wallpaper hue tints the white.
-- Overrides the light profile's 2 passes: wallpaper blur is cached (new_optimizations), wallpick stands still when covered.
-- The glass slider moves it too: at clear the picture itself, only blurred, the same from both sides; then light glass
-- brightens what is behind it, so it needs little white, and dark glass leaves it as it is.
local function blur_glass()
  if host.software then return end -- no GPU: no blur worth its time
  local f = io.open(state_dir .. "/glass-level", "r")
  local level = f and tonumber(f:read("l") or "") or 0.5; if f then f:close() end
  local t = math.max(0, math.min(1, level / 0.35))
  local mix = function(clear, tinted) return clear + (tinted - clear) * t end
  hl.config({ decoration = { blur = {
    size = 12, passes = c.light and 3 or nil,
    brightness = mix(1.0, c.light and 1.25 or 1.0), contrast = mix(1.0, c.light and 0.9 or 0.95),
    vibrancy = mix(0.2, 0.35), vibrancy_darkness = mix(0, c.light and 0.2 or 0), noise = mix(0, 0.015),
  } } })
end
blur_glass()
-- bin/glass-level calls this at every step of the slider. No reload: that comes too late, shuts an open menu and forgets the undo steps
function YOT_GLASS() blur_glass(); if type(glass) == "table" and glass.follow then glass.follow() end end

---------------- animations ----------------
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
-- top speed: beziers only (springs run on physics, ignore speed). speed unit = 100ms
hl.animation({ leaf = "global",     enabled = true, speed = 1.5, bezier = "easeOutQuint" }) -- was 10 (1s!) for every leaf not set below
hl.curve("settle", { type = "bezier", points = { { 0.22, 0.9 }, { 0.3, 1 } } }) -- a window comes and goes like a thing with weight (2026-12-29: 0.12 s was a blink)
hl.animation({ leaf = "windows",    enabled = true, speed = 2.6, bezier = "settle" }) -- incl. windowsMove → scratch glides
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 3.4, bezier = "settle", style = "popin 94%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "settle", style = "popin 95%" })
hl.animation({ leaf = "border",     enabled = true, speed = 1,   bezier = "easeOutQuint" })
hl.animation({ leaf = "fade",       enabled = true, speed = 2.6, bezier = "settle" })
local function slide_workspaces() hl.animation({ leaf = "workspaces", enabled = true, speed = 3.2, bezier = "settle", style = "slide" }) end -- side to side
slide_workspaces()

-- live gaps per workspace, split per axis: v = top/bottom, h = left/right; inner (between windows) tracks outer at half rate.
-- zoom keys touch the focused ws only → hl.workspace_rule gaps (merges into that ws's rule); the rest keep base.
-- persisted per host in ~/.local/state/yotland/gaps, one line per ws: "<ws> <in_v> <out_v> <in_h> <out_h>";
-- a line without <ws> = base (legacy global state, else host default). Since DMS wallpaper/theme changes rewrite
-- dms/colors.lua and reload the whole config
local gaps_path = state_dir .. "/gaps"
local GAPS0 = host.gaps
local gaps = (function() -- selector ("3", "special:scratch") → g; [""] = base
  local t = {}
  local f = io.open(gaps_path, "r")
  for line in (f and f:read("*a") or ""):gmatch("[^\n]+") do
    local ws, rest = line:match("^(%S*%a%S*)%s+(.*)$") -- named selector
    local n = {}
    for x in (rest or line):gmatch("%d+") do n[#n + 1] = tonumber(x) end
    if not ws and #n == 5 then ws = tostring(table.remove(n, 1)) end
    if #n == 4 then t[ws or ""] = { iv = n[1], v = n[2], ih = n[3], h = n[4] }
    elseif #n >= 2 and not ws then t[""] = { iv = n[1], v = n[2], ih = n[1], h = n[3] or n[2] } end
  end
  if f then f:close() end
  t[""] = t[""] or { iv = GAPS0.iv, v = GAPS0.v, ih = GAPS0.ih, h = GAPS0.h }
  return t
end)()
-- the gap on the bar's side. Small: as wide as at the other end, measured from the bar. Large: the bar counts towards it, so top and bottom look alike from
-- the screen's edges. In between it eases over (smoothstep, EVEN[1] → EVEN[2]), so every step of the keys moves both ends
local bar_space = function() return part("bar") and ui.edge + ui.bar or 0 end
local BAR = bar_space()
local function bar_low() -- `bars edge bottom`; the shell keeps it: 0 top, 1 bottom
  local f = io.open((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/DankMaterialShell/settings.json", "r")
  local s = f and f:read("*a") or ""; if f then f:close() end
  return s:match('"barConfigs".-"position"%s*:%s*(%d)') == "1"
end
local LOW = bar_low()
local function css(v, h) return { top = v, right = h, bottom = v, left = h } end
local EVEN = { 12, 82 }
local function at_the_bar(v, bar)
  local t = math.max(0, math.min(1, (v - EVEN[1]) / math.max(EVEN[2] - EVEN[1], 2 * bar))) -- long enough that it never stands still
  return math.floor(v - bar * t * t * (3 - 2 * t) + 0.5)
end
-- the dock, shown by hand over windows (M-n, bin/bars): they make room if the gap below is too small for it, and take it back. sel → true.
-- Kept outside the config, which is read anew after every change of wallpaper
local room_path = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/yotland-dock"
local room = {}
do
  local f = io.open(room_path, "r")
  for sel in (f and f:read("*a") or ""):gmatch("[^\n]+") do room[sel] = true end
  if f then f:close() end
end
-- as much air over the icons as under them (bin/dms-design: margin + gap + lift). 2 less: an icon stands a pixel low in its box, a window has a border.
-- 66 for icons of 38: set by hand and measured on the screen, 2026-12-30
local function dock_room() return ui.dock + 2 * (ui.lift + math.max(2, ui.lift - 7) + 2) - 2 end
local function outer(v, h, sel)
  local at_bar = at_the_bar(v, BAR)
  local below = LOW and at_bar or v
  if room[sel] then below = math.max(below, dock_room() + (LOW and BAR or 0)) end
  return { top = LOW and v or at_bar, right = h, bottom = below, left = h }
end
local function ws_sel(ws) return ws and (ws.id > 0 and tostring(ws.id) or ws.name) end
local function apply_gaps(sel)
  local g = gaps[sel] or gaps[""]
  if sel == "" then
    hl.config({ general = { gaps_in = css(g.iv, g.ih), gaps_out = outer(g.v, g.h) } })
  else
    hl.workspace_rule({ workspace = sel, gaps_in = css(g.iv, g.ih), gaps_out = outer(g.v, g.h, sel) })
  end
end
for sel in pairs(gaps) do apply_gaps(sel) end
for sel in pairs(room) do apply_gaps(sel) end
function yotland_dock(on)
  local ws = hl.get_active_workspace()
  local sel = ws_sel(ws)
  on = on and #(ws and hl.get_workspace_windows(ws.id) or {}) > 0 -- none there: it is out by itself, and goes when one opens
  if not sel or (room[sel] or false) == on then return end
  room[sel] = on or nil
  local f = io.open(room_path, "w")
  if f then for k in pairs(room) do f:write(k, "\n") end f:close() end
  apply_gaps(sel)
end
-- another size (bin/design, bin/ui-size): tabs, corners and the bar's share of the top gap, in place. A reload would shut open menus
function yotland_size()
  for k, v in pairs(dofile(root .. "/hypr/design.lua")) do ui[k] = v end
  BAR, LOW = bar_space(), bar_low()
  local case = type(glass) == "table" and glass.cased
  hl.config({ decoration = { rounding = ui.radius }, group = { groupbar = { height = ui.tab + (case and 2 * ui.edge or 0),
    font_size = ui.text, rounding = ui.radius, gradient_rounding = ui.radius } } })
  if hl.plugin.glass_tabs and hl.plugin.glass_tabs.font then hl.plugin.glass_tabs.font(ui.font, ui.text) end
  for sel in pairs(gaps) do apply_gaps(sel) end
  for sel in pairs(room) do apply_gaps(sel) end
end
-- ws id → { out = css, gin = css } for lua layouts (tabstack budgets gaps itself)
local function ws_gaps(id)
  local g = gaps[tostring(id)] or gaps[""]
  return { out = outer(g.v, g.h, tostring(id)), gin = css(g.iv, g.ih) }
end
local function save_gaps()
  pcall(os.execute, "mkdir -p '" .. state_dir .. "'")
  local f = io.open(gaps_path .. ".tmp", "w")
  if not f then return end
  local b = gaps[""]
  f:write(b.iv, " ", b.v, " ", b.ih, " ", b.h, "\n")
  for k, x in pairs(gaps) do if k ~= "" then f:write(k, " ", x.iv, " ", x.v, " ", x.ih, " ", x.h, "\n") end end
  f:close()
  os.rename(gaps_path .. ".tmp", gaps_path)
end
local save_gen = 0 -- write once things settle (a mouse drag sets gaps every frame)
local function save_later()
  save_gen = save_gen + 1
  local my = save_gen
  hl.timer(function() if my == save_gen then save_gaps() end end, { timeout = 500, type = "oneshot" })
end
-- ws: default the focused one
local function set_gaps(g, ws)
  ws = ws or hl.get_active_workspace()
  local sel = ws_sel(ws)
  if not sel then return end
  gaps[sel] = g
  if sel ~= "" then pin_ws() end
  apply_gaps(sel)
  save_later()
end
-- tabstack: mouse drag on an outer edge → that ws's outer gaps (inner stay). Called from inside the layout
-- callback → collect, apply next tick (a rule from in there would re-enter the layout); whole px only, rest carried
local drag = { id = nil, v = 0, h = 0, armed = false }
local function gap_drag(id, dv, dh)
  if drag.id ~= id then drag.v, drag.h = 0, 0 end
  drag.id, drag.v, drag.h = id, drag.v + dv, drag.h + dh
  if drag.armed then return end
  drag.armed = true
  hl.timer(function()
    drag.armed = false
    local ws = hl.get_workspace(drag.id)
    if not ws then return end
    local cur = gaps[ws_sel(ws)] or gaps[""]
    local iv = drag.v >= 0 and math.floor(drag.v) or math.ceil(drag.v)
    local ih = drag.h >= 0 and math.floor(drag.h) or math.ceil(drag.h)
    drag.v, drag.h = drag.v - iv, drag.h - ih
    if iv == 0 and ih == 0 then return end
    set_gaps({ iv = cur.iv, ih = cur.ih, v = math.max(0, cur.v + iv), h = math.max(0, cur.h + ih) }, ws)
  end, { timeout = 1, type = "oneshot" })
end
-- dv / dh: outer step per axis; inner steps half
local function nudge_gaps(dv, dh)
  return function()
    local cur = gaps[ws_sel(hl.get_active_workspace()) or ""] or gaps[""]
    local z = function(x) return math.max(0, x) end
    set_gaps({ v = z(cur.v + dv), iv = z(cur.iv + dv // 2), h = z(cur.h + dh), ih = z(cur.ih + dh // 2) })
  end
end
local function reset_gaps() set_gaps({ iv = GAPS0.iv, v = GAPS0.v, ih = GAPS0.ih, h = GAPS0.h }) end
-- M-S-m gapless: this ws's gaps → 0; again → what they were (default after a reload)
local gaps_before = {}
local function gapless()
  local sel = ws_sel(hl.get_active_workspace()) or ""
  local cur = gaps[sel] or gaps[""]
  if cur.v == 0 and cur.h == 0 then return set_gaps(gaps_before[sel] or { iv = GAPS0.iv, v = GAPS0.v, ih = GAPS0.ih, h = GAPS0.h }) end
  gaps_before[sel] = cur
  set_gaps({ iv = 0, v = 0, ih = 0, h = 0 })
end
---------------- layout: Tabstack (tabstack/layout.lua) ----------------
-- default on every ws: weighted columns, tabs join sideways / split down, drag to re-slot or resize.
local tabstack, scratch
-- M-`: the windows step aside (aside.lua)
local aside = require("aside")({ state_dir = state_dir, place = function(id) tabstack.place(id) end,
  bar = function(w) return type(scratch.debug) == "table" and scratch.debug.bar(w) or 0 end })
tabstack = dofile(tabstack_dir .. "/layout.lua")(state_dir, ws_gaps, gap_drag, aside.parked)
local free = dofile(root .. "/hypr/free.lua")({ layout = tabstack, area = function(m) -- the screen under the bar, a margin round it
  local r, p = m.reserved or {}, 36
  local x, y = m.x + (r.left or 0) + p, m.y + (r.top or 0) + p / 2
  return { x = x, y = y, w = m.width / m.scale - (r.left or 0) - (r.right or 0) - 2 * p, h = m.height / m.scale - (r.top or 0) - (r.bottom or 0) - 1.5 * p }
end })

---------------- keys ----------------
-- One table → binds + Super+/ cheatsheet (keys.lua writes its data on reload, so they can't drift).
-- Emacs notation: M Super · S Shift · C Ctrl · A Alt. Roles: M go · M-S move/send · M-C tabs / workspace → monitor.
-- M-S-n (arpeggio/shell) sends a name → "<label> <name>" (id 1 "code" → "0 code"); empty → just the label. The bar shell's own dialog: "<id> <name>".
-- …and persists the result; applied at start/reload since rules' default_name only hits new workspaces
local rename = hl.dsp.workspace.rename
local trim = function(s) return s:match("^%s*(.-)%s*$") end
hl.dsp.workspace.rename = function(o)
  if type(o) == "table" and type(o.name) == "string" then
    local ws = o.workspace
    local id = tonumber(type(ws) == "table" and ws.id or ws)
      or (ws == nil and (hl.get_active_workspace() or {}).id)
    local n, l = trim(o.name), id and label(id)
    local d, rest = n:match("^(%d+)%s*(.*)$")
    if id and d and tonumber(d) == id then n = trim(rest) end -- DMS's "<id> " prefix
    if l then
      if n == l then n = "" elseif n:sub(1, #l + 1) == l .. " " then n = trim(n:sub(#l + 2)) end
      n = n == "" and l or (l .. " " .. n)
    end
    o.name = n
    if l then pcall(names.set, id, n) end -- a stray has no name to keep
  end
  return rename(o)
end
local function apply_names()
  local t = names.load()
  for i = 1, WS do if hl.get_workspace(i) then pcall(hl.dispatch, rename({ workspace = i, name = t[tostring(i)] or label(i) })) end end -- skip not-yet-created (start-up warns)
end
yotland_apply_names = apply_names -- global: ws-names-watch runs `hyprctl eval 'yotland_apply_names()'` when a peer syncs names
hl.on("hyprland.start", apply_names)
hl.on("config.reloaded", apply_names)

local function overlaps(a0, a1, b0, b1) return a0 < b1 and b0 < a1 end

-- dwindle (layout part off) M-S-j/k with nothing above/below: side-by-side → stacked (togglesplit; swapsplit if we'd land on the wrong side).
local function neighbour(w, dir) -- tiled window on w's workspace in direction dir
  for _, o in ipairs(hl.get_workspace_windows(w.workspace.id)) do
    if o.address ~= w.address and not o.floating then
      local ox, oy = overlaps(w.at.x, w.at.x + w.size.x, o.at.x, o.at.x + o.size.x), overlaps(w.at.y, w.at.y + w.size.y, o.at.y, o.at.y + o.size.y)
      if (dir == "up" and ox and o.at.y < w.at.y) or (dir == "down" and ox and o.at.y > w.at.y)
        or (dir == "left" and oy and o.at.x < w.at.x) or (dir == "right" and oy and o.at.x > w.at.x) then return o end
    end
  end
end
local function stack_move(dir, plain)
  return function()
    local w = hl.get_active_window()
    if not w or w.floating or part("layout") or neighbour(w, dir) then return hl.dispatch(plain) end
    local right, left = neighbour(w, "right"), neighbour(w, "left")
    if not right and not left then return end
    hl.dispatch(hl.dsp.layout("togglesplit")) -- left child → top, right child → bottom
    if (dir == "up") == (right == nil) then hl.dispatch(hl.dsp.layout("swapsplit")) end
    hl.dispatch(hl.dsp.layout("splitratio 1 exact")) -- 50/50, else the old width ratio squashes a row
  end
end

-- M-t: loose window → own new stack (several stacks per ws); lone tab → tab every tiled window on the ws into it; stack → ungroup.
-- into_group only joins the *adjacent* window's group, so retry passes as the tiles reflow around the growing group.
local function dir_to(o, g)
  local oy = overlaps(o.at.y, o.at.y + o.size.y, g.at.y, g.at.y + g.size.y)
  local ox = overlaps(o.at.x, o.at.x + o.size.x, g.at.x, g.at.x + g.size.x)
  if oy then return g.at.x < o.at.x and "left" or "right" end
  if ox then return g.at.y < o.at.y and "up" or "down" end
end
local function tab_all()
  local w = hl.get_active_window()
  if not w or w.floating then return end
  if w.group and (w.group.size or 0) > 1 then return hl.dispatch(hl.dsp.group.toggle()) end
  if not w.group then return hl.dispatch(hl.dsp.group.toggle()) end
  for _ = 1, 8 do
    local g = hl.get_window("address:" .. w.address)
    local size = function() return (hl.get_window("address:" .. w.address).group or {}).size or 0 end
    local before, ours = size(), {}
    for _, m in ipairs((g.group or {}).members or {}) do ours[m.address] = true end
    for _, o in ipairs(hl.get_workspace_windows(w.workspace.id)) do
      local d = not o.floating and not ours[o.address] and dir_to(o, g) -- other groups get absorbed too
      if d then
        hl.dispatch(hl.dsp.window.move({ into_group = d, window = "address:" .. o.address }))
      end
    end
    if size() == before then break end
  end
  hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
end

-- M-S-hjkl: tiled → tabstack.move. Floating: h/l inside a tab group reorder the tab first, leave the group only from the edge tab.
-- Without the layout part: dwindle, and j/k with nothing there restacks (stack_move)
local function tab_move(dir)
  local plain = hl.dsp.window.move({ direction = dir, group_aware = true })
  local vert = dir ~= "left" and dir ~= "right" and stack_move(dir, plain)
  return function()
    local w = hl.get_active_window()
    local g = w and w.group
    if part("layout") and w and w.workspace and not w.floating then return tabstack.move(w, dir) end
    if vert then return vert() end
    if not g or (g.size or 0) < 2 then return hl.dispatch(plain) end
    local i
    for k, m in ipairs(g.members or {}) do if m.address == w.address then i = k end end
    local edge = (dir == "left" and i == 1) or (dir == "right" and i == g.size)
    if i == nil or edge then return hl.dispatch(plain) end
    hl.dispatch(hl.dsp.group.move_window({ forward = dir == "right" }))
  end
end

-- Arrival joins the destination's tabs (its last-focused tile, else any tile) instead of splitting off a column.
-- Floating / empty destination → false (caller keeps old behaviour). Grouping after the move: the source is untouched.
local a_of = function(w) return "address:" .. w.address end
local function join(w)
  local ws = w and not w.floating and w.workspace
  if not ws or ws.id < 1 then return false end
  local ok = function(o) return o and o.address ~= w.address and not o.floating and not no_tab[o.class] and o.workspace and o.workspace.id == ws.id end
  local t = hl.get_workspace(ws.id)
  t = t and t.last_window
  if not ok(t) then
    t = nil
    for _, o in ipairs(hl.get_workspace_windows(ws.id) or {}) do if ok(o) then t = o break end end
  end
  if not t then return false end
  local ta = "address:" .. t.address
  if w.group then hl.dispatch(hl.dsp.group.toggle({ window = a_of(w) })); w = hl.get_window(a_of(w)) end
  if not t.group then hl.dispatch(hl.dsp.group.toggle({ window = ta })) end
  t = hl.get_window(ta)
  if not (t and t.group and w) then return false end
  t.group:add(w)
  return true
end

-- Monitor keys , . follow the layout: , = the screen to the left, else the one above; . = right, else below.
-- Two screens: both keys = the other one, wherever it stands. Native "l" / "r" find nothing when screens are stacked. Pure: mons = { name, x, y, width, height, scale }.
local function mon_toward(mons, cur, back)
  local mid = function(m) return m.x + m.width / m.scale / 2, m.y + m.height / m.scale / 2 end
  local others = {}
  for _, m in ipairs(mons) do if m.name ~= cur.name and m.name ~= "FALLBACK" then others[#others + 1] = m.name end end
  if #others == 1 then return others[1] end
  local cx, cy = mid(cur)
  local best = {} -- axis → { dist, name }
  for _, m in ipairs(mons) do
    local mx, my = mid(m)
    local dx, dy = mx - cx, my - cy
    local axis, d = "x", dx
    if math.abs(dy) > math.abs(dx) then axis, d = "y", dy end
    if m.name ~= cur.name and m.name ~= "FALLBACK" and (d < 0) == back and d ~= 0 then
      if not best[axis] or math.abs(d) < best[axis][1] then best[axis] = { math.abs(d), m.name } end
    end
  end
  return (best.x or best.y or {})[2]
end
-- mon_step(back) → monitor name | nil, resolved at key press; on_mon wraps a dispatcher builder with it
local function mon_step(back)
  return function()
    local cur = hl.get_active_monitor()
    return cur and mon_toward(hl.get_monitors() or {}, cur, back)
  end
end
local function on_mon(back, dsp)
  return function()
    local name = mon_step(back)()
    if name then hl.dispatch(dsp(name)) end
  end
end

-- Sends (M-S-ws / M-S-, .) move one window: native movewindow takes the whole tab group, so pop the tab out first.
-- Lone tab (every tile is a 1-group) moves as is: dissolving it re-added its target → tabstack re-slotted it
-- (drop) and the next window opened there couldn't tab onto it. Popped tab: tabstack.leaving keeps it from
-- taking a column here on its way out, then it's re-grouped there. to = { workspace = n } | { monitor = d }; stay.
local function send(to)
  return function()
    local mon = to.monitor
    if type(mon) == "function" then mon = mon(); if not mon then return end end
    local w = to.window and hl.get_window("address:" .. to.window) or not to.window and hl.get_active_window()
    if not w then return end
    local a = "address:" .. w.address
    local pop = w.group and (w.group.size or 0) > 1
    if pop then
      tabstack.leaving(w)
      hl.dispatch(hl.dsp.window.move({ out_of_group = true, window = a }))
    end
    hl.dispatch(hl.dsp.window.move({ workspace = to.workspace, monitor = mon, follow = false, window = a }))
    if not join(hl.get_window(a)) and pop then tabify(hl.get_window(a)) end
  end
end
yotland_send = function(address, id) send({ workspace = id, window = address })() end -- global: overview drags a window to another workspace

-- M-Tab / M-S-Tab: next / previous window on this workspace, every tab counted. Order: left → right, top → bottom,
-- tabs in bar order, floating last; wraps. Previous workspace = leader Tab Tab.
local function cycle(step)
  return function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local seen, units = {}, {}
    for _, o in ipairs(hl.get_workspace_windows(ws.id)) do
      if not seen[o.address] then
        local tabs = o.group and o.group.members
        tabs = tabs and #tabs > 0 and tabs or { o }
        for _, m in ipairs(tabs) do seen[m.address] = true end
        units[#units + 1] = { key = { o.floating and 1 or 0, o.at.x, o.at.y }, id = o.address, tabs = tabs }
      end
    end
    table.sort(units, function(a, b)
      for i = 1, 3 do if a.key[i] ~= b.key[i] then return a.key[i] < b.key[i] end end
      return a.id < b.id
    end)
    local list = {}
    for _, u in ipairs(units) do for _, m in ipairs(u.tabs) do list[#list + 1] = m.address end end
    if #list == 0 then return end
    local cur, i = (hl.get_active_window() or {}).address, nil
    for k, a in ipairs(list) do if a == cur then i = k end end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. list[i and (i - 1 + step) % #list + 1 or 1] }))
  end
end

-- scratch layer (tabstack/drawers.lua): 5 snap slots + drop-down terminal. Broken file → no-op stubs, keymap survives
scratch = (function()
  local ok, m = pcall(function()
    local drawers = dofile(tabstack_dir .. "/drawers.lua")
    drawers().SOLO_PAT = { "^app%.zen_browser%.zen", "^webapp%-", "^chrome%-" } -- browsers open on the workspace, not in a slot
    return drawers({ terminal = terminal, tab_move = tab_move })
  end)
  if ok then return m end
  broken("drawers.lua", m)
  return setmetatable({}, { __index = function() return function() return function() end end end })
end)()

-- M-- / M-= family: floating window focused → resize just it (around its slot); else gaps as before
-- tabstack shares h over n+1 equal gaps → step h by dh·(n+1)/2 so every gap moves dh, like top/bottom.
-- Held = one glide: starts at the press, speeds up, runs out softly after the key is let go. Steps with every key repeat hopped:
-- a jump, the keyboard's pause, then 25 small starts and stops a second.
local GLIDE = { tick = 8, slow = 50, fast = 190, up = 450, down = 130, tap = 5 } -- ms · px a second · ms to full speed · ms to stand still · px of one short press
local glide = { on = false }
local function glide_tick()
  if not glide.on then return end
  local g, dt = glide, GLIDE.tick -- counted, not measured: Lua here has no clock finer than a second
  g.now = g.now + dt
  if g.held and g.now - g.seen > (g.again and 160 or 900) then g.held = false end -- the release never came (another screen, a lock)
  if g.held then g.speed = math.min(GLIDE.fast, g.speed + (GLIDE.fast - GLIDE.slow) * dt / GLIDE.up)
  elseif math.abs(g.gone) >= GLIDE.tap then g.speed = g.speed - g.top * dt / GLIDE.down
  end
  if g.held then g.top = g.speed end
  if g.speed <= 0 then g.on = false; return end
  g.gone = g.gone + g.speed * dt / 1000
  local ws = hl.get_workspace(g.ws)
  if not ws then g.on = false; return end
  local put = function(from, dir, k) return math.max(0, math.floor(from + dir * g.gone * k + 0.5)) end
  local x = { v = put(g.from.v, g.dv, 1), iv = put(g.from.iv, g.dv, .5), h = put(g.from.h, g.dh, g.k), ih = put(g.from.ih, g.dh, g.k / 2) }
  if x.v ~= g.last.v or x.iv ~= g.last.iv or x.h ~= g.last.h or x.ih ~= g.last.ih then g.last = x; set_gaps(x, ws) end
  g.timer = hl.timer(glide_tick, { timeout = GLIDE.tick, type = "oneshot" }) -- kept: a timer nobody holds is collected
end
local function zoom(dv, dh)
  return function()
    local w = hl.get_active_window()
    if w and w.floating and (w.fullscreen or 0) == 0 then return scratch.grow(w, -dh * 10, -dv * 10) end
    local ws = hl.get_active_workspace()
    if not ws then return end
    local sv, sh = dv > 0 and 1 or dv < 0 and -1 or 0, dh > 0 and 1 or dh < 0 and -1 or 0
    if glide.on and glide.held and glide.dv == sv and glide.dh == sh and glide.ws == ws.id then glide.seen, glide.again = glide.now, true; return end
    local running, n, cur = glide.on, part("layout") and tabstack.ncols(ws.id) or 0, gaps[ws_sel(ws)] or gaps[""]
    glide = { on = true, held = true, ws = ws.id, dv = sv, dh = sh, k = n > 1 and tabstack.sides(n) / 2 or 1, from = { v = cur.v, iv = cur.iv, h = cur.h, ih = cur.ih }, last = cur,
      gone = 0, speed = GLIDE.slow, top = GLIDE.slow, now = 0, seen = 0, timer = glide.timer }
    if not running then glide_tick() end
  end
end

-- A video in its tile: sync_fullscreen off → the app's own fullscreen only tells the client, the window keeps its tile.
-- Leaving fullscreen in the app (Esc) ends it. window.fullscreen does not fire for client-only changes → poll while one is tracked.
local tile_fs_state = {} -- address → true
local tile_watch_gen, tile_timer = 0, nil  -- tile_timer: keeps the pending timer referenced (unreferenced → collected, never fires)
local function tile_sync(addr, v)
  hl.dispatch(hl.dsp.window.set_prop({ prop = "sync_fullscreen", value = v and "1" or "0", window = "address:" .. addr }))
end
local function tile_track(addr) -- (re)starts the poll; a newer start retires the older chain
  tile_fs_state[addr] = true
  tile_watch_gen = tile_watch_gen + 1
  local gen = tile_watch_gen
  local function tick()
    if gen ~= tile_watch_gen then return end
    local keep = {}
    for a in pairs(tile_fs_state) do
      local w = hl.get_window("address:" .. a)
      if w then
        if (w.fullscreen_client or 0) ~= 2 or (w.fullscreen or 0) ~= 0 then tile_sync(a, true) else keep[a] = true end
      end
    end
    tile_fs_state = keep
    if next(keep) then tile_timer = hl.timer(tick, { timeout = 300, type = "oneshot" }) end
  end
  tile_timer = hl.timer(tick, { timeout = 300, type = "oneshot" })
end
-- M-f, i3 semantics: toggles only the WM side. App put itself fullscreen (YouTube) → M-f drops it into its
-- tile with the video still filling it; M-f again → full monitor; Esc in the app leaves. A window that M-f
-- itself fullscreened just toggles back (wm_fs_owned), as before.
local wm_fs_owned = {}
hl.on("window.fullscreen", function(w) if w and (w.fullscreen or 0) == 0 then wm_fs_owned[w.address] = nil end end)
local function wm_fs(test_addr) -- test_addr: debug only
  local w = test_addr and hl.get_window("address:" .. test_addr) or not test_addr and hl.get_active_window()
  if not w then return end
  local a = "address:" .. w.address
  local real, cl = (w.fullscreen or 0) ~= 0, (w.fullscreen_client or 0) == 2
  if real and cl and not wm_fs_owned[w.address] then -- app-initiated → into the tile
    tile_sync(w.address, false)
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = "set", window = a }))
    return tile_track(w.address)
  elseif not real and cl then -- in tile fullscreen → full monitor
    tile_fs_state[w.address] = nil; tile_sync(w.address, true)
    return hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 2, client = 2, action = "set", window = a }))
  end
  hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle", window = a }))
  wm_fs_owned[w.address] = not real or nil
end
-- M-S-f: the video fills its window, in one press; again → back. The page gets its own key for full screen (f: YouTube, Vimeo, Netflix, Twitch, mpv),
-- while sync_fullscreen off keeps the window in its tile
local function video_tile()
  local w = hl.get_active_window()
  if not w then return end
  local a, full = w.address, (w.fullscreen_client or 0) == 2
  if not full then tile_sync(a, false) end
  hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = "f", window = "address:" .. a }))
  if not full then hl.timer(function() tile_track(a) end, { timeout = 1500, type = "oneshot" }) end -- it asks for full screen a moment later; if it never does the poll sets things back
end
yotland_tile_fs = { track = tile_track, sync = tile_sync, wm = wm_fs } -- debug: drive via hyprctl eval
-- reload wipes tile_fs_state but not the window prop → re-adopt windows in tile fullscreen, un-arm the rest
hl.timer(function()
  for _, w in ipairs(hl.get_windows() or {}) do
    if (w.fullscreen or 0) == 0 and (w.fullscreen_client or 0) == 2 then tile_track(w.address)
    else tile_sync(w.address, true) end
  end
end, { timeout = 300, type = "oneshot" })

-- M-←↓↑→: move the border that way: the one on the arrow side, or the far one at the screen edge
-- (→ with a neighbour right = wider, in the last column = narrower). Floating → grows about its slot anchor (← narrower ↓ shorter ↑ taller → wider).
local function size(dir, px)
  local dx = (dir == "r" and px) or (dir == "l" and -px) or 0
  local dy = (dir == "u" and px) or (dir == "d" and -px) or 0
  return function()
    local w = hl.get_active_window()
    if not w or (w.fullscreen or 0) ~= 0 then return end
    if w.floating then return scratch.grow(w, dx, dy) end
    if part("layout") then return hl.dispatch(hl.dsp.layout("nudge " .. dir .. " " .. px)) end
    hl.dispatch(hl.dsp.window.resize({ x = dx, y = -dy, relative = true }))
  end
end

-- M-BackSpace: back to default. Scratch window → its slot's default size; else this ws's columns / rows evenly + gaps
local function reset_size()
  local w = hl.get_active_window()
  if w and w.floating and scratch.is_scratch(w) then return scratch.reset(w) end
  if part("layout") then hl.dispatch(hl.dsp.layout("equalize")) end
end
local function reset_all() reset_size(); reset_gaps() end

-- layoutmsg to tabstack; a floating window, or another layout, gets `alt` instead, or nothing
local function on_col(m, alt)
  return function()
    local w = hl.get_active_window()
    if w and w.floating then return alt and hl.dispatch(alt) end
    if part("layout") then return hl.dispatch(hl.dsp.layout(m)) end
    if alt then hl.dispatch(alt) end
  end
end

-- M-z / M-S-z: the arrangement before this one, on this workspace (columns, order, sizes, tabs)
local function relayout(what)
  return function()
    local ws = hl.get_active_workspace()
    if ws and ws.id > 0 then tabstack[what](ws.id) end
  end
end

-- M-S-q: frozen app → SIGKILL its process (all its windows go)
local function force_kill()
  local w = hl.get_active_window()
  if w and (w.pid or 0) > 1 then hl.exec_cmd("kill -9 " .. w.pid) end
end

-- overview = the menu's shell; not running (crashed) → start it, the next press opens. Without the menu: the bar's own overview
local gestures = require("gestures")
local function shell_say(what)
  return function()
    if not part("leader") then return hl.exec_cmd(what == "name" and "dms ipc call workspace-rename open" or "dms ipc call hypr toggleOverview") end
    aside.back()
    gestures.say(what)
    if apgo then hl.exec_cmd(apgo.ensure) end
  end
end
local overview, expose, name_ws = shell_say("toggle"), shell_say("expose"), shell_say("name")
-- M-/ the shortcuts (arpeggio/shell/Sheet.qml). Said over the event socket like the others: `qs ipc` answers "fine" (exit 0) also when nobody
-- was there to hear it, so its fallback never ran. No shell: start it and open there, one press is enough
local cheat_toggle = function()
  gestures.say("sheet")
  local at = "'" .. arp_shell .. "'"
  hl.exec_cmd("pgrep -f '[q]uickshell -p " .. arp_shell .. "' >/dev/null || { qs -p " .. at .. " -n -d && sleep 1 && qs ipc -p " .. at .. " call apgo sheet; }")
end
local pressed = function(k) pcall(function() require("keys").pressed(k) end) end -- keys.lua broken: the keys still work
-- Super once = leader, twice = Exposé
local taps = require("taps").new({
  timer = function(f, ms) return hl.timer(f, { timeout = ms, type = "oneshot" }) end,
  once = function() pressed("M"); if apgo then apgo.open() end end,
  twice = function() pressed("M M"); expose(); hl.dispatch(hl.dsp.submap("reset")) end, -- in this order: the shell sees that the open menu closed it
})

-- to a workspace. bin/yot-switch step: the shell steps the screen back and over (Stride.qml) and calls yotland_land when its pictures cover
-- the desktop; not there within 0.4 s, or the other one is on another screen → Hyprland switches as always
yotland_land = function(id) -- global: Stride.qml. No slide of its own below the pictures
  local ws = hl.get_active_workspace(); if ws and ws.id == id then return end
  hl.animation({ leaf = "workspaces", enabled = false })
  hl.dispatch(hl.dsp.focus({ workspace = id }))
  hl.timer(slide_workspaces, { timeout = 60, type = "oneshot" })
end
local heading -- where the last step goes: quick keys count from there
local function go_ws(target)
  local plain = hl.dsp.focus({ workspace = target })
  return function()
    local f = io.open((os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/yotland/switch", "r")
    local how = f and f:read("l"); if f then f:close() end
    local here = hl.get_active_workspace()
    if how ~= "step" or type(target) ~= "number" or not here or here.id < 1 then return hl.dispatch(plain) end
    local from = heading or here.id
    if from == target then return end
    local there = hl.get_workspace(target)
    if there and there.monitor and here.monitor and there.monitor.name ~= here.monitor.name then return hl.dispatch(plain) end
    heading = target
    gestures.say(("step %d %d"):format(from, target))
    hl.timer(function()
      if heading ~= target then return end
      heading = nil
      local now = hl.get_active_workspace(); if now and now.id ~= target then hl.dispatch(plain) end
    end, { timeout = 400, type = "oneshot" })
  end
end

local function wheel(ws)
  return function() taps.used(); hl.dispatch(hl.dsp.focus({ workspace = ws })) end
end

local function at_mouse(dsp)
  return function()
    local there, here, at = hl.get_monitor_at_cursor(), hl.get_active_monitor(), hl.get_cursor_pos()
    if there and here and there.name ~= here.name then
      hl.dispatch(hl.dsp.focus({ monitor = there.name }))
      if at then pcall(function() hl.dispatch(hl.dsp.cursor.move({ x = at.x, y = at.y })) end) end -- focus carries the mouse to the middle
    end
    if type(dsp) == "function" then return dsp() end
    return hl.dispatch(dsp)
  end
end

local function keymap(K)
  local one, many, row = K.one, K.many, K.row
  local exec = hl.dsp.exec_cmd
  local shot = function(mode) return exec("dms screenshot " .. mode) end -- file + clipboard
  local rep, locked = { repeating = true }, { locked = true }
  local lrep = { locked = true, repeating = true }

  -- core(cat, label, row, perkey?): tier 1 = shown on the M-/ overlay; untagged rows are tier 2 ("more").
  -- cat: go tab ws win run sys rescue · label = short text · perkey = per-bind labels for the keyboard view
  local core = K.core
  local keys = K.flat({
    -- windows (PaperWM/i3 muscle memory)
    core("go", "focus", many("Windows", "M-hjkl", "focus · walks tabs first", "M-", K.hjkl, function(d) return hl.dsp.focus({ direction = d }) end),
      { "← focus", "↓ focus", "↑ focus", "→ focus" }),
    core("go", "move", many("Windows", "M-S-hjkl", "move · h/l into the next window's tabs, out at the screen edge · j/k split · floating: snap slot (c → edge, edge → c / round, outward again → hug the screen edge, no gap)", "M-S-", K.hjkl,
      scratch.move)), -- tiled → tab_move
    core("win", "close", one("Windows", "M-q", "close", hl.dsp.window.close())),
    one("Windows", "M-S-q", "force kill (SIGKILL the app: frozen)", force_kill),
    core("win", "fullscreen", one("Windows", "M-f", "fullscreen · app already fullscreen (video) → into its tile", wm_fs)),
    core("win", "video in its window", one("Windows", "M-S-f", "the video fills its window · again: back", video_tile)),
    core("win", "mirror", one("Windows", "M-m", "mirror: left ↔ right", on_col("mirror"))),
    core("win", "undo", one("Windows", "M-z", "undo: windows back to where they stood", relayout("undo")), { "undo" }),
    one("Windows", "M-S-z", "redo", relayout("redo")),
    core("win", "clear the desk", one("Windows", "M-grave", "clear the desk: tap = stay, hold = peek", aside.key), { "clear desk" }),
    one("Windows", "M-v", "float",hl.dsp.window.float({ action = "toggle" })),
    core("win", "spread freely", one("Windows", "M-A-v", "all windows stand freely, air round them · again: back in their columns", free.toggle)),
    one("Windows", "M-c", "centre: floating → screen middle · tiled → side columns share the room evenly", on_col("centre", hl.dsp.window.center())),
    core("go", "next / prev window", row("Windows", "M-Tab / M-S-Tab", "next / previous window on this ws · walks every tab", {
      { "M-Tab", cycle(1) }, { "M-S-Tab", cycle(-1) },
    }), { "next window", "prev window" }),
    one("Windows", "M-x", "urgent / last window", hl.dsp.focus({ urgent_or_last = true })), -- i3
    one("Workspaces", "M-S-x", "last workspace: the one you were on before", hl.dsp.focus({ workspace = "previous" })),

    -- tabs (native groups)
    core("tab", "tabs on / off", one("Tabs", "M-t", "new stack / tab whole ws / untab", tab_all), { "tabs" }),
    core("win", "swap", many("Windows", "M-C-hjkl", "swap with neighbour (no tabbing; sizes stay with the slots)", "M-C-", K.hjkl,
      function(d) return on_col("swap " .. d:sub(1, 1), hl.dsp.window.swap({ direction = d })) end)),
    one("Windows", "M-C-t", "transpose: columns ↔ rows (xmonad)", on_col("transpose")),
    core("tab", "tab into left", one("Tabs", "M-i", "this window becomes a tab of the one on its left", hl.dsp.window.move({ into_or_create_group = "left" })), { "tab in" }), -- pop out: leader w o
    -- brackets bring something in from that side. The tabs are walked by M-h M-l and M-Tab
    core("sys", "calendar / control centre", row("Shell", "M-[ / M-]", "calendar from the left / control centre from the right", {
      { "M-bracketleft", exec(dms("dash", "toggle ''")) }, { "M-bracketright", exec(dms("control-center")) } }), { "calendar", "control centre" }),
    core("tab", "reorder tab", row("Tabs", "M-S-[ / M-S-]", "reorder tab", {
      { "M-S-bracketleft", hl.dsp.group.move_window({ forward = false }) },
      { "M-S-bracketright", hl.dsp.group.move_window({ forward = true }) },
    }), { "reorder ←", "reorder →" }),

    -- workspaces
    -- hex: key k → id k+1 (label k); send = movetoworkspacesilent, one tab only (send())
    core("ws", "workspace", many("Workspaces", "M-" .. K.span(".."), "workspace " .. K.span("–"), "M-", K.hex, go_ws)),
    core("ws", "send", many("Workspaces", "M-S-" .. K.span(".."), "send (stay)", "M-S-", K.hex, function(n) return send({ workspace = n }) end)),
    core("ws", "name workspace", one("Workspaces", "M-S-n", "name workspace (empty = clear)", name_ws), { "name ws" }),
    core("ws", "overview", one("Workspaces", "M-o", "overview: zoom out to every workspace · " .. K.span("-") .. " or arrows + RET go · / find a window · r name · drag windows", overview)),

    -- scratch layer: floating, 5 slots c l r t b that fit together. M-' (home row, next to M-;):
    -- M-` was awkward to reach, M-, went back to monitors
    core("ws", "scratch layer", one("Scratch", "M-apostrophe", "scratch layer show / hide", scratch.toggle), { "scratch" }),
    core("ws", "into / out of scratch", one("Scratch", "M-S-apostrophe", "window into scratch / back out (tiles)", scratch.in_out), { "scratch in/out" }),
    core("run", "drop-down terminal", one("Scratch", "M-S-Return", "drop-down terminal (own layer, top slot)", scratch.term), { "drop-down" }),
    core("win", "move border", many("Layout", "M-←↓↑→", "move the border that way (floating: narrower / shorter / taller / wider)", "M-",
      { { "Left", "l" }, { "Down", "d" }, { "Up", "u" }, { "Right", "r" } }, function(d) return size(d, 40) end, rep),
      { "border ←", "border ↓", "border ↑", "border →" }),
    core("win", "reset size", one("Layout", "M-BackSpace", "even columns / rows, gaps stay (scratch: its default size)", reset_size)),
    one("Layout", "M-S-BackSpace", "the same, and the gaps back to default", reset_all),

    -- monitors: , . (< > point at a screen), same roles as everywhere: M go · M-S send window · M-C move workspace
    row("Monitors", "M-, / M-.", "focus monitor left·up / right·down", {
      { "M-comma", on_mon(true, function(m) return hl.dsp.focus({ monitor = m }) end) },
      { "M-period", on_mon(false, function(m) return hl.dsp.focus({ monitor = m }) end) },
    }),
    row("Monitors", "M-S-, / M-S-.", "send window to monitor (stay)", {
      { "M-S-comma", send({ monitor = mon_step(true) }) }, { "M-S-period", send({ monitor = mon_step(false) }) },
    }),
    row("Monitors", "M-C-, / M-C-.", "move workspace to monitor left·up / right·down", {
      { "M-C-comma", on_mon(true, function(m) return hl.dsp.workspace.move({ monitor = m }) end) },
      { "M-C-period", on_mon(false, function(m) return hl.dsp.workspace.move({ monitor = m }) end) },
    }),

    -- layout + size: M-- / M-= zoom via gaps; M-S-arrows gaps per axis
    core("win", "width / height preset", row("Layout", "M-r / M-S-r", "column width / row height → ⅓ ½ ⅔ (niri)", {
      { "M-r", on_col("preset w") }, { "M-S-r", on_col("preset h") },
    }), { "width ⅓½⅔", "height ⅓½⅔" }),
    one("Layout", "M-S-m", "gapless on / off (this ws)", gapless),
    core("win", "zoom out / in", row("Layout", "M-- / M-=", "zoom: gaps + / - (window grows/shrinks; floating: resizes it)", { { "M-minus", zoom(4, 4), rep }, { "M-equal", zoom(-4, -4), rep } }),
      { "zoom out", "zoom in" }),
    core("win", "gaps", many("Layout", "M-S-←↓↑→", "gaps: ↑ / ↓ top+bottom bigger / smaller · → / ← sides bigger / smaller", "M-S-",
      { { "Left", { 0, -4 } }, { "Down", { -4, 0 } }, { "Up", { 4, 0 } }, { "Right", { 0, 4 } } }, function(v) return zoom(v[1], v[2]) end, rep),
      { "side gaps −", "v gaps −", "v gaps +", "side gaps +" }),
    row("Layout", "M-drag / M-rdrag", "move / resize with mouse", {
      { "M-mouse:272", hl.dsp.window.drag(), { mouse = true } }, { "M-mouse:273", hl.dsp.window.resize(), { mouse = true } },
    }),
    row("Layout", "M-scroll", "workspace next / prev", {
      { "M-mouse_down", wheel("e+1") }, { "M-mouse_up", wheel("e-1") },
    }),

    -- apps
    -- leader = apgo (Arpeggio); the launcher if the leader part is off or broken
    core("sys", "leader: everything else", one("Apps", "M-space", "leader (apgo)", function()
      if apgo then apgo.open() else hl.exec_cmd(launcher) end
    end), { "leader · everything else" }),
    -- tap Super alone = leader: keyd (modules/leader.nix) sends F13 (keycode 191 = XF86Tools in xkb us+gb) on a lone Super tap
    row("Apps", "tap M", "leader (tap Super)", { { "XF86Tools", taps.first } }),
    -- the second tap is bound at the root of the leader menu (apgo.lua), which the first one has just opened
    core("ws", "exposé", row("Workspaces", "tap M twice", "exposé: this workspace's windows side by side, every tab · type to find + RET · arrows / hjkl · drag onto a workspace · ESC", {})),
    core("run", "terminal", one("Apps", "M-Return", "terminal", exec(new_terminal))),
    core("run", "launcher", one("Apps", "M-d", "launcher", exec(launcher))),
    -- lost windows: DMS spotlight in window mode (plugin dankHyprlandWindows, trigger "!")
    core("go", "find window", one("Apps", "M-g", "find window: search all open, jump to it", exec("dms ipc call spotlight openQuery '!'"))),
    one("Apps", "M-e", "files", exec(fileManager)),
    one("Apps", "M-w", "wallpaper picker", exec("wallpick")),

    -- shell (DMS)
    core("sys", "this sheet", one("Shell", "M-slash", "this cheatsheet", cheat_toggle)),
    one("Shell", "M-p", "settings (p = preferences)", exec(base .. "/bin/yot-settings")),
    one("Shell", "M-S-t", "dark / light", exec(dms("theme"))),
    row("Shell", "M-u / M-n", "top bar / dock: show / hide (u = up, n = down; bin/bars)", {
      { "M-u", exec(base .. "/bin/bars top") }, { "M-n", exec(base .. "/bin/bars dock") },
    }),
    -- bar style and bar to the next screen: leader only (, b)
    core("run", "clipboard", one("Shell", "M-S-v", "clipboard", exec(dms("clipboard")))),

    -- touchpad (gestures.lua); display-only rows
    row("Touchpad", "3 fingers ← →", "swipe between workspaces, follows the fingers (4 fingers too)", {}),
    row("Touchpad", "3 fingers ↑ / ↓", "swipe up: overview, follows the fingers · down: back", {}),

    -- system
    core("sys", "lock", one("System", "M-Escape", "lock", exec("dms ipc call lock lock"))),
    core("sys", "power menu", one("System", "M-S-Escape", "power menu", exec(dms("powermenu"))), { "power" }),
    row("System", "M-A-Up / M-A-Down / M-A-0 / M-A-g", "glass stronger / clearer, on the light or dark side you are on · default / slider (bin/glass-level)", {
      { "M-A-Up", exec(base .. "/bin/glass-level +0.1") },
      { "M-A-Down", exec(base .. "/bin/glass-level -0.1") },
      { "M-A-0", exec(base .. "/bin/glass-level default") },
      { "M-A-g", exec(base .. "/bin/glass-level show") },
    }),
    -- display-only: actkbd (modules/rescue.nix) catches it outside Hyprland, so it works when Hyprland is hung
    core("rescue", "frozen? rescue", row("System", "C-A-Backspace", "frozen? rescue → Hyprland starts again, open apps are lost (or over ssh: hypr-rescue)", {})),
    row("System", "A-SysRq-k / REISUB", "kernel: kill session / safe reboot (last resort)", {}),
    core("sys", "screenshot region", row("System", "Print / M-S-s", "screenshot region", { { "Print", shot("region") }, { "M-S-s", shot("region") } }),
      { "screenshot", "capture" }),
    core("sys", "screenshot now", one("System", "M-C-s", "screenshot of this screen at once: file + clipboard", shot("full"))),
    row("System", "S-Print / C-Print", "screenshot screen / window", { { "S-Print", shot("full") }, { "C-Print", shot("window") } }),
    -- levels: M-A = a little more / less. k j louder / quieter · l h brighter / dimmer · ↑ ↓ glass
    core("sys", "louder, quieter", row("System", "M-A-k / M-A-j", "louder / quieter", {
      { "M-A-k", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), rep }, { "M-A-j", exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), rep },
    }), { "louder", "quieter" }),
    core("sys", "brighter, dimmer", row("System", "M-A-l / M-A-h", "brighter / dimmer", {
      { "M-A-l", exec("dms ipc call brightness increment 5 ''"), rep }, { "M-A-h", exec("dms ipc call brightness decrement 5 ''"), rep },
    }), { "brighter", "dimmer" }),

    -- media keys (work on lock screen)
    row("Media", "Vol+ / Vol- / Mute", "volume", {
      { "XF86AudioRaiseVolume", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), lrep },
      { "XF86AudioLowerVolume", exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), lrep },
      { "XF86AudioMute", exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), locked },
    }),
    row("Media", "MicMute", "mic mute", { { "XF86AudioMicMute", exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), locked } }),
    row("Media", "Bright+ / Bright-", "brightness", {
      { "XF86MonBrightnessUp", exec("dms ipc call brightness increment 5 ''"), lrep },
      { "XF86MonBrightnessDown", exec("dms ipc call brightness decrement 5 ''"), lrep },
    }),
    row("Media", "Play / Next / Prev", "media", {
      { "XF86AudioPlay", exec("playerctl play-pause"), locked },
      { "XF86AudioNext", exec("playerctl next"), locked },
      { "XF86AudioPrev", exec("playerctl previous"), locked },
    }),
  })

  if set.dictation then -- yotland.dictation.enable
    keys[#keys + 1] = core("run", "dictate", one("Apps", "M-s", "dictate: speak, Super+S again types it where the cursor is", exec(base .. "/bin/dictate")))
  end
  if set.zen then -- display-only: Zen catches it itself (zen/config.js › switcher)
    keys[#keys + 1] = row("Apps", "C-Tab / C-S-Tab", "Zen: the tabs of the bar, a picture of each; let go = there", {})
  end

  -- ~/.config/yotland/keys.lua: your keys, in the sheet like ours. return function(K, ctx) → rows
  local mine = user_file("keys.lua")
  if mine then
    local fine, rows = pcall(function() return K.flat(dofile(mine)(K, { exec = exec, base = base, terminal = terminal, notify = notify })) end)
    if fine then keys = K.mine(keys, rows) else notify("keys.lua failed, keys as delivered", short(rows), { urgent = true }) end
  end

  -- windows that stand aside come back before a window key acts on them
  local acts = { Windows = true, Tabs = true, Workspaces = true, Scratch = true, Layout = true }
  for _, r in ipairs(keys) do
    for _, b in ipairs(acts[r.group] and r.binds or {}) do
      if b[2] ~= aside.key and not (b[3] and b[3].mouse) then b[2] = aside.first(b[2]) end
    end
  end

  -- what a key opens comes up where the mouse is. The two part when a screen was reached by key, or a window there took the focus by itself
  local opens, more = { Apps = true, Shell = true, System = true }, { ["M-o"] = true, ["M-S-Return"] = true, ["M-apostrophe"] = true }
  for _, r in ipairs(keys) do
    for _, b in ipairs(r.binds) do
      if (opens[r.group] or more[b[1]]) and not (b[3] and (b[3].mouse or b[3].repeating)) then b[2] = at_mouse(b[2]) end
    end
  end

  K.free(keys)
  K.apply(keys)
  -- Super + right-drag: the nearest border follows the mouse. Stock Hyprland tells a Lua layout nothing about mouse resizes
  if part("layout") then dofile(tabstack_dir .. "/mouse.lua")(function(ws) return ws ~= nil end)("SUPER", "mouse:273") end
  K.write_overlay(keys, { kb = host.kb, workspaces = WS }) -- M-/ sheet (arpeggio/shell/Sheet.qml)

  -- apgo leader tree → submaps arp/… + popup data. Own pcall: a broken tree never costs the keymap.
  apgo = nil
  local ok_arp, err_arp = pcall(function()
    if not part("leader") then return end
    local mine = user_file("tree.lua")
    if mine then
      local fine, why = loadfile(mine)
      if not fine then notify("tree.lua failed, default menu", short(why), { urgent = true }); mine = nil end
    end
    dofile(arpeggio .. "/apgo.lua")({
      dir = arpeggio, tree = mine or root .. "/leader/tree.lua", base = base, browser = set.browser or "xdg-open https://", files = fileManager, webapps = set.webapps or {}, add_webapp = part("webapps"),
      terminal = terminal, tab_move = tab_move, tab_all = tab_all,
      on_col = on_col, overview = overview, expose = expose, name_ws = name_ws, pressed = pressed, tap_again = taps.again,
      reset_gaps = reset_gaps, cheat_toggle = cheat_toggle, scratch = scratch,
    }).apply({ delay = 0 }) -- the panel is there with the key
  end)
  if not ok_arp then broken("apgo (M-space → launcher)", err_arp) end
end

-- keys.lua missing/broken → minimal binds + a notification. Never fall through to Hyprland's
-- emergency config: its Super+M is exit (ends the session).
local ok, err = pcall(function() keymap(require("keys")) end)
-- the moment a gap key is let go the glide runs out (Super first, then the key: caught by the 160 ms in glide_tick)
for _, k in ipairs({ "SUPER + minus", "SUPER + equal", "SUPER + SHIFT + Left", "SUPER + SHIFT + Down", "SUPER + SHIFT + Up", "SUPER + SHIFT + Right" }) do
  pcall(hl.bind, k, function() glide.held = false end, { release = true })
end
if not ok and yot then
  yot.broken("keymap", err) -- init.lua: last-good config, or its own minimal binds
elseif not ok then
  hl.bind("SUPER + Return", hl.dsp.exec_cmd(terminal), { description = "terminal" })
  hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "close" })
  hl.bind("SUPER + D", hl.dsp.exec_cmd(launcher), { description = "launcher" })
  hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd("hyprctl reload"), { description = "reload config" })
  for i = 0, 9 do hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i + 1 }), { description = "workspace " .. i }) end
  notify("keys.lua failed, fallback binds", tostring(err), { urgent = true })
end

---------------- touchpad ----------------
local ok_g, err_g = pcall(gestures.apply)
if not ok_g then broken("touchpad gestures", err_g) end

---------------- rules ----------------
hl.window_rule({ name = "no-maximize-requests", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
  name = "fix-xwayland-drags",
  match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
  no_focus = true,
})
-- Files paints its own glass (files/glass.py): the compositor only blurs, never fades its text
hl.window_rule({ name = "files-glass", match = { class = "^org\\.gnome\\.Nautilus$" }, opacity = "1.0 override 1.0 override" })
-- PDF pages on glass (pdf/zathurarc): the same
hl.window_rule({ name = "pdf-glass", match = { class = "^org\\.pwmt\\.zathura$" }, opacity = "1.0 override 1.0 override" })
hl.window_rule({ name = "float-dialogs", match = { class = "^(org.gnome.Nautilus)$", title = "^(Properties|.*Preferences.*)$" }, float = true })
hl.window_rule({ name = "settings", match = { class = "^com\\.danklinux\\.dms$", title = "^Settings$" }, float = true, center = true, opacity = "1.0 override 1.0 override" }) -- the one settings window (desktop/design/settings)
-- Compositor glass, opt-in (Electron has no alpha bg); light = less see-through. An app that paints its own glass: a rule in your user.lua
-- "active inactive fullscreen": 2 values → fullscreen falls back to decoration.fullscreen_opacity = 1 → solid when fullscreen
local glass_apps = {
  code = "^(code|code-url-handler)$", -- VS Code
}
for name, class in pairs(glass_apps) do
  hl.window_rule({ name = name .. "-glass", match = { class = class }, opacity = c.light and "0.9 0.9 0.9" or "0.85 0.85 0.85" })
end
hl.window_rule({ name = "webapp-glass", match = { class = "^(chrome|vivaldi)-.*" }, opacity = c.light and "0.95 0.95 0.95" or "0.92 0.92 0.92" }) -- Chromium's web apps, Vivaldi: compositor fade only (Chromium no alpha bg); milder than code, pages are bright
-- Zen + its web apps: never compositor-faded. Pages with Glass Mode carry their own alpha; every other page stays solid
-- (decoration.inactive_opacity .94 let the wallpaper tint white pages when unfocused: 255 → ~244).
hl.window_rule({ name = "zen-solid", match = { class = "^(app\\.zen_browser\\.zen|webapp-.*)$" }, opacity = "1.0 override 1.0 override" })
hl.window_rule({ name = "spotify-ws-b", match = { class = "^(spotify|Spotify)$" }, workspace = tostring(math.min(12, WS)) }) -- music lives on ws b
-- These paint their own ground, or are solid grey: fading them would only fade their text.
hl.window_rule({ name = "skins-solid", match = { class = "^(obsidian|md\\.obsidian\\.Obsidian|com\\.anthropic\\.Claude|spotify|Spotify)$" }, opacity = "1.0 override 1.0 override" })
-- Claude Desktop pop-outs are drawn by the main window's renderer; main on a hidden ws gets no frames →
-- a new pop-out sat frozen until main was shown.
hl.window_rule({ name = "claude-render-hidden", match = { class = "^com\\.anthropic\\.Claude$" }, render_unfocused = true })

-- DMS Include Configs (DMS-generated per machine; absent on fresh hosts → pcall)
for _, m in ipairs({ "dms.binds", "dms.binds-user" }) do pcall(require, m) end

---------------- config errors → DMS toast ----------------
-- Hyprland's native red banner is hidden; errors arrive as a DMS notification instead.
-- Last on purpose: a fatal error above never reaches here → banner stays on as the fallback.
local check_errors = [[e=$(hyprctl configerrors | grep .) && notify-send -a Hyprland -u critical "config errors" "$e"]]
hl.on("hyprland.start", function() hl.exec_cmd("sleep 5; " .. check_errors) end) -- after DMS is up
hl.on("config.reloaded", function() hl.exec_cmd("sleep 0.5; " .. check_errors) end)
hl.config({ debug = { suppress_errors = true } })

---------------- yours ----------------
-- ~/.config/yotland/user.lua: extra binds, rules, monitors. Runs last, so it wins. An error is a toast, not a broken session.
local user = user_file("user.lua")
if user then
  local uok, uerr = pcall(dofile, user)
  if not uok then notify("user.lua failed", short(uerr), { urgent = true }) end
end
