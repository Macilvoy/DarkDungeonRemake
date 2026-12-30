local en=require("localization.en")
local M={}
local active=en
local catalogs=require("localization.catalogs")
local locale="en"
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
function M.set_language(id)
    if not catalogs[id] then id="en" end
    locale=id
    active=catalogs[id]
end
function M.language() return locale end
function M.languages()
    local result={}
    for id,catalog in pairs(catalogs) do
        result[#result+1]={id=id,name=catalog["language."..id] or id}
    end
    table.sort(result,function(a,b) return a.id<b.id end)
    return result
end
return M
