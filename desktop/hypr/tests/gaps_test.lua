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
print("gaps ok")
