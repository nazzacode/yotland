-- Touchpad gestures. Fingers 3 or 4, same thing.
--   ← →  workspace, follows the fingers (Hyprland's own swipe)
--   ↑    overview, follows the fingers · ↓ closes it again
-- The overview is drawn by the menu's shell (arpeggio/shell/Overview.qml). Lua tells it over Hyprland's event
-- socket ("custom>>ov …"): no process per frame. Messages: ov toggle · ov expose · ov begin · ov move <px up> · ov end <px/ms up>
local G = {}
local FINGERS = { 3, 4 }

local say = function(s) hl.dispatch(hl.dsp.event("ov " .. s)) end
G.say = say

-- one vertical swipe → begin, moves (distance since the start), end (speed at release)
G.vertical = function(emit)
  local up, speed, last = 0, 0, nil
  return {
    start = function(e)
      up, speed, last = 0, 0, e.time_ms
      emit("begin")
    end,
    update = function(e)
      local dy, dt = -e.delta.y, e.time_ms - (last or e.time_ms)
      up, last = up + dy, e.time_ms
      if dt > 0 then speed = 0.6 * speed + 0.4 * dy / dt end -- smoothed: one late event must not decide
      emit(("move %.1f"):format(up))
    end,
    finish = function(e)
      local idle = e.time_ms - (last or e.time_ms) > 80 -- fingers rested before lifting: no throw
      emit(("end %.2f"):format((e.cancelled or idle) and 0 or speed))
    end,
  }
end

G.apply = function()
  hl.config({ gestures = {
    workspace_swipe_distance = 400,
    workspace_swipe_cancel_ratio = 0.3, -- let go a third of the way = switch
    workspace_swipe_min_speed_to_force = 15, -- or a short flick
    workspace_swipe_create_new = false, -- every workspace always exists; past the last would open a stray one
  } })
  for _, n in ipairs(FINGERS) do
    hl.gesture({ fingers = n, direction = "horizontal", action = "workspace" })
    hl.gesture({ fingers = n, direction = "vertical", action = G.vertical(say) })
  end
end

return G
