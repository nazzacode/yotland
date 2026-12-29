-- layout_test.lua · the layout against a mock hl that replays Hyprland 0.56's call order (read from source):
--   drag start: tiled removeTarget (window not yet floating) → floating; drop: re-tile = newTarget (no focal point).
--   resize: layout_msg "resize <i> <dx> <dy> <corner>" (+ recalculate).
--   out_of_group / group:add: targets change, recalc.
-- lua tests/layout_test.lua <dir with layout.lua>
package.path = arg[1] .. "/?.lua;" .. package.path
local A = { x = 0, y = 0, w = 1200, h = 600 }
local wins, targets, cursor, provider, timers, handlers = {}, {}, { x = 0, y = 0 }, nil, {}, {}
local function recalc()
  for i, t in ipairs(targets) do t.index = i end
  provider.recalculate({ area = A, targets = targets })
end
local function msg(m) local r = provider.layout_msg({ area = A, targets = targets }, m); recalc(); return r end
local function target_of(w)
  for i, t in ipairs(targets) do
    if t.window == w or (w.group and t.window.group == w.group) then return t, i end
  end
end
local function mk_target(w)
  return { window = w, box = { x = 0, y = 0, w = 0, h = 0 }, place = function(self, b)
    self.box = b
    for _, m in ipairs(self.window.group and self.window.group.members or { self.window }) do
      m.at, m.size = { x = b.x, y = b.y }, { x = b.w, y = b.h }
    end
  end }
end
local function activate(w) for _, o in pairs(wins) do o.active = (o == w) end end

hl = {
  layout = { register = function(_, p) provider = p end },
  get_cursor_pos = function() return cursor end,
  get_workspace_windows = function(id)
    local out = {}
    for _, w in pairs(wins) do if w.workspace.id == id then out[#out + 1] = w end end
    table.sort(out, function(a, b) return a.stable_id < b.stable_id end)
    return out
  end,
  get_active_window = function() for _, w in pairs(wins) do if w.active then return w end end end,
  get_window = function(q) for _, w in pairs(wins) do if "address:" .. w.address == q then return w end end end,
  dispatch = function(f) return f() end,
  timer = function(f) timers[#timers + 1] = f end,
  on = function(event, f) handlers[event] = f end,
}
local function ungroup(w) -- group->remove(w), or a lone window's target goes
  local t, i = target_of(w)
  local g = w.group
  if not g then table.remove(targets, i) return end
  for k, m in ipairs(g.members) do if m == w then table.remove(g.members, k) break end end
  g.size, w.group = #g.members, nil
  if g.size == 0 then table.remove(targets, i) elseif t.window == w then t.window = g.members[1] end
end
-- real 0.56: w's old target leaves (layout pass), then it joins; no layout pass after that
local function group_add(g, w)
  ungroup(w); recalc()
  table.insert(g.members, w); g.size = #g.members
  w.group = g
  local t = target_of(w)
  t.window = w; t:place(t.box)
end
local function mk_group(w) w.group = { members = { w }, size = 1, add = group_add } end
hl.dsp = {
  layout = function(m) return function() return msg(m) end end,
  window = {
    fullscreen_state = function(o) return function() hl.get_window(o.window).fullscreen = o.internal end end,
    move = function(o)
      return function()
        local w = hl.get_active_window()
        if o.out_of_group then
          if not w.group then return end
          ungroup(w)
          table.insert(targets, mk_target(w)); recalc()
        end
      end
    end,
  },
  focus = function(o) return function() activate(hl.get_window(o.window)) end end,
  group = { toggle = function(o) return function() mk_group(hl.get_window(o.window)) end end, move_window = function(o)
    return function()
      local w = hl.get_active_window()
      local m, i = w.group.members, nil
      for n, x in ipairs(m) do if x == w then i = n end end
      local j = (i - 1 + (o.forward and 1 or -1)) % #m + 1 -- wraps, like the native one
      m[i], m[j] = m[j], m[i]
    end
  end },
}

local STATE = os.tmpname() .. "-state"
local outer = {} -- on_outer calls: "id dv dh"
local tabstack = require("layout")(STATE, nil, function(id, dv, dh) outer[#outer + 1] = string.format("%d %g %g", id, dv, dh) end)

local nid = 0
local function open(name)
  nid = nid + 1
  local w = { name = name, stable_id = nid, address = "0x" .. nid, workspace = { id = 1 }, floating = false }
  wins[name] = w
  activate(w)
  table.insert(targets, mk_target(w)); recalc()
  return w
end
local function drag(w, x, y) -- tiled → float (removed first, then floating) → drop at cursor → re-tile
  local _, i = target_of(w)
  table.remove(targets, i); recalc()
  w.floating = true
  cursor = { x = x, y = y }
  w.floating = false
  table.insert(targets, mk_target(w)); recalc()
end
-- resize = a new mouse drag (earlier one timed out); at = cursor where it was grabbed (nil → no axis lock)
-- cont = more motion in the same drag
local function cont(w, dx, dy, corner)
  local _, i = target_of(w)
  msg(string.format("resize %d %s %s %d", i, dx, dy, corner))
end
local function resize(w, dx, dy, corner, at)
  local ts = timers
  timers = {}
  for _, f in ipairs(ts) do f() end
  cursor = at
  cont(w, dx, dy, corner)
end
local function move(w, dir) activate(w); tabstack.move(w, dir) end

-- layout as text: columns left→right, rows top→bottom, tabs joined with "+", widths in px
local function show()
  local cols = {}
  for _, t in ipairs(targets) do
    local b = t.box
    local key = math.floor(b.x + 0.5)
    cols[key] = cols[key] or { x = key, w = math.floor(b.w + 0.5), rows = {} }
    local names = {}
    for _, m in ipairs(t.window.group and t.window.group.members or { t.window }) do names[#names + 1] = m.name end
    table.insert(cols[key].rows, { y = b.y, s = table.concat(names, "+") .. "(" .. math.floor(b.h + 0.5) .. ")" })
  end
  local out = {}
  for _, c in pairs(cols) do out[#out + 1] = c end
  table.sort(out, function(a, b) return a.x < b.x end)
  local parts = {}
  for _, c in ipairs(out) do
    table.sort(c.rows, function(a, b) return a.y < b.y end)
    local rs = {}
    for _, r in ipairs(c.rows) do rs[#rs + 1] = r.s end
    parts[#parts + 1] = c.w .. ":" .. table.concat(rs, "/")
  end
  return table.concat(parts, " | ")
end

local fails = 0
local function check(label, want)
  local got = show()
  if not want then print("info " .. label .. "\n       " .. got) return end
  local ok = got == want
  if not ok then fails = fails + 1 end
  print((ok and "ok   " or "FAIL ") .. label .. (ok and "" or ("\n       want " .. want .. "\n       got  " .. got)))
end

local a, b, c = open("A"), open("B"), open("C")
check("2nd window → 2/3 | 1/3, 3rd halves the active column", "800:A(600) | 200:B(600) | 200:C(600)")
msg("equalize")
check("equalize → 3 equal columns", "400:A(600) | 400:B(600) | 400:C(600)")
move(a, "right")
check("A right → tabs with B", "600:B+A(600) | 600:C(600)")
move(a, "down")
check("A down → split under B", "600:B(300)/A(300) | 600:C(600)")
move(a, "left")
check("A left from stack → own column left", "400:A(600) | 400:B(600) | 400:C(600)")
resize(a, 100, 0, 0)
check("keyboard A wider 100", "500:A(600) | 300:B(600) | 400:C(600)")
resize(c, 100, 0, 0)
check("keyboard last col C wider 100 (B gives)", "500:A(600) | 200:B(600) | 500:C(600)")
resize(c, -400, 0, 4)
check("mouse: C left edge dragged far left → B clamped at MIN 160", "500:A(600) | 160:B(600) | 540:C(600)")
msg("equalize")
check("equalize", "400:A(600) | 400:B(600) | 400:C(600)")
resize(b, 50, 0, 8)
check("mouse: B right edge +50", "400:A(600) | 450:B(600) | 350:C(600)")
resize(b, 50, 0, 4)
check("mouse: B left edge +50 (A grows)", "450:A(600) | 400:B(600) | 350:C(600)")
-- outer edges → gaps, columns untouched. 3 cols: side margin = budget / 3.4 → out.h moves 1.7 per px
local function outer_is(label, want, layout)
  local got = table.concat(outer, ",")
  outer = {}
  check(label .. " (layout)", layout)
  if got ~= want then print("FAIL " .. label .. ": on_outer " .. got .. " ≠ " .. want); os.exit(1) end
end
resize(a, -10, 0, 4, { x = 2, y = 300 })
outer_is("mouse: A left (outer) edge out 10 → out.h −17", "1 0 -17", "450:A(600) | 400:B(600) | 350:C(600)")
cont(a, 0, 30, 6)
outer_is("…same drag, mouse goes down → nothing (side grab: x only)", "", "450:A(600) | 400:B(600) | 350:C(600)")
resize(c, -10, 0, 8, { x = 1198, y = 300 })
outer_is("mouse: C right (outer) edge in 10 → out.h +17", "1 0 17", "450:A(600) | 400:B(600) | 350:C(600)")
resize(b, 0, -5, 1, { x = 650, y = 2 })
outer_is("mouse: B top (outer) edge up 5 → out.v −5", "1 -5 0", "450:A(600) | 400:B(600) | 350:C(600)")
cont(b, 20, 0, 5)
outer_is("…same drag, mouse goes right → nothing, columns stay", "", "450:A(600) | 400:B(600) | 350:C(600)")
resize(a, -10, 7, 6, { x = 5, y = 595 })
outer_is("mouse: A bottom-left corner → both margins −8.5 (mean)", "1 -8.5 -14.45", "450:A(600) | 400:B(600) | 350:C(600)")
cont(a, -10, 0, 6)
outer_is("…same corner drag, sideways only → still both, equal", "1 -5 -8.5", "450:A(600) | 400:B(600) | 350:C(600)")
resize(a, 50, 0, 8, { x = 448, y = 300 })
outer_is("mouse: A right edge (inner) → columns, no gaps", "", "500:A(600) | 350:B(600) | 350:C(600)")
msg("equalize")
drag(a, 1000, 450) -- during drag: B | C at 600 each; (1000,450) = C's column, middle, lower half
check("drag A → lower middle of C: stacks under C", "600:B(600) | 600:C(300)/A(300)")
drag(a, 300, 100)
check("drag A → upper middle of B: stacks above B", "600:A(300)/B(300) | 600:C(600)")
drag(a, 1150, 300)
check("drag A → right quarter of C: new column right", "400:B(600) | 400:C(600) | 400:A(600)")
drag(a, 20, 300)
check("drag A → left quarter of B: new column left", "400:A(600) | 400:B(600) | 400:C(600)")
drag(b, 900, 590)
check("drag B → lower middle of C (B's column gone during drag)", "600:A(600) | 600:C(300)/B(300)")
move(b, "up")
check("B up → reorder within column", "600:A(600) | 600:B(300)/C(300)")
resize(b, 0, 100, 2)
check("mouse: B bottom edge +100", "600:A(600) | 600:B(400)/C(200)")
-- sideways: into the neighbour's tabs, never a column in between; out only where there is no neighbour
msg("equalize")
cursor = { x = 900, y = 590 } -- a pop-out must not read as a mouse drop here
move(c, "left")
check("C (stacked) left → straight into A's tabs, far end", "600:C+A(600) | 600:B(600)")
move(c, "right")
check("C right → reorder", "600:A+C(600) | 600:B(600)")
move(c, "right")
check("C edge tab right → straight into B's tabs", "600:A(600) | 600:B+C(600)")
move(c, "right")
check("C right again, no neighbour → own column", "400:A(600) | 400:B(600) | 400:C(600)")
move(c, "left")
check("C left → into B", "600:A(600) | 600:C+B(600)")
move(c, "left")
check("C left → into A", "600:C+A(600) | 600:B(600)")
move(c, "left")
check("C left, no neighbour → own column", "400:C(600) | 400:A(600) | 400:B(600)")
move(b, "left")
check("B left → into A", "600:C(600) | 600:B+A(600)")
move(b, "left")
check("B left → into C", "600:B+C(600) | 600:A(600)")
move(b, "right"); move(b, "right"); move(b, "right"); move(c, "left"); move(c, "right")
check("C, B walked back", "600:A+C(600) | 600:B(600)")
move(c, "down")
check("C tab, down → split under its tabs", "600:A(300)/C(300) | 600:B(600)")
-- drag a lone window onto the tab bar: native group->add on drop; it must not take over the group's slot
drag(b, 900, 300)
check("B drag → only column, upper half of C → stacks above C", "1200:A(200)/B(200)/C(200)")
move(c, "up"); move(c, "up")
move(b, "right")
check("B (stacked) right → own column", "600:C(300)/A(300) | 600:B(600)")
-- tab-bar drop (drag_into_group = 2): target leaves, then group->add → B rides in A's group target, no own target
do
  local _, i = target_of(b)
  table.remove(targets, i); recalc()
  b.floating = true; b.floating = false
  a.group = a.group or { members = { a }, size = 1 }
  table.insert(a.group.members, b); a.group.size = #a.group.members; b.group = a.group
  target_of(a).window = b
  recalc()
end
check("B dropped on A's tab bar → A+B tabs keep A's slot", "1200:C(300)/A+B(300)")
-- reload: fresh Lua state, targets re-arrive one by one, layout must hold
resize(c, 0, 120, 2)
local before = show()
package.loaded.layout = nil
tabstack = require("layout")(STATE)
local all = targets
targets = {}
for _, t in ipairs(all) do table.insert(targets, t); recalc() end
check("reload: same layout, sizes kept", before)
-- ws move: D seen on ws 2, then lands on ws 1 (listed there before its target arrives) → placed once, not twice
do
  local d = { name = "D", stable_id = 99, address = "0x99", workspace = { id = 2 }, floating = false }
  wins.D = d
  local here = targets
  targets = { mk_target(d) }; recalc()
  targets = here
  d.workspace.id = 1
  activate(b) -- the A+B target's window
  recalc()
  table.insert(targets, mk_target(d)); recalc()
  check("D moved in from ws 2 → one new column, not a duplicate", "800:C(420)/A+B(180) | 400:D(600)")
end
-- floated window keeps its key in state (drag detection); B alone on screen → right tabs into C, never stacks
do
  for _, n in ipairs({ "A", "B", "C", "D" }) do wins[n] = nil end
  targets = {}
  local e, f, g = open("E"), open("F"), open("G")
  msg("equalize")
  local _, i = target_of(e); table.remove(targets, i); e.floating = true; recalc() -- M-v: target leaves, key stays
  check("E floated → F | G", "600:F(600) | 600:G(600)")
  move(f, "right")
  check("F right (ghost E in its column) → tabs into G, no stack", "1200:G+F(600)")
  move(f, "right")
  check("F edge tab right → own column right", "600:G(600) | 600:F(600)")
  move(f, "right")
  check("F alone at right edge, right → stays", "600:G(600) | 600:F(600)")
  -- M-arrows: border moves the arrow's way
  activate(g); msg("nudge r 100")
  check("G (left col) → : its right border right", "700:G(600) | 500:F(600)")
  activate(f); msg("nudge r 100")
  check("F (last col) → : its left border right", "800:G(600) | 400:F(600)")
  msg("nudge l 200")
  check("F ← : its left border left", "600:G(600) | 600:F(600)")
  move(f, "left"); move(f, "down")
  check("F into G, down → stacked", "1200:G(300)/F(300)")
  activate(g); msg("nudge d 60")
  check("G (top) ↓ : its bottom border down", "1200:G(360)/F(240)")
  activate(f); msg("nudge d 60")
  check("F (bottom) ↓ : its top border down", "1200:G(420)/F(180)")
  -- send a tab off-ws: popped out, marked leaving → takes no column on the way
  move(f, "up"); move(f, "right"); move(f, "left")
  check("F tabbed back into G", "1200:F+G(600)")
  activate(f); tabstack.leaving(f)
  hl.dsp.window.move({ out_of_group = true })()
  check("leaving F popped out → G keeps the screen (F unplaced, off to ws 3)", "1200:G(600)/F(0)")
  -- arrival on an unfocused weighted ws: one column of average width
  local _, fi = target_of(f); table.remove(targets, fi); f.workspace = { id = 3 }
  local h = open("H"); activate(g); msg("nudge r 400") -- G 1000 | H 200 (weights 5:1 → avg 3)
  check("G | H weighted", "1000:G(600) | 200:H(600)")
  nid = nid + 1
  local i2 = { name = "I", stable_id = nid, address = "0x" .. nid, workspace = { id = 1 }, floating = false }
  wins.I = i2
  activate(f) -- focus is on the sending ws (follow = false)
  table.insert(targets, mk_target(i2)); recalc()
  check("I arrives unfocused → avg-width column (weight 3 of 9), G:H ratio kept", "667:G(600) | 133:H(600) | 400:I(600)")
end
-- presets, swap, mirror, transpose, centre
do
  for _, n in pairs({ "E", "F", "G", "H", "I" }) do wins[n] = nil end
  targets = {}
  local p, q, r = open("P"), open("Q"), open("R")
  msg("equalize")
  activate(q); msg("preset w")
  check("Q preset → ½, P:R ratio kept", "300:P(600) | 600:Q(600) | 300:R(600)")
  msg("preset w")
  check("Q preset → ⅔", "200:P(600) | 800:Q(600) | 200:R(600)")
  msg("preset w")
  check("Q preset wraps → ⅓", "400:P(600) | 400:Q(600) | 400:R(600)")
  activate(p); msg("nudge r 200")
  check("P wider", "600:P(600) | 200:Q(600) | 400:R(600)")
  activate(q); msg("centre")
  check("Q centre → P and R share the rest", "500:P(600) | 200:Q(600) | 500:R(600)")
  activate(p); msg("swap r")
  check("P swap → trades with Q, slots keep sizes", "500:Q(600) | 200:P(600) | 500:R(600)")
  msg("mirror")
  check("mirror", "500:R(600) | 200:P(600) | 500:Q(600)")
  msg("transpose")
  check("transpose → one column of rows", "1200:R(200)/P(200)/Q(200)")
  activate(q); msg("preset h")
  check("Q height preset → ½", "1200:R(150)/P(150)/Q(300)")
  msg("swap u")
  check("Q swap up → trades with P, row sizes stay", "1200:R(150)/Q(150)/P(300)")
  msg("transpose")
  check("transpose back → columns", "400:R(600) | 400:Q(600) | 400:P(600)")
end
-- a maximised tab closes: the columns beside it come back; alone on the workspace, the next tab stays maximised
do
  local is = function(label, got, want)
    if got ~= want then fails = fails + 1 end
    print((got == want and "ok   " or "FAIL ") .. label .. (got == want and "" or (" · want " .. want .. " got " .. tostring(got))))
  end
  local close = function(w) -- real 0.56: the event, then the next tab takes over focus and "maximised", then timers
    local g, fs = w.group, w.fullscreen
    handlers["window.close"](w)
    ungroup(w); wins[w.name] = nil; recalc()
    local n = g.members[1]
    activate(n); n.fullscreen = fs
    local ts = timers; timers = {}
    for _, f in ipairs(ts) do f() end
    return n
  end
  local fresh = function()
    for n in pairs(wins) do wins[n] = nil end
    targets = {}
    local t1, t2 = open("T1"), open("T2")
    mk_group(t1); group_add(t1.group, t2); recalc()
    t2.fullscreen = 1
    return t2
  end
  is("maximised tab closes, nothing beside it → next tab maximised", close(fresh()).fullscreen, 1)
  local t2 = fresh(); open("T3")
  is("maximised tab closes beside a column → column back", close(t2).fullscreen, 0)
end
-- windows that replace each other, then a config reload: the weights are read from the file. Once 0.000 → NaN → Hyprland aborted
do
  for n in pairs(wins) do wins[n] = nil end
  targets = {}
  local reload = function() package.loaded.layout = nil; require("layout")(STATE, nil, function() end); recalc() end
  local is = function(label, ok) if not ok then fails = fails + 1 end print((ok and "ok   " or "FAIL ") .. label) end
  local a = open("R0")
  for i = 1, 12 do local b = open("R" .. i); ungroup(a); wins[a.name] = nil; recalc(); a = b end
  reload()
  is("12 windows, one after the other, reload → full width", target_of(a).box.w == A.w)
  local f = io.open(STATE .. "/tabstack", "w"); f:write("1 " .. a.stable_id .. "@0.000\n"); f:close(); reload()
  is("a zero saved by an older version → full width", target_of(a).box.w == A.w)
end
-- undo, redo: every step back to where it stood, in one press each
do
  for n in pairs(wins) do wins[n] = nil end
  targets = {}
  package.loaded.layout = nil; tabstack = require("layout")(STATE, nil, function() end)
  local rest = function() for _ = 1, 4 do local ts = timers; timers = {}; for _, f in ipairs(ts) do f() end end end -- a pause
  local is = function(label, ok) if not ok then fails = fails + 1 end print((ok and "ok   " or "FAIL ") .. label) end
  local a, b, c = open("A"), open("B"), open("C"); rest()
  msg("equalize"); rest()
  local steps = { show() }
  local act = function(f) f(); rest(); steps[#steps + 1] = show() end
  act(function() move(a, "right") end)            -- tabs with B
  act(function() move(c, "left") end)             -- three tabs
  act(function() activate(c); hl.dsp.group.move_window({ forward = false })(); recalc() end) -- another order
  act(function() move(a, "down") end)             -- out, below
  act(function() resize(b, 0, 80, 2); cont(b, 0, 40, 2) end) -- one drag, many events
  act(function() move(b, "right") end)            -- alone in a column
  act(function() activate(a); msg("transpose") end)
  for i = #steps - 1, 1, -1 do is("undo gives a change", tabstack.undo(1)); rest(); check("undo → step " .. i, steps[i]) end
  is("before the sizes were made even: one more", tabstack.undo(1)); rest()
  is("nothing left: says so", not tabstack.undo(1))
  tabstack.redo(1); rest()
  for i = 2, #steps do tabstack.redo(1); rest(); check("redo → step " .. i, steps[i]) end
  is("nothing left to redo", not tabstack.redo(1))
  activate(c); tabstack.undo(1); is("the focus stays", c.active); rest()
  tabstack.redo(1); tabstack.undo(1); msg("nudge d 9"); rest() -- Hyprland's own pass just after: not a step
  is("what Hyprland does just after an undo does not cost the redo", tabstack.redo(1)); rest(); tabstack.undo(1); rest()
  -- a window opened, another closed: undo works with those that are here
  tabstack.redo(1); msg("equalize"); rest(); move(a, "right"); rest()
  local d = open("D"); rest()
  ungroup(b); wins.B = nil; recalc(); rest()
  is("undo with a new and a closed window", tabstack.undo(1)); rest()
  local seen = show(); is("each window once, none lost: " .. seen, select(2, seen:gsub("[ACD]", "")) == 3 and not seen:find("B"))
  local sum = 0; for _, t in ipairs(targets) do sum = sum + (t.box.h == A.h and t.box.w or t.box.w * t.box.h / A.h) end
  is("the screen is full", math.abs(sum - A.w) < 2)
end
os.exit(fails == 0 and 0 or 1)
