-- init.lua loader: lua tests/init_test.lua <dir of init.lua>. Fake $HOME with a toy config, mock hl.
local src = (arg[1] or ".") .. "/init.lua"
local tmp = os.tmpname(); os.remove(tmp)
local repo, state = tmp .. "/yotland", tmp .. "/state/yotland"
os.execute(("mkdir -p '%s/hypr' '%s/leader' '%s'"):format(repo, repo, state))
local getenv = os.getenv
os.getenv = function(k) return k == "XDG_RUNTIME_DIR" and tmp or k == "HOME" and tmp or k == "YOTLAND_DIR" and repo or k == "XDG_STATE_HOME" and (tmp .. "/state") or getenv(k) end
local write = function(rel, s) local f = assert(io.open(repo .. "/" .. rel, "w")); f:write(s); f:close() end
local exists = function(p) local f = io.open(p); if f then f:close() end; return f ~= nil end
local n = 0
local eq = function(a, b, msg) n = n + 1; assert(a == b, ("%s: %s ~= %s"):format(msg, tostring(a), tostring(b))) end

-- one "config load": fresh mock hl, run init.lua → what it did
local load = function()
  local r = { execs = {}, binds = {}, ran = {}, start = {} }
  local any; any = setmetatable({}, { __index = function() return any end, __call = function() return any end })
  _G.RAN = r.ran
  _G.hl = {
    dsp = any, on = function(e, f) if e == "hyprland.start" then r.start[#r.start + 1] = f end end, unbind = function() end,
    exec_cmd = function(c) r.execs[#r.execs + 1] = c end,
    bind = function(k) r.binds[#r.binds + 1] = k end,
    timer = function(f) r.tick = f end,
  }
  package.loaded.mod = nil
  dofile(src)
  r.reload = table.concat(r.execs, "\n"):find("hyprctl reload", 1, true) ~= nil
  r.toast = table.concat(r.execs, "\n"):match("notify%-send[^\n]*")
  return r
end
-- toy config: main requires a sibling, records which root ran; `soft` reports a module failure the way hyprland.lua does
local main = function(tag, soft)
  return ('local m = require("mod")\nRAN[#RAN + 1] = { tag = %q, root = YOT.root, mod = m }\n%s'):format(
    tag, soft and 'YOT.broken("keymap", "boom")\n' or "")
end
write("hypr/mod.lua", "return 1\n"); write("leader/tree.lua", "return {}\n")

-- 1 clean → runs repo, snapshots, quiet
write("hypr/hyprland.lua", main("v1"))
local r = load()
eq(#r.ran, 1, "clean runs once"); eq(r.ran[1].root, repo, "clean = repo"); eq(r.toast, nil, "clean quiet")
eq(exists(state .. "/last-good/hypr/hyprland.lua"), true, "snapshot"); eq(#r.binds, 0, "no emergency binds")

-- 2 syntax error in a sibling → last good in the same pass, toast, no reload
write("hypr/mod.lua", "return ((\n")
r = load()
eq(#r.ran, 1, "syntax: one run"); eq(r.ran[1].root, state .. "/last-good", "syntax → last good"); eq(r.ran[1].mod, 1, "last-good sibling")
eq(r.toast ~= nil, true, "syntax toast"); eq(r.reload, false, "syntax: no reload"); eq(exists(state .. "/config-bad"), true, "marked bad")

-- 3 fixed out of band: poller sees change, waits one stable tick, reloads
write("hypr/mod.lua", "return 2\n")
r.tick(); eq(r.reload, false, "tick 1 waits")
r.execs = {}; r.tick(); eq(r.execs[1], "hyprctl reload", "tick 2 reloads")
r = load()
eq(r.ran[1].root, repo, "fixed = repo"); eq(r.ran[1].mod, 2, "new sibling"); eq(exists(state .. "/config-bad"), false, "bad cleared")
r.execs = {}; r.tick(); r.tick(); eq(#r.execs, 0, "no change → no reload")

-- 4 runtime failure (half-applied) → mark bad + reload; the reload lands on last good without touching the repo config
write("hypr/hyprland.lua", main("v2", true))
r = load()
eq(r.ran[1].tag, "v2", "runtime: repo tried"); eq(r.reload, true, "runtime → reload"); eq(#r.binds, 0, "reload pending: no binds")
r = load()
eq(#r.ran, 1, "after reload: one run"); eq(r.ran[1].tag, "v1", "after reload = last good"); eq(r.reload, false, "no reload loop")
eq(r.toast ~= nil, true, "runtime toast")

-- 5 hard error at top level, same path
write("hypr/hyprland.lua", 'error("top")\n')
r = load(); eq(r.reload, true, "throw → reload")
r = load(); eq(r.ran[1].tag, "v1", "throw → last good")

-- 6 no last-good copy: syntax error / runtime failure → minimal binds, never a reload loop
os.execute(("rm -rf '%s/last-good'"):format(state))
write("hypr/hyprland.lua", "((\n")
r = load(); eq(#r.binds, 14, "syntax, no copy → minimal binds"); eq(r.reload, false, "no reload")
write("hypr/hyprland.lua", main("v3", true))
r = load(); eq(#r.binds, 14, "runtime, no copy → minimal binds"); eq(r.reload, false, "no reload")

-- 7 crash note (hypr-shim restarted Hyprland after a crash) → toast once, config untouched
os.execute(("rm -rf '%s'"):format(state)); os.execute(("mkdir -p '%s'"):format(state))
local slurp = function(p) local f = io.open(p); if not f then return nil end; local x = f:read("a"); f:close(); return x end
local put = function(name, x) local f = assert(io.open(state .. "/" .. name, "w")); f:write(x); f:close() end
write("hypr/mod.lua", "return 1\n"); write("hypr/hyprland.lua", main("g1"))
put("crash-note", "15:01 restarted")
r = load(); eq(r.ran[1].tag, "g1", "note: repo runs"); eq(r.toast ~= nil, true, "note: toast"); eq(exists(state .. "/crash-note"), true, "note stays until shown")
r = load(); eq(r.toast ~= nil, true, "note: survives a second load at start")
os.remove(state .. "/crash-note") -- what the shell command does when it shows it (mv)
r = load(); eq(r.toast, nil, "note: once")

-- 8 Hyprland died inside the load of this config (loading marker left behind) → last good, marked bad
write("hypr/hyprland.lua", main("g2"))
local parts, p = {}, io.popen(("cd '%s' && ls hypr/*.lua leader/*.lua"):format(repo))
for rel in p:lines() do parts[#parts + 1] = rel .. "\0" .. slurp(repo .. "/" .. rel) end
p:close(); put("loading", table.concat(parts, "\0"))
r = load()
eq(r.ran[1].tag, "g1", "died loading → last good"); eq(exists(state .. "/config-bad"), true, "died loading: bad"); eq(exists(state .. "/loading"), false, "marker cleared")
os.remove(state .. "/config-bad"); os.remove(state .. "/config-bad.err") -- yot-config retry
r = load(); eq(r.ran[1].tag, "g2", "retry → repo"); eq(exists(state .. "/loading"), false, "clean load leaves no marker")

-- 9 out of time (a slow disk): not a broken config. Loads again, and the start hooks the first load never reached run then, once
local hooks = function(stop)
  return "package.loaded.mod = nil; require('mod'); hl.on('hyprland.start', function() RAN.a = (RAN.a or 0) + 1 end)\n"
    .. (stop and "error('[Lua] execution timed out in config reload')\n" or "")
    .. "hl.on('hyprland.start', function() RAN.b = (RAN.b or 0) + 1 end)\n"
end
local fire = function(x) for _, f in ipairs(x.start) do f() end end
write("hypr/hyprland.lua", hooks(true))
r = load(); eq(r.reload, true, "slow → again"); eq(r.toast, nil, "slow: no toast"); eq(exists(state .. "/config-bad"), false, "slow: not bad"); eq(#r.binds, 14, "slow: minimal binds meanwhile")
fire(r); eq(r.ran.a, 1, "first hook ran"); eq(r.ran.b, nil, "second was never reached")
r = load(); eq(r.reload, true, "slow again"); eq(r.ran.a, nil, "first hook not twice")
write("hypr/hyprland.lua", hooks(false)) -- the same config, this time quick enough
r = load(); eq(r.reload, false, "loaded"); eq(r.ran.a, nil, "first hook not twice"); eq(r.ran.b, 1, "second runs late"); eq(exists(state .. "/slow"), false, "slow cleared")
r = load(); eq(r.ran.b, nil, "a later reload runs none")
write("hypr/hyprland.lua", hooks(true))
for _ = 1, 8 do r = load(); eq(exists(state .. "/config-bad"), false, "still trying") end
r = load(); eq(exists(state .. "/config-bad"), true, "eight times too slow → bad"); eq(exists(state .. "/slow"), false, "count cleared")

os.execute(("rm -rf '%s'"):format(tmp))
print(("init.lua ok · %d checks"):format(n))
