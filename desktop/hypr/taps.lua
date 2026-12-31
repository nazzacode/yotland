-- Super tapped once = leader, at once. Tapped again while that menu still stands untouched = Exposé.
-- One XF86Tools arrives per lone Super tap (keyd, modules/leader.nix); Super in a combination sends none.
-- Any key between the taps leaves the menu's root, where `again` is bound, so the pair is broken without a list of keys.
local T = {}
T.WINDOW = 400 -- ms from tap to tap. Too long costs nothing: the first tap has already acted
T.HELD = 400 -- ms, overload_tap_timeout in modules/leader.nix

-- o = { timer = f(fn, ms) → handle, once = f(), twice = f() }
T.new = function(o)
  local armed, gen, keep = false, 0, nil -- keep: an unreferenced timer is collected and never fires
  local wheel, turn, hold = false, 0, nil
  local arm = function()
    armed, gen = true, gen + 1
    local mine = gen
    keep = o.timer(function() if mine == gen then armed = false end end, T.WINDOW)
  end
  return {
    first = function() -- no menu open
      if wheel then return end
      arm()
      return o.once()
    end,
    used = function() -- Super + wheel: keyd does not see the mouse and would call a quick one a tap
      wheel, turn = true, turn + 1
      local mine = turn
      hold = o.timer(function() if mine == turn then wheel = false end end, T.HELD)
    end,
    again = function() -- at the menu's root
      if not armed then return arm() end -- a late one starts a new pair
      armed = false
      return o.twice()
    end,
  }
end

return T
