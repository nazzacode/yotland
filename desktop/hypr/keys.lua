-- keys.lua · one bindings table → Hyprland binds + the key sheet (Super+/). Rows live in hyprland.lua.
-- Notation (Emacs): M Super · S Shift · C Ctrl · A Alt. "M-S-l" = Super+Shift+L. Keys are xkb names (minus, comma, Return…).
-- row = { group, keys (shown), desc, binds = { { key, dispatcher, opts? }, … }, submap? }
local K = {}

local MOD = { M = "SUPER", S = "SHIFT", C = "CTRL", A = "ALT" }
local GLYPH = {
  Return = "RET", space = "SPC", Tab = "TAB", Escape = "ESC", minus = "-", equal = "=", comma = ",", period = ".",
  grave = "`", apostrophe = "'", slash = "/", backslash = "\\", bracketleft = "[", bracketright = "]", Prior = "PgUp", Next = "PgDn",
}

local split = function(key)
  local t = {}
  for p in key:gmatch("[^-]+") do t[#t + 1] = p end
  return t
end

-- "M-S-l" → "SUPER + SHIFT + l"
K.hypr = function(key)
  local t = split(key)
  for i = 1, #t - 1 do t[i] = MOD[t[i]] or error("keys: bad modifier " .. t[i] .. " in " .. key) end
  return table.concat(t, " + ")
end

-- "M-S-Return" → "M-S-RET"
K.show = function(key)
  local t = split(key)
  t[#t] = GLYPH[t[#t]] or t[#t]
  return table.concat(t, "-")
end

-- constructors ---------------------------------------------------------------
-- single bind, shown as its own key
K.one = function(group, key, desc, dsp, opts)
  return { group = group, keys = K.show(key), desc = desc, binds = { { key, dsp, opts } } }
end

-- pattern: one row, many binds. `each` = { {suffix, arg}, … }; f(arg) → dispatcher
K.many = function(group, keys, desc, prefix, each, f, opts)
  local binds = {}
  for _, e in ipairs(each) do binds[#binds + 1] = { prefix .. e[1], f(e[2]), opts } end
  return { group = group, keys = keys, desc = desc, binds = binds, each = each }
end

-- explicit binds list, custom label
K.row = function(group, keys, desc, binds) return { group = group, keys = keys, desc = desc, binds = binds } end

-- rows bound inside a submap
K.submap = function(name, rows)
  for _, r in ipairs(rows) do r.submap = name end
  return rows
end

K.hjkl = { { "h", "left" }, { "j", "down" }, { "k", "up" }, { "l", "right" } }
-- hex workspaces: key "0".."b" → Hyprland id 1..12 (label = key); how many is a setting (workspaces.lua)
K.hex = {}
for i = 0, dofile(((rawget(_G, "YOT") or {}).root or os.getenv("YOTLAND_DIR") or "/etc/yotland/root") .. "/hypr/workspaces.lua") - 1 do
  K.hex[#K.hex + 1] = { ("%x"):format(i), i + 1 }
end
-- the digits as one word: "0..b"; past b most letters mean something else (K.free), so it stops there
K.span = function(to) return #K.hex == 1 and "0" or "0" .. to .. K.hex[math.min(#K.hex, 12)][1] end
-- workspaces c to f get a key only where no other row has it (M-c centres, M-d is the launcher …).
-- Those without: next / previous, the overview
K.free = function(rows)
  local taken = {}
  for _, r in ipairs(rows) do if r.each ~= K.hex then for _, b in ipairs(r.binds) do taken[b[1]] = true end end end
  for _, r in ipairs(rows) do
    if r.each == K.hex then for i = #r.binds, 13, -1 do if taken[r.binds[i][1]] then table.remove(r.binds, i) end end end
  end
end

-- rows of your own (~/.config/yotland/keys.lua): a key you name is yours, ours goes; a row of ours left without keys goes too
K.mine = function(rows, own)
  local yours, out = {}, {}
  for _, r in ipairs(own) do for _, b in ipairs(r.binds) do yours[b[1]] = true end end
  for _, r in ipairs(rows) do
    local had = #r.binds
    if not r.submap then for i = had, 1, -1 do if yours[r.binds[i][1]] then table.remove(r.binds, i) end end end
    if had == 0 or #r.binds > 0 then out[#out + 1] = r end
  end
  for _, r in ipairs(own) do out[#out + 1] = r end
  return out
end

-- tag a row for the M-/ overlay: tier 1 (core), category, short label, optional per-bind labels
K.core = function(cat, label, r, perkey)
  r.tier, r.cat, r.label, r.perkey = 1, cat, label, perkey
  return r
end

-- flatten nested row lists
K.flat = function(xs)
  local out = {}
  local function go(x)
    if x.binds then out[#out + 1] = x else for _, y in ipairs(x) do go(y) end end
  end
  go(xs)
  return out
end

-- apply ------------------------------------------------------------------------
-- which direct keys get used, to know what can go: "<date> <key>" per press. Only if you ask for it, by making the file:
--   touch ~/.local/state/yotland/keys-used.log
-- Only our own Super binds, never typed text; held keys (repeating) and mouse binds aren't counted
local LOG = ((os.getenv("XDG_STATE_HOME") or "") ~= "" and os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") or "") .. "/.local/state") .. "/yotland/keys-used.log"
local count = function(key)
  local f = io.open(LOG, "r+")
  if f then f:seek("end"); f:write(os.date("%Y-%m-%d "), key, "\n"); f:close() end
end
-- for a film (bin/show-keys on): the binding says which key it was, the menu's shell draws it (Shown.qml). Off = one failed open
local SHOW = (os.getenv("XDG_RUNTIME_DIR") or "/nowhere") .. "/yotland-show-keys"
K.pressed = function(key)
  local f = io.open(SHOW, "r")
  if not f then return end
  local on = f:read(1) == "1"; f:close()
  if on then hl.dispatch(hl.dsp.event("ks " .. key)) end
end
K.counted = function(key, dsp, held)
  return function()
    if not held then pcall(count, key) end
    pcall(K.pressed, key)
    if type(dsp) == "function" then return dsp() end
    return hl.dispatch(dsp)
  end
end

local bind = function(r, b)
  local opts = { description = r.desc }
  for k, v in pairs(b[3] or {}) do opts[k] = v end
  local ours = not r.submap and b[1]:match("^M%-") and not b[1]:match("mouse")
  hl.bind(K.hypr(b[1]), ours and K.counted(b[1], b[2], b[3] ~= nil) or b[2], opts)
end

K.apply = function(rows)
  local subs, order = {}, {}
  for _, r in ipairs(rows) do
    if r.submap then
      if not subs[r.submap] then subs[r.submap] = {}; order[#order + 1] = r.submap end
      table.insert(subs[r.submap], r)
    else
      for _, b in ipairs(r.binds) do bind(r, b) end
    end
  end
  for _, name in ipairs(order) do
    hl.define_submap(name, function()
      for _, r in ipairs(subs[name]) do for _, b in ipairs(r.binds) do bind(r, b) end end
    end)
  end
end

local str = function(s) return '"' .. s:gsub('[%c"\\]', function(ch) return string.format("\\u%04x", ch:byte()) end) .. '"' end

-- overlay data: $XDG_STATE_HOME/yotland/keys.json, read by the key sheet
-- { kb, workspaces, rows: [{ tier, cat, label, desc, keys, group, submap?, binds: [{ mods, key, label }] }] }
-- mods = "M", "M-S", "C-A", "" …; key = xkb name (h, bracketleft, Return, 0…b)
local enc
enc = function(v)
  local t = type(v)
  if t == "string" then return str(v)
  elseif t == "number" then return tostring(v)
  elseif t == "boolean" then return v and "true" or "false"
  elseif t == "table" then
    if #v > 0 or next(v) == nil then
      local o = {}
      for _, x in ipairs(v) do o[#o + 1] = enc(x) end
      return "[" .. table.concat(o, ",") .. "]"
    end
    local ks = {}
    for k in pairs(v) do ks[#ks + 1] = k end
    table.sort(ks)
    local o = {}
    for _, k in ipairs(ks) do o[#o + 1] = str(k) .. ":" .. enc(v[k]) end
    return "{" .. table.concat(o, ",") .. "}"
  end
  return "null"
end

local splitmods = function(key)
  local t = split(key)
  local base = table.remove(t)
  return table.concat(t, "-"), base
end

K.overlay = function(rows, meta)
  local out = {}
  for _, r in ipairs(rows) do
    local bs = {}
    for i, b in ipairs(r.binds) do
      local mods, base = splitmods(b[1])
      bs[#bs + 1] = { mods = mods, key = base, label = (r.perkey and r.perkey[i]) or r.label or r.desc }
    end
    out[#out + 1] = {
      tier = r.tier or 2, cat = r.cat or "", label = r.label or r.desc, desc = r.desc,
      keys = r.keys, group = r.group, submap = r.submap or "", binds = bs,
    }
  end
  return enc({ kb = meta.kb or "us", workspaces = meta.workspaces or 12, rows = out }) .. "\n"
end

K.write_overlay = function(rows, meta)
  local x = os.getenv("XDG_STATE_HOME")
  local dir = ((x and x ~= "") and x or (os.getenv("HOME") .. "/.local/state")) .. "/yotland"
  local path, body = dir .. "/keys.json", K.overlay(rows, meta or {})
  local f = io.open(path, "r")
  if f then
    local old = f:read("*a"); f:close()
    if old == body then return end
  else
    os.execute("mkdir -p '" .. dir .. "'")
  end
  f = io.open(path .. ".tmp", "w")
  if f then f:write(body); f:close(); os.rename(path .. ".tmp", path) end
end

return K
