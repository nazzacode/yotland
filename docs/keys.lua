-- Bind table + leader tree → docs/generated/{keys,leader}.md. Runs the real config against a mock compositor.
-- lua docs/keys.lua <repo> <out dir> <colonnade>
local repo, out, colonnade = arg[1], arg[2], arg[3]
local nop; nop = setmetatable({}, { __index = function() return nop end, __call = function() return nop end })
local getenv = os.getenv
local env = { YOTLAND_DIR = repo, HOME = os.tmpname() .. ".d", YOTLAND_SETTINGS = "/nonexistent", YOTLAND_ARPEGGIO = "/nonexistent", YOTLAND_COLONNADE = colonnade }
os.getenv = function(k) if env[k] then return env[k] elseif k:match("^XDG_") then return nil end return getenv(k) end
os.execute = function() return true end
hl = setmetatable({
  get_workspaces = function() return {} end, get_monitors = function() return {} end, get_workspace_windows = function() return {} end,
  get_workspace = function() end, get_active_workspace = function() end, get_active_monitor = function() end, get_active_window = function() end,
  get_monitor = function() end, get_config = function() end,
}, { __index = function() return nop end })
YOT = { root = repo, broken = function(what, err) if not tostring(err):find("apgo", 1, true) then error(what .. ": " .. tostring(err)) end end } -- the leader engine is not needed here
package.path = repo .. "/hypr/?.lua;" .. package.path

local rows
local K = require("keys")
K.apply = function(r) rows = r end
K.write_sheet, K.write_overlay = function() end, function() end
dofile(repo .. "/hypr/hyprland.lua")
assert(rows and #rows > 40, "bind table not found")

local esc = function(s) return (s:gsub("|", "\\|")) end
local write = function(name, lines)
  local f = assert(io.open(out .. "/" .. name, "w")); f:write(table.concat(lines, "\n"), "\n"); f:close()
end
local code = function(s) return s:find("`", 1, true) and ("`` " .. s .. " ``") or ("`" .. s .. "`") end

local groups, order = {}, {}
for _, r in ipairs(rows) do
  if not r.hidden then
    if not groups[r.group] then groups[r.group] = {}; order[#order + 1] = r.group end
    table.insert(groups[r.group], "| " .. esc(code(r.keys)) .. " | " .. esc(r.desc) .. " |")
  end
end
local md = { "# All keys", "", "Generated from the bind table in `hypr/hyprland.lua`. Do not edit.", "",
  "`M` Super · `S` Shift · `C` Ctrl · `A` Alt · `RET` Enter · `SPC` Space · `ESC` Escape" }
for _, g in ipairs(order) do
  md[#md + 1] = "\n## " .. g .. "\n\n| Key | Does |\n|---|---|\n" .. table.concat(groups[g], "\n")
end
write("keys.md", md)

-- leader menu
local ctx = setmetatable({ base = repo, browser = "", terminal = "", files = "", webapps = {} }, { __index = function() return nop end })
local tree = dofile(repo .. "/leader/tree.lua")(ctx, nop)
local lm = { "# Leader menu", "", "Generated from `leader/tree.lua`. Do not edit.", "",
  "Tap `Super`, then type the keys. Web apps from your configuration are added under `o`.", "", "| Keys | Does | Direct key |", "|---|---|---|" }
local walk
walk = function(nodes, pre, name)
  for _, n in ipairs(nodes) do
    local keys, desc = pre .. (pre == "" and "" or " ") .. n[1], name .. (name == "" and "" or ": ") .. n[2]
    if type(n[3]) == "table" and n[3] ~= nop and type(n[3][1]) == "table" then walk(n[3], keys, desc)
    else lm[#lm + 1] = "| " .. esc(code(keys)) .. " | " .. esc(desc) .. " | " .. (n.chord and esc(code(n.chord)) or "") .. " |" end
  end
end
walk(tree, "", "")
write("leader.md", lm)
