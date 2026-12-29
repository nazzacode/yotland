-- the number of workspaces, whole config on a stand-in hl: lua tests/workspaces_test.lua <hypr dir>
local ROOT = (arg[1] or ".") .. "/.."
local tmp = os.tmpname(); os.remove(tmp)
os.execute(("mkdir -p '%s/state/yotland' '%s/home'"):format(tmp, tmp))
local getenv = os.getenv
os.getenv = function(k) return k == "XDG_RUNTIME_DIR" and tmp or k == "HOME" and tmp .. "/home" or k == "XDG_STATE_HOME" and tmp .. "/state" or k == "XDG_CONFIG_HOME" and tmp .. "/config" or getenv(k) end
_G.YOT = { root = ROOT, broken = function(what, err) error(what .. ": " .. tostring(err), 0) end }
package.path = ROOT .. "/hypr/?.lua;" .. package.path
local n = 0
local eq = function(a, b, msg) n = n + 1; assert(a == b, ("%s: %s ~= %s"):format(msg, tostring(a), tostring(b))) end
local FILE = tmp .. "/state/yotland/workspaces"

-- one load. wins = { address → workspace id }, shown = the workspace on screen
local load = function(setting, wins, shown)
  if setting then local f = assert(io.open(FILE, "w")); f:write(setting); f:close() else os.remove(FILE) end
  local r = { rules = {}, binds = {}, twice = {}, wins = wins or {}, shown = shown or 1 }
  local on, soon = {}, {}
  local mon = { name = "A", id = 0, x = 0, y = 0, width = 3840, height = 2160, scale = 1.25, reserved = { top = 0, bottom = 0, left = 0, right = 0 } }
  local any; any = setmetatable({}, { __index = function() return any end, __call = function() return any end })
  -- a dispatcher = { name, argument }, so that the test can carry it out
  local dsp; dsp = function(name) return setmetatable({}, { __index = function(t, k) local v = dsp(name == "" and k or name .. "." .. k); rawset(t, k, v); return v end, __call = function(_, a) return { name = name, a = a } end }) end
  local ws = function(id) return { id = id, name = tostring(id), monitor = mon } end
  local ids = function()
    local s = { [r.shown] = true }
    for id, rule in pairs(r.rules) do if rule.persistent and tonumber(id) then s[tonumber(id)] = true end end
    for _, id in pairs(r.wins) do s[id] = true end
    local t = {}; for id in pairs(s) do t[#t + 1] = id end; table.sort(t); return t
  end
  local win = function(a) return r.wins[a] and { address = a, class = "x", title = a, floating = true, workspace = ws(r.wins[a]), at = { x = 0, y = 0 }, size = { x = 9, y = 9 } } end
  local real = {
    dsp = dsp(""),
    on = function(e, f) on[e] = on[e] or {}; table.insert(on[e], f) end,
    timer = function(f) soon[#soon + 1] = f end,
    exec_cmd = function() end, env = function() end, unbind = function(k) r.binds[k] = nil end,
    bind = function(k, _, o) if not r.sub then if o and o.release then k = k .. " let go" end; r.twice[k] = r.binds[k]; r.binds[k] = true end; return any end,
    define_submap = function(_, f) r.sub = true; f(); r.sub = false end,
    workspace_rule = function(o) r.rules[o.workspace] = setmetatable(o, { __index = r.rules[o.workspace] }) end,
    window_rule = function(o) r[o.name] = o end,
    get_workspaces = function() local t = {}; for _, id in ipairs(ids()) do t[#t + 1] = ws(id) end; return t end,
    get_workspace = function(id) for _, i in ipairs(ids()) do if i == id then return ws(id) end end end,
    get_workspace_windows = function(id) local t = {}; for a, w in pairs(r.wins) do if w == id then t[#t + 1] = win(a) end end; return t end,
    get_window = function(a) return win(a:gsub("address:", "")) end, get_windows = function() return {} end,
    get_active_workspace = function() return ws(r.shown) end, get_active_window = function() end,
    get_active_monitor = function() mon.active_workspace = ws(r.shown); return mon end,
    get_monitors = function() mon.active_workspace = ws(r.shown); return { mon } end, get_monitor = function() mon.active_workspace = ws(r.shown); return mon end,
    get_config = function() return "lua:tabstack" end,
    dispatch = function(d)
      if type(d) ~= "table" then return end
      if d.name == "window.move" and d.a.workspace then r.wins[d.a.window:gsub("address:", "")] = d.a.workspace
      elseif d.name == "focus" and d.a.workspace then r.shown = d.a.workspace end
    end,
  }
  _G.hl = setmetatable(real, { __index = function() return any end })
  for _, m in ipairs({ "keys", "glass", "tab-icons" }) do package.loaded[m] = nil end
  dofile(ROOT .. "/hypr/hyprland.lua")
  for _, f in ipairs(on["config.reloaded"] or {}) do f() end
  local again = soon; soon = {}
  for _, f in ipairs(again) do f() end
  r.fire = function(e, v) for _, f in ipairs(on[e] or {}) do f(v) end; local late = soon; soon = {}; for _, f in ipairs(late) do f() end end
  r.count = 0
  for id, rule in pairs(r.rules) do if rule.persistent then r.count = r.count + 1; assert(tonumber(id)) end end
  r.keys = io.open(tmp .. "/state/yotland/keys.json"):read("a")
  return r
end
local go, send = function(k) return "SUPER + " .. k end, function(k) return "SUPER + SHIFT + " .. k end

for _, c in ipairs({ { nil, 12 }, { "8\n", 8 }, { "1", 1 }, { "16", 16 }, { "0", 12 }, { "17", 12 }, { "many", 12 }, { "", 12 } }) do
  local r = load(c[1])
  eq(r.count, c[2], "setting " .. tostring(c[1])); eq(r.keys:match('"workspaces":(%d+)'), tostring(c[2]), "told the shell")
  for k, v in pairs(r.twice) do eq(v or false, false, k .. " bound twice at " .. c[2]) end
end
local r = load("8")
for i = 0, 7 do eq(r.binds[go(i)] and r.binds[send(i)], true, "key " .. i) end
for _, k in ipairs({ "8", "9", "a", "b" }) do eq(r.binds[go(k)] or r.binds[send(k)], nil, k .. " is free at 8") end
r = load("16")
for _, k in ipairs({ "c", "d", "e", "f" }) do eq(r.binds[go(k)], true, "M-" .. k .. " still does what it did") end
eq(r.binds[send("c")] and r.binds[send("d")] and r.binds[send("e")], true, "send to c, d, e: those keys were free")
eq(load().binds[send("c")], nil, "and are free again at 12")

-- fewer: nothing is lost, the last one left takes it, and the screen follows
r = load("8", { a = 2, b = 8, c = 9, d = 12, e = 12 }, 12)
eq(r.wins.a, 2, "a stays"); eq(r.wins.b, 8, "b stays")
for _, w in ipairs({ "c", "d", "e" }) do eq(r.wins[w], 8, w .. " moved to the last one") end
eq(r.shown, 8, "the screen shows the last one, not a stray")
r = load("8", { a = 2, d = 12 }, 2); eq(r.shown, 2, "looking elsewhere: the view stays"); eq(r.wins.d, 8, "d moved")
r = load("1", { a = 1, b = 5, c = 12 }, 5); eq(r.wins.a + r.wins.b + r.wins.c, 3, "all on the only one"); eq(r.shown, 1, "and shown")
r = load("16", { d = 12 }, 12); eq(r.wins.d, 12, "more: nothing moves"); eq(r.shown, 12, "nor the view")
-- a screen left with a stray (its last workspace went to the other one): it gets one of ours at once, and a name given to a stray is not kept
r = load("12", { a = 1 }, 1); r.shown = 13; r.fire("workspace.active", { id = 13, monitor = { name = "A" } })
eq(r.shown <= 12, true, "a stray does not stay on a screen")
hl.dsp.workspace.rename({ workspace = 13, name = "jobhunt" }); hl.dsp.workspace.rename({ workspace = 6, name = "job hunt" })
local kept = io.open(tmp .. "/state/yotland/shared/workspace-names.json"):read("a")
eq(kept:find('"13"'), nil, "no name for a stray"); eq(kept:find('"6": "5 job hunt"', 1, true) ~= nil, true, "five has its name")
os.execute("rm -rf '" .. tmp .. "'")
print(n .. " checks ok")
