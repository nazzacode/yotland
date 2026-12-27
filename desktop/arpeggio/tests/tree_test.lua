-- the menu: lua tree_test.lua <desktop dir>. No letter twice, what is hidden can still be found
local DIR = arg[1] or "."
local any; any = setmetatable({}, { __index = function() return any end, __call = function() return any end, __concat = function() return "" end })
_G.hl = { dsp = any, config = function() end }
local tree = dofile(DIR .. "/leader/tree.lua")(setmetatable({ base = "", browser = "", terminal = "", files = "", webapps = {} }, getmetatable(any)), { again = function() end })
local n = 0
local ok = function(x, msg) n = n + 1; assert(x, msg) end
local at, groups = {}, {}
local isgroup = function(e) return type(e[3]) == "table" and type(rawget(e[3], 1)) == "table" end
local function walk(es, p, hidden)
  local seen = {}
  for _, e in ipairs(es) do
    local q = p .. e[1]
    ok(not seen[e[1]], "letter twice: " .. q); seen[e[1]] = true
    at[q] = { d = e[2], hidden = hidden or e.hide or false }
    if isgroup(e) then groups[q] = true; walk(e[3], q .. "/", at[q].hidden) end
  end
end
walk(tree, "", false)
for p, d in pairs({ ["o/b"] = "browser", ["o//"] = "search all apps", ["c/r"] = "region", ["q/l"] = "lock", ["t/t"] = "dark / light", ["w/f"] = "fullscreen", [",/s"] = "all settings" }) do
  ok(at[p] and at[p].d == d, p .. " is not " .. d); ok(not at[p].hidden, p .. " shows")
end
for p, e in pairs(at) do if p:match("^w/") then ok(not e.hidden, p .. ": the window page is shown whole") end end
print(n .. " checks ok")
