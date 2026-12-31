local rules=require("data.recovery_rules")
local save=require("services.save_service")
local stats=require("systems.stat_calculator")
local injuries=require("data.injuries").definitions
local progression=require("systems.progression")
local M={}
local skills=require("data.skills")
local categories={injuries=injuries,negative_quirks=require("data.quirks").definitions,afflictions=require("data.afflictions").definitions}
local severity={bleeding=1,poisoned=2,infection=3,damaged_knee=2,fractured_arm=3,damaged_ribs=3,claustrophobic=2,cowardly=2,clumsy=1,frail=3,nervous=1,paranoia=3,hopelessness=3,irrationality=2,masochism=3}
function M.options(c,building)
    local rule=rules[building]
    local result={}
    if not rule then return result end
    local category=building=="Sanitarium" and "injuries" or rule.condition_category
    if category then
        for _,id in ipairs(c[category] or {}) do
            local def=categories[category][id]
            if def and (category~="injuries" or def.treatable) then
                local level=(c.condition_severity or {})[id] or severity[id] or 1
                result[#result+1]={id=id,category=category,name=def.name,severity=level,price=math.ceil(rule.price*level/2),duration=math.ceil(rule.duration*level/2)}
            end
        end
    end
    if rule.stress and c.survival.stress>0 then
        local level=math.max(1,math.ceil(math.min(c.survival.stress,rule.stress)/20))
        result[#result+1]={id="stress",category="stress",severity=level,price=math.ceil(rule.price*level/2),duration=math.ceil(rule.duration*level/2),stress=rule.stress}
    end
    if building=="Guild" then
        local known={}
        for _,id in ipairs(c.skills or {}) do known[id]=true end
        for i,id in ipairs(skills[c.class] or {}) do
            local level=known[id] and ((c.skill_levels or {})[id] or 1) or 0
            if level<3 and c.level>=progression.skill_requirement(i,level) then
                result[#result+1]={id=id,category="skill",price=rule.price*(level+1),duration=rule.duration*(level+1),target_level=level+1}
            end
        end
    end
    if building=="Inn" then
        local target=progression.preview(c)
        if target>c.level then result[#result+1]={id="experience",category="experience",price=rule.price,duration=rule.duration,target_level=target} end
        local s=stats.calculate(c)
        if c.survival.health<s.max_health or c.survival.mind<s.max_mind or c.survival.hunger>0 then
            result[#result+1]={id="rest",category="rest",price=rule.price,duration=rule.duration}
        end
    end
    return result
end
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
    return #M.options(c,building)>0
end
function M.occupied(p,building)
    for _,c in ipairs(p.company.roster) do
        if c.recovery and c.recovery.building==building then return true end
    end
    return false
end
function M.start(p,id,building,now,treatment_id)
    local rule=rules[building]
    if not rule then return false,"error.unknown_service" end
    if M.occupied(p,building) then return false,"error.building_occupied" end
    local d=copy(p)
    for _,c in ipairs(d.company.roster) do
        if c.id==id then
            if not c.alive or c.busy or c.recovery then return false,"error.adventurer_unavailable" end
            local treatment
            for _,option in ipairs(M.options(c,building)) do
                if option.id==treatment_id then treatment=option;break end
            end
            if not treatment then return false,"error.treatment_unavailable" end
            if d.company.gold<treatment.price then return false,"error.not_enough_gold" end
            d.company.gold=d.company.gold-treatment.price
            c.busy=true
            c.recovery={building=building,ends_at=now+treatment.duration,treatment_id=treatment.id,condition_category=treatment.category,stress=treatment.stress,price=treatment.price,target_level=treatment.target_level}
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
                if job.condition_category=="skill" then
                    c.skills=c.skills or {}
                    c.skill_levels=c.skill_levels or {}
                    local known=false
                    for _,id in ipairs(c.skills) do if id==job.treatment_id then known=true end end
                    if not known then c.skills[#c.skills+1]=job.treatment_id end
                    c.skill_levels[job.treatment_id]=job.target_level
                elseif job.treatment_id and categories[job.condition_category] then
                    local list=c[job.condition_category] or {}
                    for i,id in ipairs(list) do
                        if id==job.treatment_id then table.remove(list,i);break end
                    end
                elseif job.treatment_id=="stress" then
                    c.survival.stress=math.max(0,c.survival.stress-(job.stress or rule.stress))
                elseif job.building=="Sanitarium" then
                    local remaining={}
                    for _,i in ipairs(c.injuries or {}) do
                        if not injuries[i] or not injuries[i].treatable then remaining[#remaining+1]=i end
                    end
                    c.injuries=remaining
                elseif job.building=="Inn" then
                    if job.treatment_id~="rest" then progression.realize(c) end
                    local s=stats.calculate(c)
                    c.survival.health=s.max_health
                    c.survival.mind=s.max_mind
                    c.survival.hunger=0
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
