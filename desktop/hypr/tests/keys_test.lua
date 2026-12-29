-- keys.lua on a mock hl: lua tests/keys_test.lua <dir of keys.lua>. What a binding tells the key display (bin/show-keys), and that it still does its work
local dir = arg[1] or "."
local tmp = os.tmpname(); os.remove(tmp); os.execute("mkdir -p '" .. tmp .. "/yotland'")
local getenv = os.getenv
os.getenv = function(k) return (k == "XDG_RUNTIME_DIR" or k == "XDG_STATE_HOME") and tmp or getenv(k) end
YOT = { root = dir .. "/.." }
local said, done, bound = {}, {}, {}
hl = {
  dsp = { event = function(s) return { event = s } end },
  dispatch = function(d) if d.event then said[#said + 1] = d.event else done[#done + 1] = d.act end end,
  bind = function(k, d, o) bound[k] = { d, o } end,
  define_submap = function(_, f) f() end,
}
local n = 0
local eq = function(a, b, msg) n = n + 1; assert(a == b, ("%s: %s ~= %s"):format(msg, tostring(a), tostring(b))) end
local K = dofile(dir .. "/keys.lua")
local act = function(s) return { act = s } end
K.apply({
  K.one("a", "M-d", "launcher", act("launcher")), K.one("a", "M-S-n", "name", function() done[#done + 1] = "name" end),
  K.one("a", "M-Left", "border", act("border"), { repeating = true }), K.one("a", "C-Tab", "tabs", act("tabs")), K.one("a", "Print", "shot", act("shot")),
  K.one("a", "M-mouse:272", "drag", act("drag"), { mouse = true }), K.one("a", "M-mouse_up", "wheel", act("wheel")),
  K.submap("typing", { K.one("a", "M-x", "in a submap", act("sub")) })[1],
})
local press = function(k) local d = bound[k][1]; if type(d) == "function" then d() else hl.dispatch(d) end end
local all = { { "SUPER + d", "launcher", "ks M-d" }, { "SUPER + SHIFT + n", "name", "ks M-S-n" }, { "SUPER + Left", "border", "ks M-Left" }, { "CTRL + Tab", "tabs" }, { "Print", "shot" }, { "SUPER + x", "sub" } }
local flag = function(s) local f = io.open(tmp .. "/yotland-show-keys", "w"); f:write(s); f:close() end
press("SUPER + d"); eq(io.open(tmp .. "/yotland/keys-used.log"), nil, "nobody asked: nothing is counted")
os.execute("mkdir -p '" .. tmp .. "/yotland'"); io.open(tmp .. "/yotland/keys-used.log", "w"):close()
local round = function(on, why)
  for _, a in ipairs(all) do
    said, done = {}, {}; press(a[1])
    eq(done[1], a[2], why .. ", works: " .. a[1]); eq(#done, 1, why .. ", once: " .. a[1]); eq(said[1], on and a[3] or nil, why .. ", says: " .. a[1])
  end
end
round(false, "never asked"); flag("1\n"); round(true, "on"); flag("0\n"); round(false, "off"); flag(""); round(false, "empty file")
eq(type(bound["SUPER + mouse:272"][1]), "table", "a mouse binding stays a dispatcher")
eq(bound["SUPER + Left"][2].repeating, true, "a held key still repeats")
local log = io.open(tmp .. "/yotland/keys-used.log"):read("*a")
eq(select(2, log:gsub("M%-d", "")), 4, "counted once a press"); eq(log:find("M-Left", 1, true), nil, "held keys are not counted")
-- your own rows: the key you name leaves ours, the rest of that row stays
local rows = K.mine({ K.one("a", "M-d", "launcher", act("launcher")), K.many("a", "M-hj", "focus", "M-", { { "h", 1 }, { "j", 2 } }, act), K.row("a", "C-Tab", "shown only", {}) },
  { K.one("b", "M-d", "mine", act("mine")), K.one("b", "M-h", "mine too", act("mine")) })
eq(#rows, 4, "ours without a key is gone"); eq(rows[1].binds[1][1], "M-j", "half a row stays"); eq(rows[2].desc, "shown only", "rows without keys stay"); eq(rows[3].desc, "mine", "yours come last")
os.execute("rm -r '" .. tmp .. "'")
print(n .. " checks ok")
