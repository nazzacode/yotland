-- Yotland design tokens (logical px): design/tokens.json, spec in SPEC.md there.
-- Flat {"name": number}; fallbacks = current values if the file is missing.
local t = { pill = 35, text = 18, pad = 6, gap = 4, radius = 12 }
local f = io.open((os.getenv("YOTLAND_DIR") or "/etc/yotland/root") .. "/design/tokens.json", "r")
for k, v in (f and f:read("a") or ""):gmatch([["(%w+)"%s*:%s*(%d+)]]) do t[k] = tonumber(v) end
if f then f:close() end
return t