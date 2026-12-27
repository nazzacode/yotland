-- workspaces.lua · how many workspaces: one number, 1 to 16, in ~/.local/state/yotland/workspaces (bin/yot-workspaces
-- writes it). Nothing there, or nonsense → 12. hyprland.lua and keys.lua read it here; the overview and the key sheet
-- get it with keys.json.
local x = os.getenv("XDG_STATE_HOME")
local f = io.open(((x and x ~= "") and x or ((os.getenv("HOME") or "") .. "/.local/state")) .. "/yotland/workspaces", "r")
local n = f and tonumber((f:read("l") or ""):match("^%s*(%d+)%s*$"))
if f then f:close() end
return n and n >= 1 and n <= 16 and n or 12
