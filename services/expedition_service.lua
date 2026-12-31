local save=require("services.save_service")
local stats=require("systems.stat_calculator")
local random=require("systems.random")
local M={}
local function copy(v)
 if type(v)~="table" then return v end
 local t={} for k,x in pairs(v) do t[k]=copy(x) end return t
end
local function change(p,fn)
 local d=copy(p)
 local ok,err=fn(d)
 if not ok then return false,err end
 if not save.save(d) then return false,"error.save_failed" end
 for k in pairs(p) do p[k]=nil end
 for k,v in pairs(d) do p[k]=v end
 return true
end
function M.character(p)
 for _,c in ipairs(p.company.roster) do
  if p.expedition and c.id==p.expedition.character_id then return c end
 end
end
function M.start(p,id)
 return change(p,function(d)
  if d.expedition then return false,"error.expedition_active" end
  for _,c in ipairs(d.company.roster) do
   if c.id==id and c.alive and not c.busy and not c.recovery then
    c.busy=true
    d.expedition={character_id=id,room=0,state="explore",gold=0,loot=0,xp=0}
    d.statistics.expeditions_started=(d.statistics.expeditions_started or 0)+1
    return true
   end
  end
  return false,"error.adventurer_unavailable"
 end)
end
local function finish(d,c,won)
 local e=d.expedition
 c.busy=nil
 if won then
  d.company.gold=d.company.gold+e.gold+20
  d.company.inventory=d.company.inventory or {}
  d.company.inventory.ancient_coin=(d.company.inventory.ancient_coin or 0)+e.loot
  c.experience=c.experience+e.xp+40
  d.statistics.expeditions_completed=(d.statistics.expeditions_completed or 0)+1
 else
  c.alive=false
  d.statistics.characters_lost=(d.statistics.characters_lost or 0)+1
  d.company.memorial=d.company.memorial or {}
  d.company.memorial[#d.company.memorial+1]={id=c.id,name=c.name,class=c.class,level=c.level,cause="crypt_guardian",dungeon="forgotten_crypt"}
  if d.company.selected_character_id==c.id then d.company.selected_character_id=nil end
 end
 e.state=won and "victory" or "death"
end
function M.advance(p)
 return change(p,function(d)
  local e=d.expedition
  local c=M.character(d)
  if not e or not c or e.state~="explore" then return false,"error.action_unavailable" end
  local rng=random.new(d.rng_state)
  e.room=e.room+1
  c.survival.hunger=math.min(100,c.survival.hunger+3)
  c.survival.stress=math.min(100,c.survival.stress+2)
  if e.room>=8 then finish(d,c,true)
  elseif rng.chance(0.45) then
   e.state="combat";e.enemy={health=12+e.room*2,attack=5+e.room}
  elseif rng.chance(0.5) then e.gold=e.gold+8;e.loot=e.loot+1 end
  d.rng_state=rng.get_state()
  return true
 end)
end
function M.attack(p,part)
 return change(p,function(d)
  local e=d.expedition
  local c=M.character(d)
  if not e or not c or e.state~="combat" then return false,"error.action_unavailable" end
  local rng=random.new(d.rng_state)
  local s=stats.calculate(c)
  local chance=part=="head" and 0.55 or 0.9
  if rng.chance(chance*s.accuracy/100) then
   local power=c.class=="mage" and s.magic_attack or s.attack
   e.enemy.health=e.enemy.health-math.max(1,math.floor(power*(part=="head" and 1.6 or 1)*0.55))
  end
  if e.enemy.health<=0 then
   e.state="explore";e.enemy=nil;e.gold=e.gold+12;e.xp=e.xp+25
   d.statistics.enemies_killed=(d.statistics.enemies_killed or 0)+1
  else
   c.survival.health=math.max(0,c.survival.health-math.max(1,e.enemy.attack-math.floor(s.defense/2)))
   if c.survival.health==0 then finish(d,c,false) end
  end
  d.rng_state=rng.get_state()
  return true
 end)
end
function M.close(p)
 return change(p,function(d)
  if not d.expedition or (d.expedition.state~="victory" and d.expedition.state~="death") then return false,"error.action_unavailable" end
  for i=#d.company.roster,1,-1 do
   if not d.company.roster[i].alive then table.remove(d.company.roster,i) end
  end
  if not d.company.selected_character_id then
   for _,c in ipairs(d.company.roster) do
    if c.alive and not c.busy and not c.recovery then d.company.selected_character_id=c.id;break end
   end
  end
  d.expedition=nil
  return true
 end)
end
return M
