-- monitor keys , . : lua tests/monitors_test.lua <hypr dir>. mon_toward is pure: cut out of hyprland.lua and run alone
local src = assert(io.open((arg[1] or ".") .. "/hyprland.lua")):read("a")
local toward = assert(load(assert(src:match("\n(local function mon_toward.-\nend\n)"), "mon_toward is gone") .. "return mon_toward"))()
local n = 0
local eq = function(a, b, msg) n = n + 1; assert(a == b, ("%s: %s ~= %s"):format(msg, tostring(a), tostring(b))) end
local mon = function(name, x, y, w, h, scale) return { name = name, x = x, y = y, width = w, height = h, scale = scale } end
local lap, none = mon("lap", 778, 2520, 3840, 2160, 2), mon("FALLBACK", 0, 0, 1920, 1080, 1)

for where, dell in pairs({ above = mon("dell", 458, 1080, 3840, 2160, 1.5), right = mon("dell", 2698, 0, 3840, 2160, 1), left = mon("dell", -1782, 2520, 3840, 2160, 1.5), same = mon("dell", 778, 2520, 3840, 2160, 2) }) do
  for _, back in ipairs({ true, false }) do
    eq(toward({ lap, dell, none }, lap, back), "dell", "two, " .. where .. ": from the laptop")
    eq(toward({ lap, dell, none }, dell, back), "lap", "two, " .. where .. ": and back")
  end
end
eq(toward({ lap, none }, lap, true), nil, "one screen: nowhere to go")
local l, m, r = mon("l", 0, 0, 1920, 1080, 1), mon("m", 1920, 0, 1920, 1080, 1), mon("r", 3840, 0, 1920, 1080, 1)
eq(toward({ l, m, r }, m, true), "l", "three: left"); eq(toward({ l, m, r }, m, false), "r", "three: right"); eq(toward({ l, m, r }, l, true), nil, "three: the edge")
print(("ok, %d checks"):format(n))
