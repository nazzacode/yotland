-- Super tapped twice: lua tests/taps_test.lua <dir of taps.lua>. The real taps.lua + the real leader engine (apgo.lua) on a mock hl
-- with a clock; Super behaves as keyd sends it (modules/leader.nix): a lone tap = XF86Tools, a combination = "SUPER + key" only.
local dir = arg[1] or "."
local tmp = os.tmpname(); os.remove(tmp)
os.execute("mkdir -p '" .. tmp .. "/state/yotland'")
local getenv = os.getenv
os.getenv = function(k) return k == "XDG_RUNTIME_DIR" and tmp or k == "HOME" and tmp or k == "XDG_STATE_HOME" and (tmp .. "/state") or getenv(k) end
YOT = { root = dir .. "/.." }
local n = 0
local eq = function(a, b, msg) n = n + 1; assert(a == b, ("%s: %s ~= %s"):format(msg, tostring(a), tostring(b))) end

local now, timers, map, sub, defining, log
local any; any = setmetatable({}, { __index = function() return any end, __call = function() return {} end })
local fresh = function()
  now, timers, map, sub, defining, log = 0, {}, { reset = {} }, "reset", "reset", {}
  hl = {
    dsp = setmetatable({ submap = function(s) return { submap = s } end }, { __index = any }),
    dispatch = function(d) if type(d) == "table" and rawget(d, "submap") then sub = d.submap end end,
    exec_cmd = function() end, config = function() end,
    timer = function(f, o) timers[#timers + 1] = { at = now + o.timeout, f = f }; return timers[#timers] end,
    define_submap = function(name, f) map[name] = map[name] or {}; local was = defining; defining = name; f(); defining = was end,
    bind = function(k, d) map[defining][k] = d end,
  }
  local taps = dofile(dir .. "/taps.lua").new({
    timer = function(f, ms) return hl.timer(f, { timeout = ms }) end,
    once = function() log[#log + 1] = "menu"; apgo.open() end,
    twice = function() hl.dispatch(hl.dsp.submap("reset")); log[#log + 1] = "exposé" end,
  })
  hl.bind("XF86Tools", taps.first)
  hl.bind("SUPER + wheel", taps.used)
  local f = function() return function() end end -- ctx helpers: actions, or makers of actions
  local acts = { __index = f }
  dofile(dir .. "/../arpeggio/apgo.lua")(setmetatable({ dir = dir .. "/../arpeggio", tree = dir .. "/../leader/tree.lua", base = "", browser = "b", files = "f", webapps = {}, tap_again = taps.again, terminal = "t", tab_move = f, on_col = f,
    scratch = setmetatable({ to = f }, acts) }, acts)).apply()
end
local wait = function(ms)
  now = now + ms
  local due = timers; timers = {}
  for _, t in ipairs(due) do if t.at <= now then t.f() else timers[#timers + 1] = t end end
end
local press = function(k)
  local d = map[sub][k]
  if type(d) == "function" then d() elseif d then hl.dispatch(d) end
end
local tap = function() press("XF86Tools") end
local combo = function(k) press("SUPER + " .. k) end
local case = function(msg, want, f) fresh(); f(); eq(table.concat(log, " "), want, msg) end

case("one tap acts at once", "menu", function() tap(); eq(sub, "arp", "menu open") end)
case("tap, tap", "menu exposé", function() tap(); wait(200); tap(); eq(sub, "reset", "menu gone") end)
case("tap, combination", "menu", function() tap(); wait(100); combo("h") end)
case("tap, combination, tap", "menu menu", function() tap(); wait(100); combo("h"); wait(100); tap() end)
case("combination, combination", "", function() combo("h"); wait(60); combo("l"); wait(60); combo("h") end)
case("combination, tap", "menu", function() combo("h"); wait(60); tap() end)
case("quick Super + wheel", "", function() combo("wheel"); wait(60); tap() end)
case("wheel, then a real tap", "menu", function() combo("wheel"); wait(450); tap() end)
case("tap, long pause, tap", "menu", function() tap(); wait(900); tap(); eq(sub, "arp", "menu stays") end)
case("a late tap starts a new pair", "menu exposé", function() tap(); wait(900); tap(); wait(200); tap() end)
case("tap, menu key, tap", "menu", function() tap(); wait(80); press("w"); eq(sub, "arp/w", "in the window menu"); wait(80); tap() end)
case("tap, key that closes the menu, tap", "menu menu", function() tap(); wait(80); press("z"); eq(sub, "reset", "closed"); wait(80); tap() end)
case("the old timer does not cut a new pair", "menu menu exposé", function() tap(); wait(200); press("Escape"); wait(100); tap(); wait(200); tap() end)

-- menu, sheet and key agree
local src = assert(io.open(dir .. "/hyprland.lua")):read("a")
eq(src:find('"M%-S%-f"[^\n]*expos'), nil, "Exposé has left M-S-f") -- the key is the video's now
eq(src:find('"tap M twice"', 1, true) ~= nil, true, "in the key sheet")
fresh()
eq(apgo.chordkey("tap M twice"), nil, "a label, not a key to bind")
eq(map["arp/Tab"].e ~= nil, true, "in the leader menu: Tab e")
eq(assert(io.open(tmp .. "/state/yotland/apgo.json")):read("a"):find('"d":"exposé","p":"Tab/e","chord":"tap M twice"', 1, true) ~= nil, true, "taught in the menu")
os.execute("rm -rf '" .. tmp .. "'")
print(n .. " checks ok")
