-- Yotland design tokens (logical px): design/tokens.json × this machine's size (~/.local/state/yotland/size.json, bin/design).
-- Same rule as design/tokens.py; spec in design/SPEC.md. Fallbacks = current values if the file is missing.
local home = os.getenv("HOME") or ""
local x = os.getenv("XDG_STATE_HOME")
local state = ((x and x ~= "") and x or home .. "/.local/state") .. "/yotland/size.json"
local read = function(path, t) -- flat {"name": number | string}
  local f = io.open(path, "r")
  local s = f and f:read("a") or ""
  if f then f:close() end
  for k, v in s:gmatch([["(%w+)"%s*:%s*(%d+%.?%d*)]]) do t[k] = tonumber(v) end
  for k, v in s:gmatch([["(%w+)"%s*:%s*"([^"]+)"]]) do t[k] = v end
  return t
end
local t = read((os.getenv("YOTLAND_DIR") or "/etc/yotland/root") .. "/design/tokens.json",
  { text = 15, tab = 28, bar = 28, icon = 18, pad = 8, gap = 4, edge = 4, label = 16.5, dock = 37, lift = 12, radius = 8, font = "Radio Canada" })
local mine = read(state, {})
local even = function(v) return 2 * math.floor(v / 2 + 0.5) end
local clamp = function(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local k = clamp(mine.size or 1, 0.7, 1.6)
local text = math.floor(t.text * k + 0.5)
for _, n in ipairs({ "tab", "bar" }) do t[n] = clamp(even(mine[n] or t[n] * k), even(text + 6), 60) end
t.label, t.dock, t.lift = math.floor(t.label * k + 0.5), even(t.dock * k), math.floor(t.lift * k + 0.5)
t.radius = clamp(mine.corner or t.radius, 0, 20)
t.size, t.text, t.icon, t.font = k, text, even(t.icon * k), mine.font or t.font
return t
