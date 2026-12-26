-- Yotland design tokens (logical px): design/tokens.json, spec in SPEC.md there.
-- Flat {"name": number | string}; fallbacks = current values if the file is missing.
local t = { pill = 35, text = 18, pad = 6, gap = 4, radius = 8, font = "Radio Canada" }
local f = io.open((os.getenv("YOTLAND_DIR") or "/etc/yotland/root") .. "/design/tokens.json", "r")
local s = f and f:read("a") or ""
for k, v in s:gmatch([["(%w+)"%s*:%s*(%d+)]]) do t[k] = tonumber(v) end
for k, v in s:gmatch([["(%w+)"%s*:%s*"([^"]+)"]]) do t[k] = v end
if f then f:close() end
return t