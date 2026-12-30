local en=require("localization.en")
local M={}
local active=en
local function key(v)
    return (v:lower():gsub("[^a-z0-9]+","_"):gsub("^_",""):gsub("_$",""))
end
function M.t(id,vars)
    local value=active[id] or en[id] or id
    if vars then value=value:gsub("{([%w_]+)}",function(k) return tostring(vars[k] or "{"..k.."}") end) end
    return value
end
function M.building(v) return M.t("building."..key(v)) end
function M.content(v) return M.t("content."..key(v)) end
function M.set_catalog(catalog) active=catalog or en end
return M
