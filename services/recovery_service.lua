local rules=require("data.recovery_rules")
local save=require("services.save_service")
local stats=require("systems.stat_calculator")
local injuries=require("data.injuries").definitions
local M={}
local function copy(v)
    if type(v)~="table" then return v end
    local t={}
    for k,x in pairs(v) do t[k]=copy(x) end
    return t
end
local function commit(p,d)
    local ok,err=save.save(d)
    if not ok then return false,err end
    for k in pairs(p) do p[k]=nil end
    for k,v in pairs(d) do p[k]=v end
    return true
end
function M.needs(c,building)
    if building=="Sanitarium" then
        for _,id in ipairs(c.injuries or {}) do
            if injuries[id] and injuries[id].treatable then return true end
        end
    elseif building=="Inn" then
        return c.experience>=rules.Inn.experience_per_level
    elseif building=="Tavern" or building=="Chapel" then
        return c.survival.stress>0 or #(c[rules[building].condition_category] or {})>0
    end
    return false
end
function M.start(p,id,building,now)
    local rule=rules[building]
    if not rule then return false,"error.unknown_service" end
    local d=copy(p)
    for _,c in ipairs(d.company.roster) do
        if c.id==id then
            if not c.alive or c.busy or c.recovery then return false,"error.adventurer_unavailable" end
            if d.company.gold<rule.price then return false,"error.not_enough_gold" end
            if building=="Sanitarium" then
                local found=false
                for _,i in ipairs(c.injuries or {}) do if injuries[i] and injuries[i].treatable then found=true end end
                if not found then return false,"error.no_treatable_injuries" end
            elseif building=="Inn" then
                if c.experience<rule.experience_per_level then return false,"error.not_enough_unrealized_experience" end
            elseif building=="Tavern" or building=="Chapel" then
                if not M.needs(c,building) then return false,"error.no_stress_to_relieve" end
            end
            d.company.gold=d.company.gold-rule.price
            c.busy=true
            c.recovery={building=building,ends_at=now+rule.duration,stress=rule.stress,condition_category=rule.condition_category}
            return commit(p,d)
        end
    end
    return false,"error.adventurer_not_found"
end
function M.complete(p,now)
    local d=copy(p)
    local changed=false
    for _,c in ipairs(d.company.roster) do
        local job=c.recovery
        if job and now>=job.ends_at then
            local rule=rules[job.building]
            if rule and c.alive then
                if job.building=="Sanitarium" then
                    local remaining={}
                    for _,i in ipairs(c.injuries or {}) do
                        if not injuries[i] or not injuries[i].treatable then remaining[#remaining+1]=i end
                    end
                    c.injuries=remaining
                elseif job.building=="Inn" then
                    local levels=math.floor(c.experience/rule.experience_per_level)
                    c.level=c.level+levels
                    c.experience=c.experience-levels*rule.experience_per_level
                    local s=stats.calculate(c)
                    c.survival.health=s.max_health
                    c.survival.mind=s.max_mind
                else
                    c.survival.stress=math.max(0,c.survival.stress-(job.stress or rule.stress))
                    local category=job.condition_category or rule.condition_category
                    if category and #(c[category] or {})>0 then table.remove(c[category],1) end
                end
            end
            c.recovery=nil
            c.busy=nil
            changed=true
        end
    end
    if changed then return commit(p,d) end
    return true
end
return M
