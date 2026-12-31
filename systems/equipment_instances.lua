local items=require("data.items")
local random=require("systems.random")
local M={}
function M.create(p,id,level,legacy)
 local rng=random.new(p.rng_state)
 local roll=legacy and 1 or rng.integer(1,100)
 local tier=roll<=50 and 1 or roll<=78 and 2 or roll<=92 and 3 or roll<=99 and 4 or 5
 local ranges={{85,100},{100,115},{115,135},{135,160},{160,200}}
 local scale=legacy and 1 or rng.integer(ranges[tier][1],ranges[tier][2])/100
 p.next_equipment_id=(p.next_equipment_id or 0)+1
 local v={uid="equipment_"..p.next_equipment_id,template=id,rarity=tier,upgrade=level or 0,modifiers={}}
 for k,n in pairs(items[id].modifiers or {}) do v.modifiers[k]=n>0 and math.max(1,math.floor(n*scale+.5)) or n end
 p.rng_state=rng.get_state()
 return v
end
function M.ensure(p)
 local c=p.company
 c.equipment_instances=c.equipment_instances or {}
 for id,count in pairs(c.inventory or {}) do
  if items[id] and items[id].slot then
   local list=c.equipment_instances[id] or {};c.equipment_instances[id]=list
   while #list<count do list[#list+1]=M.create(p,id,0,true) end
  end
 end
 for _,v in ipairs(c.roster or {}) do
  v.equipment_instances=v.equipment_instances or {}
  for slot,id in pairs(v.equipment or {}) do
   if items[id] and not v.equipment_instances[slot] then v.equipment_instances[slot]=M.create(p,id,(v.equipment_upgrades or {})[slot],true) end
  end
 end
end
function M.add(p,id)
 local c=p.company
 c.equipment_instances=c.equipment_instances or {}
 local list=c.equipment_instances[id] or {};c.equipment_instances[id]=list
 list[#list+1]=M.create(p,id)
end
return M
