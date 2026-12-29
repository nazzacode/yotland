-- free.lua: M-A-v: the windows leave the columns and stand freely, with air round them; again: back to the columns as they were.
-- place() is geometry alone (tests/free_test.lua). Loaded by hyprland.lua: dofile(<this>)(ctx), ctx = { layout = tabstack, area }
local F = {}

-- middle and size of each window, as shares of the free room: put by hand for up to five, no two edges in one line, a corner may lie over another
local SPOTS = {
  { { .50, .50, .62, .76 } },
  { { .31, .44, .50, .70 }, { .75, .60, .42, .54 } },
  { { .28, .43, .46, .66 }, { .74, .29, .40, .46 }, { .66, .77, .44, .42 } },
  { { .25, .34, .42, .52 }, { .71, .28, .38, .44 }, { .35, .81, .36, .34 }, { .78, .75, .38, .42 } },
  { { .22, .32, .36, .48 }, { .60, .23, .32, .38 }, { .87, .45, .25, .44 }, { .32, .80, .34, .34 }, { .67, .77, .32, .36 } },
}
local function fl(v) return math.floor(v + .5) end

-- n windows in the room a → n boxes, all of them inside it
function F.place(n, a)
  local out = {}
  for i = 1, n do
    local s = SPOTS[n] and SPOTS[n][i]
    if not s then -- six and more: seeds of a sunflower
      local r, t = math.sqrt((i - .5) / n), i * 2.39996
      s = { .5 + .40 * r * math.cos(t), .5 + .37 * r * math.sin(t), .30, .36 }
    end
    local w, h = s[3] * a.w, s[4] * a.h
    local x = math.max(a.x, math.min(a.x + a.w - w, a.x + s[1] * a.w - w / 2))
    local y = math.max(a.y, math.min(a.y + a.h - h, a.y + s[2] * a.h - h / 2))
    out[i] = { x = fl(x), y = fl(y), w = fl(w), h = fl(h) }
  end
  return out
end

return function(ctx)
  if not ctx then return F end
  local was = {} -- ws id → { shot = the columns, wins = addresses set free }. Lost with a reload: then M-v puts them back one by one
  local function sel(a) return "address:" .. a end
  function F.toggle()
    local ws = hl.get_active_workspace()
    if not ws or ws.id <= 0 then return end
    local active, w0 = hl.get_active_window(), was[ws.id]
    if w0 then
      was[ws.id] = nil
      for _, a in ipairs(w0.wins) do
        local w = hl.get_window(sel(a))
        if w and w.floating and w.workspace and w.workspace.id == ws.id then hl.dispatch(hl.dsp.window.float({ action = "disable", window = sel(a) })) end
      end
      ctx.layout.restore(ws.id, w0.shot)
    else
      local wins, seen = {}, {}
      for _, w in ipairs(hl.get_workspace_windows(ws.id) or {}) do
        if not w.floating and (w.fullscreen or 0) == 0 and not seen[w.address] then
          for _, m in ipairs(w.group and w.group.members or { w }) do seen[m.address] = true end
          wins[#wins + 1] = { a = w.address, x = w.at.x, y = w.at.y }
        end
      end
      if #wins == 0 then return end
      table.sort(wins, function(p, q) if p.x ~= q.x then return p.x < q.x end return p.y < q.y end) -- each lands near where it stood
      local shot, all = ctx.layout.snap(ws.id), {}
      for i, b in ipairs(F.place(#wins, ctx.area(ws.monitor))) do
        local s = sel(wins[i].a)
        all[i] = wins[i].a
        hl.dispatch(hl.dsp.window.float({ action = "enable", window = s }))
        hl.dispatch(hl.dsp.window.resize({ x = b.w, y = b.h, window = s }))
        hl.dispatch(hl.dsp.window.move({ x = b.x, y = b.y, window = s }))
      end
      was[ws.id] = { shot = shot, wins = all }
    end
    if active then hl.dispatch(hl.dsp.focus({ window = sel(active.address) })) end
  end
  return F
end
