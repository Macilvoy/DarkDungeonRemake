local rules = require("data.company_rules")
local random = require("systems.random")
local generator = require("systems.character_generator")
local save = require("services.save_service")
local M = {}
local function copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k,x in pairs(v) do t[k]=copy(x) end
    return t
end
local function transaction(p, fn)
    local draft=copy(p)
    local ok,err=fn(draft)
    if not ok then return false,err end
    local saved,why=save.save(draft)
    if not saved then return false,"error.save_failed" end
    for k in pairs(p) do p[k]=nil end
    for k,v in pairs(draft) do p[k]=v end
    return true
end
local function fill(p)
    local rng=random.new(p.rng_state)
    local list=p.company.recruit_candidates
    while #list<rules.candidate_count do
        local id="character_"..p.next_character_id
        p.next_character_id=p.next_character_id+1
        list[#list+1]=generator.generate(rng,id,nil,"initial")
    end
    p.rng_state=rng.get_state()
end
function M.initialize(p)
    if p.company.economy_initialized then return true end
    return transaction(p,function(d)
        local c=d.company
        c.economy_initialized=true
        c.gold=c.gold+rules.starting_gold
        c.rank_index=1
        c.recruit_candidates={}
        fill(d)
        return true
    end)
end
function M.living(p)
    local n=0
    for _,c in ipairs(p.company.roster) do if c.alive then n=n+1 end end
    return n
end
function M.rank(p)
    return rules.ranks[p.company.rank_index or 1]
end
function M.price(p)
    return M.living(p)==0 and 0 or rules.recruit_price
end
function M.recruit(p,id)
    return transaction(p,function(d)
        local c=d.company
        if not c.economy_initialized then return false,"error.company_not_initialized" end
        if M.living(d)>=M.rank(d).capacity then return false,"error.roster_is_full" end
        local price=M.price(d)
        if c.gold<price then return false,"error.not_enough_gold" end
        for i,v in ipairs(c.recruit_candidates) do
            if v.id==id then
                c.gold=c.gold-price
                table.remove(c.recruit_candidates,i)
                c.roster[#c.roster+1]=v
                if not c.selected_character_id or M.living(d)==1 then c.selected_character_id=v.id end
                fill(d)
                return true
            end
        end
        return false,"error.recruit_unavailable"
    end)
end
function M.promote(p)
    return transaction(p,function(d)
        local c=d.company
        local next_rank=rules.ranks[(c.rank_index or 1)+1]
        if not next_rank then return false,"error.highest_rank_reached" end
        if (d.statistics.expeditions_completed or 0)<next_rank.quota then return false,"error.expedition_quota_not_met" end
        c.rank_index=(c.rank_index or 1)+1
        return true
    end)
end
function M.dismiss(p,id)
    return transaction(p,function(d)
        local c=d.company
        for i,v in ipairs(c.roster) do
            if v.id==id then
                if not v.alive or v.busy or v.recovery then return false,"error.adventurer_unavailable" end
                table.remove(c.roster,i)
                if c.selected_character_id==id then
                    c.selected_character_id=nil
                    for _,other in ipairs(c.roster) do
                        if other.alive and not other.busy and not other.recovery then
                            c.selected_character_id=other.id
                            break
                        end
                    end
                end
                return true
            end
        end
        return false,"error.adventurer_not_found"
    end)
end
return M
