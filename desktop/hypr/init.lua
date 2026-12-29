-- init.lua · Yotland config loader. ~/.config/hypr/hyprland.lua links HERE; the config proper is hyprland.lua.
-- Broken edit (syntax error, module saved out of step, bad keymap) → the session keeps the last config that
-- loaded clean (copy in $XDG_STATE_HOME/yotland/last-good) + one toast with the error. Fixed → loads by itself:
-- every module is polled, so a save of ANY of them reloads (Hyprland's own autoreload misses dofile'd ones).
-- Crashes: Hyprland died while loading this config (STATE/loading left behind) → treated as a broken edit.
-- Too slow: Hyprland stops a load after 1.5 s, which a slow disk alone can reach → nothing is wrong with the config, try again.
-- STATE/crash-note (hypr-shim, after a crash restart) → toast.
-- Keep this file small and dull: it is the one file with no net under it. Test: lua tests/init_test.lua <this dir>
local _ = function() require("dms.outputs") end -- never run (hyprland.lua loads it): DMS looks for these words here, else Settings › Displays says nothing is saved
local HOME = os.getenv("HOME") or ""
local REPO = os.getenv("YOTLAND_DIR") or "/etc/yotland/root"
local STATE = (function()
  local x = os.getenv("XDG_STATE_HOME")
  return ((x and x ~= "") and x or (HOME .. "/.local/state")) .. "/yotland"
end)()
local MINE = (function()
  local x = os.getenv("XDG_CONFIG_HOME")
  return ((x and x ~= "") and x or (HOME .. "/.config")) .. "/yotland/"
end)()
local GOOD, BAD = STATE .. "/last-good", STATE .. "/config-bad" -- BAD = signature of the repo state that failed
local SLOW, TRIES = STATE .. "/slow", 8 -- how often in a row a load ran out of time
local STARTED = STATE .. "/started" -- "<instance> <how many start hooks have run>", see run()
local LOADING, NOTE = STATE .. "/loading", STATE .. "/crash-note"
local MAIN = "hypr/hyprland.lua"
local path0, timer = package.path, hl.timer -- before the config wraps / prepends

local sh_q = function(x) return "'" .. (tostring(x):gsub("'", "'\\''")) .. "'" end
local slurp = function(p)
  local f = io.open(p, "rb")
  if not f then return nil end
  local s = f:read("a"); f:close()
  return s
end
local spit = function(p, s)
  local f = io.open(p, "wb")
  if not f then return end
  f:write(s); f:close()
end
-- login: DMS files what comes in its first seconds without showing it → wait for the bar, then a little more
local WHEN_UP = "for i in $(seq 60); do sleep 1; hyprctl layers | grep -qE \"dms:bar|bar-plain\" && break; done; sleep 8; "
local toast = function(title, body)
  local cmd = "notify-send -a Yotland -u critical " .. sh_q(title) .. " " .. sh_q(body or "")
  hl.exec_cmd(cmd)
  hl.on("hyprland.start", function() hl.exec_cmd(WHEN_UP .. cmd) end)
end

-- every top-level module the config may load (tests/ excluded: not recursive)
local list = function(root)
  local t = {}
  local ok, p = pcall(io.popen, "cd " .. sh_q(root) .. " 2>/dev/null && ls hypr/*.lua leader/*.lua 2>/dev/null")
  if ok and p then
    for l in p:lines() do if l ~= "hypr/init.lua" then t[#t + 1] = l end end
    p:close()
  end
  if #t == 0 then t = { MAIN } end
  return t
end
-- all module text in one string: equal = nothing changed
local sig = function(root, files)
  local parts = {}
  for i, rel in ipairs(files) do parts[i] = rel .. "\0" .. (slurp(root .. "/" .. rel) or "") end
  -- your own files count too: a save reloads, and a fix clears "bad"
  for _, name in ipairs({ "tree.lua", "keys.lua", "user.lua" }) do
    local s = slurp(MINE .. name)
    if s then parts[#parts + 1] = name .. "\0" .. s end
  end
  return table.concat(parts, "\0")
end
local syntax = function(root, files)
  for _, rel in ipairs(files) do
    local f, err = loadfile(root .. "/" .. rel)
    if not f then return err end
  end
end
-- run the config under `root`; → list of errors (empty = clean). Modules report soft failures via YOT.broken
local run = function(root)
  local errs = {}
  _G.YOT = { root = root, broken = function(what, err) errs[#errs + 1] = what .. ": " .. tostring(err) end }
  package.path = root .. "/hypr/?.lua;" .. path0
  -- a load that ran out of time knew only its first start hooks, and hyprland.start fires once → the next load runs the others
  local me, count, on = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "?", 0, hl.on
  local id, had = (slurp(STARTED) or ""):match("^(%S+) (%d+)$")
  had = id == me and slurp(SLOW) and tonumber(had) or math.huge
  on("hyprland.start", function() spit(STARTED, me .. " " .. count) end)
  hl.on = function(event, fn)
    if event == "hyprland.start" then
      count = count + 1
      if count > had then spit(STARTED, me .. " " .. count); return fn() end
    end
    return on(event, fn)
  end
  local ok, err = pcall(dofile, root .. "/" .. MAIN)
  hl.on = on
  if not ok then errs[#errs + 1] = tostring(err) end
  return errs
end
local snapshot = function(files, now)
  if slurp(GOOD .. "/.sig") == now then return end
  os.execute("mkdir -p " .. sh_q(GOOD .. "/hypr") .. " " .. sh_q(GOOD .. "/leader"))
  for _, rel in ipairs(files) do spit(GOOD .. "/" .. rel, slurp(REPO .. "/" .. rel) or "") end
  spit(GOOD .. "/.sig", now)
end
-- nothing usable at all → enough keys to open a terminal and fix it
local emergency = function()
  local b = function(key, dsp, desc)
    pcall(hl.unbind, key)
    hl.bind(key, dsp, { description = desc })
  end
  b("SUPER + Return", hl.dsp.exec_cmd("ghostty"), "terminal")
  b("SUPER + Q", hl.dsp.window.close(), "close")
  b("SUPER + D", hl.dsp.exec_cmd("dms ipc call spotlight toggle"), "launcher")
  b("SUPER + SHIFT + R", hl.dsp.exec_cmd("hyprctl reload"), "reload config")
  for i = 0, 9 do b("SUPER + " .. i, hl.dsp.focus({ workspace = i + 1 }), "workspace " .. i) end
end

local files = list(REPO)
local now = sig(REPO, files)

-- crash evidence
if slurp(LOADING) == now then
  spit(BAD, now); spit(BAD .. ".err", "Hyprland died while loading this config (yot-config retry = try again)")
end
os.remove(LOADING)
-- Hyprland loads the config more than once at start, and a reload drops the first load's hooks → the note stays
-- until it is shown; mv = only one of the waiting commands gets it
if slurp(NOTE) then
  local mine = sh_q(NOTE .. ".shown")
  local cmd = WHEN_UP .. "mv " .. sh_q(NOTE) .. " " .. mine .. " 2>/dev/null && notify-send -a Yotland -u critical 'Hyprland crashed' \"$(cat " .. mine .. ")\""
  hl.exec_cmd(cmd)
  hl.on("hyprland.start", function() hl.exec_cmd(cmd) end)
end

local have_good = slurp(GOOD .. "/" .. MAIN) ~= nil
local why -- set = repo config unusable, this is the error

if slurp(BAD) == now then
  why = slurp(BAD .. ".err") or "?"
else
  why = syntax(REPO, files) -- nothing has run yet → last-good can load in this same pass
  if not why then
    spit(LOADING, now)
    local errs = run(REPO)
    os.remove(LOADING)
    local tries = tonumber(slurp(SLOW) or "") or 0
    if #errs == 0 then
      os.remove(BAD); os.remove(BAD .. ".err"); os.remove(SLOW)
      snapshot(files, now)
    elseif table.concat(errs):find("execution timed out", 1, true) and tries < TRIES then
      spit(SLOW, tostring(tries + 1))
      emergency()
      hl.exec_cmd("sleep 2; hyprctl reload")
    else
      os.remove(SLOW)
      -- half-applied: last-good can't go on top (double binds). Mark this state bad, reload = clean slate → branch above
      why = table.concat(errs, "\n")
      spit(BAD, now); spit(BAD .. ".err", why)
      if have_good then hl.exec_cmd("hyprctl reload"); why = nil else emergency(); toast("config broken, minimal keys", why); why = nil end
    end
  else
    spit(BAD, now); spit(BAD .. ".err", why)
  end
end

if why then
  local errs = have_good and run(GOOD) or { "no last-good copy yet" }
  if #errs == 0 then
    toast("config broken → running last good", why)
  else
    emergency()
    toast("config broken, minimal keys", why .. "\nlast good: " .. table.concat(errs, "\n"))
  end
end

-- any module changed and settled for one tick → reload (also how a fix gets picked up while on last-good)
local pending
timer(function()
  local cur = sig(REPO, files)
  if cur == now then pending = nil
  elseif cur == pending then now = cur; hl.exec_cmd("hyprctl reload")
  else pending = cur end
end, { timeout = 1000, type = "repeat" })
