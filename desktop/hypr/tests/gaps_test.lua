-- the gap at the bar: lua gaps_test.lua <hypr dir>. Reads at_the_bar out of hyprland.lua and runs it alone
local src = io.open((arg[1] or "desktop/hypr") .. "/hyprland.lua"):read("*a")
local at = load(assert(src:match("(local EVEN = .-\nend)\n"), "at_the_bar not found") .. "\nreturn at_the_bar")()
local function ok(what, v) if not v then print("FAIL " .. what); os.exit(1) end end
for _, bar in ipairs({ 24, 32, 40, 48 }) do
  ok("none = none", at(0, bar) == 0)
  for v = 0, 12 do ok("small: the same at both ends", at(v, bar) == v) end
  for v = 0, 200, 4 do ok("each press moves it, bar " .. bar .. " at " .. v, at(v + 4, bar) > at(v, bar)) end
  for v = 0, 200 do ok("never back, never past the other end", at(v + 1, bar) >= at(v, bar) and at(v, bar) <= v) end
  ok("large: even from the screen's edges", at(120, bar) == 120 - bar)
end
ok("the default stays as it was", at(82, 32) == 50)
-- the dock over windows: the gap below grows to what it needs, only there and only if it is smaller
local outer = load("local ui, BAR, LOW, at_the_bar = { dock = 37, lift = 12 }, 32, false, ...\nlocal room = { ['3'] = true }\n" .. assert(src:match("(local function dock_room%(%).-end)\n"), "dock_room not found") .. "\n" .. assert(src:match("(local function outer.-\nend)\n"), "outer not found") .. "\nreturn outer")(at)
ok("room under small gaps", outer(10, 10, "3").bottom == 73 and outer(10, 10, "3").top == outer(10, 10, "4").top)
ok("only there", outer(10, 10, "4").bottom == 10)
ok("large gaps have it already", outer(82, 82, "3").bottom == 82)
print("gaps ok")
