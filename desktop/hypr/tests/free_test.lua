-- M-A-v's places: lua free_test.lua <hypr dir>
local F = dofile((arg[1] or "desktop/hypr") .. "/free.lua")()
local function ok(what, v) if not v then print("FAIL " .. what); os.exit(1) end end
local a = { x = 40, y = 70, w = 1456, h = 750 }
for n = 1, 12 do
  local b = F.place(n, a)
  ok(n .. ": one place each", #b == n)
  for i, p in ipairs(b) do
    ok(n .. ": inside", p.x >= a.x and p.y >= a.y and p.x + p.w <= a.x + a.w + 1 and p.y + p.h <= a.y + a.h + 1)
    for j = i + 1, n do
      local q = b[j]
      ok(n .. ": no two in line", p.x ~= q.x and p.y ~= q.y)
      local ox, oy = math.min(p.x + p.w, q.x + q.w) - math.max(p.x, q.x), math.min(p.y + p.h, q.y + q.h) - math.max(p.y, q.y)
      if n <= 5 and ox > 0 and oy > 0 then ok(n .. ": covers no more than a corner", ox * oy < .12 * math.min(p.w * p.h, q.w * q.h)) end
    end
  end
end
print("free ok")
