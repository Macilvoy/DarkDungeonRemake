-- Art IDs are independent of character generation, stats and saves.
local M={}
local valid={knight=true,rogue=true,mage=true}
function M.hero(c)
    if c and valid[c.class] then return "hero_"..c.class end
end
function M.refuge(c)
    return c and valid[c.class] and ("refuge_"..c.class) or "refuge_empty"
end
M.hero_width=560
M.hero_height=900
return M
