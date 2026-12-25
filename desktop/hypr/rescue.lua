-- rescue.lua · Hyprland crashed 3+ times in 2 min on the real config → hypr-shim starts this instead.
-- Store copy, not live-linked: must load whatever state the repo is in. No modules, no plugins, no shell.
local HOME = os.getenv("HOME") or ""
local FULL = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/yotland-rescue-full" -- set by Super+Shift+R, cleared at next login
local f = io.open(FULL)
if f then
  local started = f:read("a"):find("started", 1, true)
  f:close()
  if not started then
    -- hyprland.start fired long ago, under the rescue config → run the full config's start hooks now, once
    local w = io.open(FULL, "w"); if w then w:write("started"); w:close() end
    local on = hl.on
    hl.on = function(event, fn)
      if event == "hyprland.start" then return fn() end
      return on(event, fn)
    end
  end
  dofile((os.getenv("YOTLAND_DIR") or "/etc/yotland/root") .. "/hypr/init.lua")
  return
end

local keys = {
  { "SUPER + Return", hl.dsp.exec_cmd("ghostty"), "terminal" },
  { "SUPER + D", hl.dsp.exec_cmd("fuzzel"), "launcher" },
  { "SUPER + Q", hl.dsp.window.close(), "close window" },
  { "SUPER + M", hl.dsp.exit(), "log out" },
  { "SUPER + SHIFT + R", hl.dsp.exec_cmd("touch '" .. FULL .. "' && hyprctl reload"), "try the full config" },
}
local lines = {}
for i, k in ipairs(keys) do
  hl.bind(k[1], k[2], { description = k[3] })
  lines[i] = k[1]:gsub(" %+ ", "+") .. " " .. k[3]
end
for i = 1, 9 do hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }), { description = "workspace " .. i }) end

local text = "Hyprland crashed 3 times in 2 minutes, so this is the rescue config.<br><br><b>Keys:</b> "
  .. table.concat(lines, " · ")
hl.on("hyprland.start", function()
  hl.exec_cmd("hyprland-dialog --title 'Yotland rescue' --text '" .. text .. "' --buttons 'OK'")
end)
