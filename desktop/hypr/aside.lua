-- aside.lua · M-` clears the desk: every window of this workspace glides to its side and stands there, a sliver in view, the
-- wallpaper free between them, like curtains. Loaded by hyprland.lua: require("aside")(ctx).
--   tap: they stay aside until the next press · held longer than HOLD: letting go brings them back
-- Back by themselves: a click on a sliver, a focus by key or by a program, a window key, a new window, another workspace, a reload.
-- Sideways only: the bar is at the top, the dock comes up at the bottom. Tiled windows get their place from the layout (`parked`), so
-- nothing of the arrangement changes; floating ones are moved by an offset, taken back later. A fullscreen window: the key does nothing.
local S = {}
S.SLIVER, S.HOLD, S.NEAR = 14, 300, 24 -- px in view · ms · px around a sliver that still count as a click on it

---------------- pure geometry (tests/aside_test.lua) ----------------
S.monbox = function(m) return { x = m.x, y = m.y, w = m.width / m.scale, h = m.height / m.scale } end

-- the nearer side, by the middle; as near to both (one wide window) → left
S.side = function(b, m) return b.x + b.w / 2 <= m.x + m.w / 2 + 1 and "l" or "r" end

-- is there another screen beyond that edge? A floating window would show up on it
S.beyond = function(m, others)
  local near = function(a, b) return math.abs(a - b) < 2 end
  local out = {}
  for _, o in ipairs(others) do
    if o.y < m.y + m.h and m.y < o.y + o.h then
      if near(o.x + o.w, m.x) then out.l = true end
      if near(m.x + m.w, o.x) then out.r = true end
    end
  end
  return out
end

-- units = { x, y, w, h, floating }, lowest first → for each { edge, n }: n-th sliver from that edge. The topmost window stands
-- outermost, so each one below it still shows; windows one above the other (rows) share an n
S.plan = function(units, m, beyond)
  local out = {}
  for i = #units, 1, -1 do
    local b, e, n = units[i], nil, 1
    e = S.side(b, m)
    if b.floating and beyond[e] then e = e == "l" and "r" or "l"; if beyond[e] then e = "b" end end
    for j = i + 1, #units do
      local o = units[j]
      local meet = e == "b" and b.x < o.x + o.w and o.x < b.x + b.w or e ~= "b" and b.y < o.y + o.h and o.y < b.y + b.h
      if out[j].edge == e and meet then n = math.max(n, out[j].n + 1) end
    end
    out[i] = { edge = e, n = n }
  end
  return out
end

-- where box b stands aside, whole pixels from where it was: a fraction kept = the same size after rounding
S.park = function(b, p, m)
  local by = function(d) return math.floor(d + 0.5) end
  if p.edge == "l" then return b.x + by(m.x + S.SLIVER * p.n - b.w - b.x), b.y end
  if p.edge == "r" then return b.x + by(m.x + m.w - S.SLIVER * p.n - b.x), b.y end
  return b.x, b.y + by(m.y + m.h - S.SLIVER * p.n - b.y)
end

---------------- hyprland side ----------------
return function(ctx) -- ctx = { state_dir, place = f(ws id): lay its tiles out again, bar = f(w): height of the tab bar above a floating group }
  if not hl then return S end -- tests: geometry only
  local A, st = {}, {} -- st: ws id → { mon, at = { stable_id → { edge, n } }, moved = { address → { dx, dy } }, active }
  local FILE, HERE = ctx.state_dir .. "/aside", tostring(os.getenv("HYPRLAND_INSTANCE_SIGNATURE"))
  local sel = function(a) return "address:" .. a end
  local keep = {} -- an unreferenced timer is collected and never fires
  local timer = function(name, f, ms) keep[name] = hl.timer(f, { timeout = ms, type = "oneshot" }) end

  -- floating windows know their old place only through us → on disk while they are aside, for a reload
  local save = function()
    local rows = {}
    for _, s in pairs(st) do for a, d in pairs(s.moved) do rows[#rows + 1] = ("%s %d %d\n"):format(a, d[1], d[2]) end end
    if #rows == 0 then return os.remove(FILE) end
    local f = io.open(FILE, "w")
    if f then f:write(HERE, "\n", table.concat(rows)); f:close() end
  end
  local shift = function(a, dx, dy)
    local w = hl.get_window(sel(a))
    if w and w.floating then hl.dispatch(hl.dsp.window.move({ x = dx, y = dy, relative = true, window = sel(a) })) end
  end
  hl.on("config.reloaded", function()
    local f = io.open(FILE, "r")
    if not f then return end
    local text = f:read("a"); f:close(); os.remove(FILE)
    if text:match("^[^\n]*") ~= HERE then return end
    for a, dx, dy in text:gmatch("(%S+) (%-?%d+) (%-?%d+)\n") do shift(a, -tonumber(dx), -tonumber(dy)) end
  end)

  local click, let_go
  local go = function(ws)
    local m, others, units, at, moved = S.monbox(ws.monitor), {}, {}, {}, {}
    for _, o in ipairs(hl.get_monitors()) do if o.name ~= ws.monitor.name then others[#others + 1] = S.monbox(o) end end
    for _, floating in ipairs({ false, true }) do -- lowest first
      for _, w in ipairs(hl.get_workspace_windows(ws.id) or {}) do
        if (w.fullscreen or 0) ~= 0 then return false end
        if w.floating == floating and (not w.group or w.group.current.address == w.address) then -- a tab group = one
          local bar = floating and ctx.bar(w) or 0
          units[#units + 1] = { win = w, x = w.at.x, y = w.at.y - bar, w = w.size.x, h = w.size.y + bar, floating = floating }
        end
      end
    end
    if #units == 0 then return false end
    for i, p in ipairs(S.plan(units, m, S.beyond(m, others))) do
      local u = units[i]
      for _, t in ipairs(u.win.group and u.win.group.members or { u.win }) do at[tostring(t.stable_id)] = p end
      if u.floating then
        local x, y = S.park(u, p, m)
        moved[u.win.address] = { x - u.x, y - u.y }
      end
    end
    local active = hl.get_active_window()
    st[ws.id] = { mon = ws.monitor.name, at = at, moved = moved, active = active and active.address }
    save()
    click:set_enabled(true)
    ctx.place(ws.id)
    for a, d in pairs(moved) do shift(a, d[1], d[2]) end
    return true
  end

  local back = function(id)
    local s = st[id]
    if not s then return end
    st[id] = nil
    if not next(st) then click:set_enabled(false) end
    ctx.place(id)
    for a, d in pairs(s.moved) do shift(a, -d[1], -d[2]) end
    save()
    return s
  end
  A.back = function() for id in pairs(st) do back(id) end end
  local later = function(id) timer("later" .. id, function() back(id) end, 1) end -- out of an event: Hyprland is still busy with the window

  -- the layout asks for each tile: x of a box from x to x + w, on a screen from m0 to m1; nil = its usual place
  A.parked = function(id, key, x, w, m0, m1)
    local p = st[id] and st[id].at[key]
    return p and (S.park({ x = x, y = 0, w = w, h = 0 }, p, { x = m0, y = 0, w = m1 - m0, h = 0 }))
  end

  -- the key
  local press, held, mine = 0, false, nil
  A.key = function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    if st[ws.id] then
      local was = back(ws.id).active
      if was and (hl.get_active_window() or {}).address ~= was and hl.get_window(sel(was)) then hl.dispatch(hl.dsp.focus({ window = sel(was) })) end
      return
    end
    if not go(ws) then return end
    press, held, mine = press + 1, false, ws.id
    local this = press
    let_go:set_enabled(true)
    timer("hold", function() if this == press then held = true end end, S.HOLD)
  end
  -- bound only while they are needed. Any modifiers: Super may be up before `
  let_go = hl.bind("grave", function()
    let_go:set_enabled(false)
    press = press + 1
    if held then back(mine) end
  end, { release = true, ignore_mods = true, non_consuming = true, description = "clear the desk: let go" })
  click = hl.bind("mouse:272", function()
    local c = hl.get_cursor_pos()
    for id, s in pairs(st) do
      for _, w in ipairs(hl.get_workspace_windows(id) or {}) do
        if s.at[tostring(w.stable_id)] and c.x > w.at.x - S.NEAR and c.x < w.at.x + w.size.x + S.NEAR and c.y > w.at.y - S.NEAR and c.y < w.at.y + w.size.y + S.NEAR then
          back(id)
          return -- the click ends here: it would land on whatever the window has at its edge
        end
      end
    end
    return { pass_event = true }
  end, { ignore_mods = true, description = "clear the desk: click a window" })
  let_go:set_enabled(false); click:set_enabled(false)

  -- a window key acts on windows in their places
  A.first = function(dsp)
    return function()
      A.back()
      if type(dsp) == "function" then return dsp() end
      return hl.dispatch(dsp)
    end
  end
  hl.on("keybinds.submap", function(name) if tostring(name):match("^arp/w") then A.back() end end) -- leader w: the same keys

  local of = function(w) -- the workspace this window stands aside on
    for id, s in pairs(st) do if w and s.at[tostring(w.stable_id)] then return id end end
  end
  local arrives = function(w) local id = w and w.workspace and w.workspace.id; if st[id] then later(id) end end
  hl.on("window.open_early", arrives)
  hl.on("window.open", arrives)
  -- Desktop::eFocusReason: key, dispatcher, into a group, activated (dock, notification), window switches. Not the pointer (1), and
  -- not "click" (5): Hyprland says that at every refocus of its own; clicks have the binding above
  local MEANT = { [2] = true, [3] = true, [4] = true, [7] = true, [8] = true, [9] = true, [10] = true }
  hl.on("window.active", function(w, why) local id = MEANT[why] and of(w); if id then later(id) end end)
  hl.on("window.fullscreen", function(w) local id = of(w); if id and (w.fullscreen or 0) ~= 0 then later(id) end end)
  hl.on("window.move_to_workspace", function(w) local id = of(w); if id then later(id) end end)
  hl.on("workspace.active", function(ws)
    for id, s in pairs(st) do if ws and ws.id ~= id and ws.monitor and ws.monitor.name == s.mon then later(id) end end
  end)
  hl.on("workspace.move_to_monitor", function(ws) if ws and st[ws.id] then later(ws.id) end end)
  return A
end
