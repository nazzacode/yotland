-- which screen a workspace belongs to: lua tests/screens_test.lua <hypr dir>. The part is cut out of hyprland.lua and run alone,
-- on a stand-in that does what Hyprland does with the rules. The real thing: tests/screens.py (nix build .#checks.x86_64-linux.screens)
local src = assert(io.open((arg[1] or ".") .. "/hyprland.lua")):read("a")
local part = assert(src:match("\n(local home, HOMES.-)\n%-%- no stray ws"), "the part is gone")
local tmp, getenv = os.tmpname(), os.getenv; os.remove(tmp); os.execute("mkdir -p " .. tmp)
local n, eq = 0; eq = function(a, b, msg) n = n + 1; assert(a == b, ("%s: %s ~= %s"):format(msg, tostring(a), tostring(b))) end
local WS, mons, ws, rules, on, soon = 4, {}, {}, {}, {}, {}
local lap, dell = { name = "eDP-1", description = "Laptop" }, { name = "HDMI-A-1", description = "Dell 1" }
local key = function(m) return "desc:" .. m.description end
local ensure = function() -- CWorkspacePlacementController::ensurePersistentWorkspacesPresent, the screen in use = the first
  for id = 1, WS do
    local r, m = rules[id].monitor, nil
    for _, x in ipairs(mons) do if r == key(x) or r == x.name then m = m or x end end
    if r and not m then ws[id] = nil else ws[id] = m or mons[1] end
  end
end
local tick = function() local t = soon; soon = {}; for _, f in ipairs(t) do f() end; if #t > 0 then ensure() end end
local load_ = function()
  rules, on, soon = {}, {}, {}
  local hl = { get_monitors = function() return mons end, on = function(e, f) on[e] = f end, timer = function(f) soon[#soon + 1] = f end,
    get_workspace = function(id) return ws[id] and { id = id, monitor = ws[id] } end,
    get_workspaces = function() local t = {}; for id, m in pairs(ws) do t[#t + 1] = { id = id, monitor = m } end; return t end,
    workspace_rule = function(o) local id = tonumber(o.workspace); rules[id] = rules[id] or {}; for k, v in pairs(o) do rules[id][k] = v end end }
  local env = setmetatable({ hl = hl, WS = WS, saved = {}, label = tostring, hex_ws = function(w) return w and w.id >= 1 and w.id <= WS end,
    os = { getenv = function(k) return k == "XDG_RUNTIME_DIR" and tmp or getenv(k) end } }, { __index = _G })
  assert(load(part, "part", "t", env))(); ensure()
end
local move = function(id, m) ws[id] = m; on["workspace.move_to_monitor"](); tick() end
local add = function(m) mons[#mons + 1] = m; on["monitor.added"](); ensure(); tick() end
local remove = function(m) for i, x in ipairs(mons) do if x == m then table.remove(mons, i) end end; for id, x in pairs(ws) do if x == m then ws[id] = mons[1]; on["workspace.move_to_monitor"]() end end; tick() end
local all = function() local t = {}; for id = 1, WS do t[id] = ws[id] and ws[id].name:sub(1, 1) or "-" end; return table.concat(t) end

mons = { lap }; load_(); eq(all(), "eeee", "one screen"); move(1, lap)
add(dell); eq(all(), "eeee", "a second screen pulls nothing")
move(2, dell); move(3, dell); eq(all(), "eHHe", "two sent there")
load_(); eq(all(), "eHHe", "a reload"); mons = { dell, lap }; load_(); eq(all(), "eHHe", "a reload with the other in use"); mons = { lap, dell }
remove(dell); eq(all(), "eeee", "unplugged: none is lost"); load_(); eq(all(), "eeee", "and a reload meanwhile")
dell.name = "HDP-2"; add(dell); eq(all(), "eHHe", "back on another port: they go home")
move(3, lap); remove(dell); add(dell); eq(all(), "eHee", "fetched back by hand: stays")
local twin = { name = "TWIN", description = "Dell 1" }; add(twin); eq(ws[1].name .. ws[4].name, "eDP-1eDP-1", "two of the same: the laptop keeps its own")
os.execute("rm -r " .. tmp); print(("screens ok, %d checks"):format(n))
