-- lua tests/aside_test.lua <dir of aside.lua>: which side a window goes to, how far, what stays in view
local S = dofile((arg[1] or ".") .. "/aside.lua")({ state_dir = "/nowhere" })
local n = 0
local eq = function(a, b, msg) n = n + 1; assert(a == b, ("%s: %s ~= %s"):format(msg, tostring(a), tostring(b))) end
local M = { x = 0, y = 0, w = 1536, h = 960 }
local box = function(x, y, w, h, floating) return { x = x, y = y, w = w, h = h, floating = floating } end
local says = function(units, beyond, want, msg)
  local out = {}
  for i, p in ipairs(S.plan(units, M, beyond or {})) do out[i] = p.edge .. p.n end
  eq(table.concat(out, " "), want, msg)
end

says({ box(82, 60, 1372, 818) }, nil, "l1", "one window: left")
says({ box(55, 60, 900, 818), box(1000, 60, 480, 818) }, nil, "l1 r1", "two columns part")
says({ box(41, 60, 450, 818), box(543, 60, 450, 818), box(1045, 60, 450, 818) }, nil, "l2 l1 r1", "three: the lower of two on a side stands further in")
says({ box(55, 60, 700, 400), box(55, 480, 700, 400), box(800, 60, 700, 818) }, nil, "l1 l1 r1", "rows share a sliver")
says({ box(55, 60, 900, 818), box(100, 300, 400, 300, true) }, nil, "l2 l1", "floating over a tile")
says({ box(1000, 300, 400, 300, true) }, { r = true }, "l1", "a screen on the right: a floating window goes left")
says({ box(1000, 300, 400, 300) }, { r = true }, "r1", "a tile is drawn on its own screen only")
says({ box(1000, 300, 400, 300, true) }, { l = true, r = true }, "b1", "screens on both sides: down")

local b = S.beyond(M, { box(1536, 0, 1920, 1080) }); eq(b.r, true, "a screen on the right"); eq(b.l, nil, "none on the left")
b = S.beyond(M, { box(-1920, 2000, 1920, 1080), box(0, -1080, 1920, 1080) }); eq(b.l, nil, "a screen past the corner"); eq(b.r, nil, "above")
b = S.beyond({ x = 100, y = 0, w = 10, h = 10 }, { box(0, 0, 100, 10) }); eq(b.l, true, "left of a screen that starts at 100")

local w = box(55.25, 60, 900, 818)
local x, y = S.park(w, { edge = "l", n = 1 }, M); eq(x + w.w, 14.25, "left: 14 px in view, the fraction kept"); eq(y, 60, "no step up or down")
eq((S.park(w, { edge = "l", n = 2 }, M)) + w.w, 28.25, "the second one"); eq((S.park(w, { edge = "r", n = 1 }, M)), 1522.25, "right")
x, y = S.park(w, { edge = "b", n = 1 }, M); eq(x, 55.25, "down: x stays"); eq(y, 946, "down: 14 px in view")
eq((S.park(w, { edge = "l", n = 1 }, { x = 1536, y = 0, w = 1920, h = 1080 })) + w.w, 1550.25, "on the second screen")
print(n .. " checks ok")
