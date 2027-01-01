local save=require("services.save_service")
local stats=require("systems.stat_calculator")
local random=require("systems.random")
local dungeon=require("systems.dungeon_generator")
local biomes=require("data.dungeons")
local enemies=require("data.enemies")
local loot_tables=require("data.loot")
local instances=require("systems.equipment_instances")
local item_defs=require("data.items")
local effects=require("systems.combat_effects")
local M={}
M.capacity=16
function M.load(e)
 local n=e.loot or 0
 for _,count in pairs(e.supplies or {}) do n=n+count end
 for _,count in pairs(e.cargo or {}) do n=n+count end
 return n
end
local function drop(e,rng,boss)
 local t=loot_tables[e.biome or "crypt"]
 local roll=math.max(1,rng.integer(1,100)-({0,5,15,25,40})[(e.torch or 100)==0 and 5 or 4-math.floor(((e.torch or 100)-1)/25)])
 local id=(boss or roll<=5+((e.layout or {}).rank or 1)) and t.rare or roll<=35 and t.valuable or t.common
 if M.load(e)>=M.capacity then e.loot_notice="full";e.pending_loot=id;return end
 e.cargo=e.cargo or {};e.cargo[id]=(e.cargo[id] or 0)+1;e.loot_notice=id
end
local function enemy_cost(intent)
 if intent=="catch_breath" then return 0 end
 if intent=="brace" then return 6 end
 return (intent=="crush" or intent=="frenzy") and 24 or 12
end
local function can_crush(enemy)
 local arms,usable=0,0
 for id,hp in pairs(enemy.parts or {}) do
  if id:find("arm") or id:find("branch") then arms=arms+1;if hp>0 then usable=usable+1 end end
 end
 return arms==0 or usable>0
end
-- The telegraph predicts passive recovery before the intended response.
-- Opening ambushes use actual current stamina.
function M.intent(enemy,opening,recovery)
 local intent=enemies.intent(enemy)
 local stamina=math.min(enemy.max_stamina or 50,(enemy.stamina or 50)+(opening and 0 or (recovery or 2)))
 if enemy.boss and enemy.max_health and enemy.health<=enemy.max_health/2 and (enemy.turn or 0)%3==2 then
  intent=({boss_crypt="hex",boss_caverns="frenzy",boss_sewers="spores",boss_woods="regrow"})[enemy.id] or intent
 elseif not enemy.boss and enemy.max_health and enemy.health<=enemy.max_health*.3 and (enemy.turn or 0)%3==2 and #M.wounds(enemy)>0 and stamina>=6 then
  intent="brace"
 end
 if (intent=="crush" or intent=="frenzy") and stamina<24 then intent="strike" end
 -- Crippled arm/branch attackers cannot use their heavy crush.
 if intent=="crush" and not can_crush(enemy) then intent="strike" end
 if stamina<enemy_cost(intent) then return "catch_breath" end
 return intent
end
function M.combat_effects(actor) return effects.list(actor) end
-- The primary enemy remains in the legacy location. Reinforcements are
-- independent tables, never aliases, so transactional copying and saves stay safe.
function M.enemies(e)
 local out={}
 if e.enemy then out[1]=e.enemy end
 for _,foe in ipairs(e.reinforcements or {}) do out[#out+1]=foe end
 return out
end
function M.enemy_intent(e,index)
 local group=M.enemies(e)
 local foe=group[index or 1]
 if not foe then return "catch_breath" end
 -- Later actors also recover after earlier enemy responses.
 return M.intent(foe,false,4*(index or 1)/(#group+1))
end
local function remove_enemy(e,index)
 if index==1 then e.enemy=table.remove(e.reinforcements or {},1)
 else table.remove(e.reinforcements,index-1) end
end

local function copy(v)
 if type(v)~="table" then return v end
 local t={} for k,x in pairs(v) do t[k]=copy(x) end return t
end
-- Record conditions acquired during an expedition as presentation history.
-- Context is the encounter/action type, not a speculative exact cause.
local function condition_snapshot(hero)
 local result={}
 if not hero then return result end
 for _,category in ipairs({"injuries","negative_quirks","positive_quirks","afflictions"}) do
  for _,id in ipairs(hero[category] or {}) do result[category..":"..id]=true end
 end
 for id,part in pairs(hero.body_parts or {}) do if part.missing then result["missing:"..id]=true end end
 return result
end
local function record_conditions(previous,draft)
 local before,after=previous.expedition,draft.expedition
 if not before or not after or before.character_id~=after.character_id then return end
 local known=condition_snapshot(M.character(previous))
 local gained={}
 for key in pairs(condition_snapshot(M.character(draft))) do
  if not known[key] then gained[#gained+1]=key end
 end
 if #gained==0 then return end
 table.sort(gained)
 local source=before.state=="combat" and "combat" or before.state=="event" and "event" or "exploration"
 local detail=source=="combat" and #M.enemies(before)==1 and before.enemy and before.enemy.id or source=="event" and before.event or nil
 if source=="exploration" and after.state=="combat" and after.surprise=="hero_surprised" then
  source="combat";detail=#M.enemies(after)==1 and after.enemy and after.enemy.id or nil
 end
 after.condition_history=after.condition_history or {}
 for _,key in ipairs(gained) do
  local category,id=key:match("^([^:]+):(.+)$")
  after.condition_history[#after.condition_history+1]={category=category,id=id,room=after.room,source=source,detail=detail}
 end
end
local function change(p,fn)
 local d=copy(p)
 local ok,err=fn(d)
 if not ok then return false,err end
 record_conditions(p,d)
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
function M.offers(p)
 if p.company.dungeon_offers and #p.company.dungeon_offers>0 then return true end
 return change(p,function(d)
  local rng=random.new(d.rng_state)
  local pool={} for i,id in ipairs(biomes.order) do pool[i]=id end
  local offers={}
  local unlocked=math.min(7,d.company.rank_index or 1)
  for i=1,rng.integer(2,3) do
   local biome=table.remove(pool,rng.integer(1,#pool))
   offers[i]={id=i,biome=biome,rank=rng.integer(math.max(1,unlocked-2),unlocked),objective=({"find_exit","recover_relics","defeat_boss"})[rng.integer(1,3)]}
  end
  d.company.dungeon_offers=offers;d.rng_state=rng.get_state()
  return true
 end)
end
function M.start(p,id,offer_id,provisions)
 return change(p,function(d)
  if d.expedition then return false,"error.expedition_active" end
  local offer=(d.company.dungeon_offers or {})[offer_id]
  if not offer then return false,"error.action_unavailable" end
  local rank=offer.rank
  for _,c in ipairs(d.company.roster) do
   if c.id==id and c.alive and not c.busy and not c.recovery then
    c.busy=true
    d.expedition={character_id=id,room=0,state="explore",gold=0,loot=0,xp=0,torch=100}
    d.expedition.supplies={}
    for _,item in ipairs({"ration","bandage","antidote","healing_salve","torch"}) do
     local count=math.max(0,math.floor(tonumber((provisions or {})[item]) or 0))
     if count>((d.company.inventory or {})[item] or 0) then return false,"error.not_enough_supplies" end
     if count>0 then d.company.inventory[item]=d.company.inventory[item]-count;d.expedition.supplies[item]=count end
    end
    if M.load(d.expedition)>M.capacity then return false,"error.pack_full" end
    local rng=random.new(d.rng_state)
    d.expedition.biome=offer.biome
    d.expedition.objective=offer.objective or "find_exit"
    d.expedition.relics=0
    d.expedition.layout=dungeon.generate(rng,rank,d.expedition.objective)
    local ids={} for id in pairs(d.expedition.layout.nodes) do ids[#ids+1]=id end;table.sort(ids)
    for _,id in ipairs(ids) do
     local tile=d.expedition.layout.nodes[id]
     if tile.kind=="combat" then
      tile.enemy_id=rng.choice(enemies.families[offer.biome])
      -- Rare mixed packs at rank F; more common at higher ranks. Persist the
      -- composition in the graph so approach previews and reloads agree.
      if rng.chance(math.min(.40,.12+(rank-1)*.05)) then tile.extra_enemy_id=rng.choice(enemies.families[offer.biome]) end
     end
     if tile.kind=="boss" then tile.enemy_id="boss_"..offer.biome end
    end
    d.company.dungeon_offers=nil
    d.expedition.node=d.expedition.layout.entrance
    d.rng_state=rng.get_state()
    d.statistics.expeditions_started=(d.statistics.expeditions_started or 0)+1
    return true
   end
  end
  return false,"error.adventurer_unavailable"
 end)
end
local function finish(d,c,won,retreated)
 local e=d.expedition
 c.busy=nil
 if won or retreated then
  if won and e.objective=="recover_relics" then e.gold=e.gold+30;e.xp=e.xp+30 end
  -- A retreat extracts earned loot and XP, but forfeits the objective bonus
  -- and half of the expedition gold. Never count it as a completion.
  e.reward_gold=won and (e.gold+20) or math.floor(e.gold/2)
  e.reward_xp=won and (e.xp+40) or e.xp
  d.company.gold=d.company.gold+e.reward_gold
  d.company.inventory=d.company.inventory or {}
  for id,count in pairs(e.supplies or {}) do d.company.inventory[id]=(d.company.inventory[id] or 0)+count end
  instances.ensure(d)
  local cargo_ids={} for id in pairs(e.cargo or {}) do cargo_ids[#cargo_ids+1]=id end;table.sort(cargo_ids)
  for _,id in ipairs(cargo_ids) do
   local count=e.cargo[id]
   d.company.inventory[id]=(d.company.inventory[id] or 0)+count
   if item_defs[id] and item_defs[id].slot then for i=1,count do instances.add(d,id) end end
  end
  d.company.inventory.ancient_coin=(d.company.inventory.ancient_coin or 0)+(e.loot or 0)
  -- Expedition-only survival conditions expire on surviving extraction.
  c.survival.hunger=0
  for i=#(c.injuries or {}),1,-1 do
   if c.injuries[i]=="bleeding" or c.injuries[i]=="poisoned" then
    table.remove(c.injuries,i)
   end
  end
  local restored=stats.calculate(c)
  c.survival.health=restored.max_health
  c.survival.mind=restored.max_mind
  e.stamina=restored.max_stamina
  c.mind_broken=nil;e.health_notice=nil;e.status_damage=nil;e.effects=nil
  c.experience=c.experience+e.reward_xp
  if won then d.statistics.expeditions_completed=(d.statistics.expeditions_completed or 0)+1
  else d.statistics.expeditions_retreated=(d.statistics.expeditions_retreated or 0)+1 end
 else
  c.alive=false
  d.statistics.characters_lost=(d.statistics.characters_lost or 0)+1
  d.company.memorial=d.company.memorial or {}
  d.company.memorial[#d.company.memorial+1]={id=c.id,name=c.name,class=c.class,level=c.level,cause=e.enemy and e.enemy.id or (biomes.biomes[e.biome or "crypt"]).enemy,dungeon=e.biome or "crypt"}
  if d.company.selected_character_id==c.id then d.company.selected_character_id=nil end
 end
 e.effects=nil
 for _,foe in ipairs(M.enemies(e)) do foe.effects=nil end
 e.state=won and "victory" or retreated and "retreat" or "death"
end
-- A living hero at zero HP is critical. The state is derived from persisted
-- HP and alive, so old saves need no migration or additional flag.
function M.is_critical(c)
 return c and c.alive and c.survival.health<=0 or false
end
local function hurt_hero(d,c,rng,amount,cause)
 if amount<=0 then return c.alive end
 local already_critical=M.is_critical(c)
 c.survival.health=math.max(0,c.survival.health-amount)
 if not M.is_critical(c) then return c.alive end
 local e=d.expedition
 if not already_critical then
  e.health_notice="critical"
  return true
 end
 -- Cap at 95% to prevent invulnerability even with stacked equipment.
 if rng.chance(math.min(.95,stats.calculate(c).death_resistance/100)) then
  e.health_notice="deathblow_survived"
  return true
 end
 e.health_notice="deathblow"
 finish(d,c,false)
 if cause then d.company.memorial[#d.company.memorial].cause=cause end
 return false
end
local function has(c,category,id)
 for _,v in ipairs(c[category] or {}) do if v==id then return true end end
 return false
end
local function add_condition(c,category,id)
 if not has(c,category,id) then c[category]=c[category] or {};c[category][#c[category]+1]=id end
end
local function breakdown(c,rng)
 if c.survival.mind==0 and not c.mind_broken then c.mind_broken=true;c.survival.stress=100 end
 if c.survival.mind>0 then c.mind_broken=nil end
 local max_mind=stats.calculate(c).max_mind
 local unstable=c.survival.mind>0 and c.survival.mind<=max_mind*.25
 local full_breakdown=c.survival.stress>=100
 if full_breakdown or (unstable and rng.chance(.04)) then
  local pool={}
  for _,id in ipairs({"paranoia","hopelessness","irrationality","masochism"}) do
   if not has(c,"afflictions",id) then pool[#pool+1]=id end
  end
  if #pool>0 then add_condition(c,"afflictions",rng.choice(pool)) end
  if full_breakdown then c.survival.stress=65 end
  c.survival.mind=math.max(0,c.survival.mind-10)
  if c.survival.mind==0 then c.mind_broken=true end
 end
end
local function tick(d,c,rng)
 d.expedition.health_notice=nil
 local damage=0
 local effects={}
 local function hurt(id,amount,mind)
  damage=damage+amount
  effects[#effects+1]={id=id,hp=amount,mind=mind or 0}
 end
 if c.survival.hunger>=100 then
  local st=stats.calculate(c)
  local mind=math.min(c.survival.mind,math.max(2,math.ceil(st.max_mind*.05)))
  hurt("starvation",math.max(2,math.ceil(st.max_health*.05)),mind)
  c.survival.mind=math.max(0,c.survival.mind-mind)
 end
 if has(c,"injuries","bleeding") then hurt("bleeding",1) end
 if has(c,"injuries","poisoned") then hurt("poisoned",1,math.min(1,c.survival.mind));c.survival.mind=math.max(0,c.survival.mind-1) end
 d.expedition.status_damage=effects
 if has(c,"injuries","bleeding") and rng.chance(.02) then add_condition(c,"injuries","infection") end
 breakdown(c,rng)
 -- A simultaneous damage-over-time tick counts as one damaging event.
 local cause=has(c,"injuries","bleeding") and "bleeding" or has(c,"injuries","poisoned") and "poisoned" or "starvation"
 return hurt_hero(d,c,rng,damage,cause)
end
local parts={"head","torso","left_arm","right_arm","left_leg","right_leg"}
local function anatomy(enemy,rng,rank)
 if enemy.parts then return enemy.parts end
 local hp=math.max(1,enemy.health)
 enemy.parts={};enemy.part_max={}
 local profile=enemies.anatomy(enemy.id)
 rank=math.max(1,math.min(7,math.floor(tonumber(rank) or 1)))
 local missing=(enemy.boss and {15,10,6,3,1,0,0} or {30,22,14,8,3,1,0})[rank]
 local damaged=(enemy.boss and {40,32,24,15,7,2,0.1} or {50,45,36,26,14,5,0.5})[rank]
 for _,part in ipairs(profile.parts) do
  local max=math.ceil(hp*(part=="torso" and 1 or part=="head" and .45 or .35))
  enemy.part_max[part]=max
  local value=max
  if rng and part~="torso" and not (part=="head" and profile.head_fatal) then
   local roll=rng.integer(1,1000)/10
   if roll<=missing then value=0
   elseif roll<=missing+damaged then value=math.max(1,math.floor(max*.45)) end
  end
  enemy.parts[part]=value
 end
 return enemy.parts
end
function M.targets(enemy)
 local result={}
 for _,part in ipairs(enemies.anatomy(enemy.id).parts) do
  if not enemy.parts or (enemy.parts[part] or 0)>0 then result[#result+1]=part end
 end
 return result
end
function M.wounds(enemy)
 local result={}
 for _,part in ipairs(enemies.anatomy(enemy.id).parts) do
  local hp=enemy.parts and enemy.parts[part]
  local max=enemy.part_max and enemy.part_max[part]
  if hp==0 then result[#result+1]={part=part,missing=true}
  elseif hp and max and hp<=max*.5 then result[#result+1]={part=part,missing=false} end
 end
 return result
end
local function penalties(enemy)
 local profile=enemies.anatomy(enemy.id)
 local power,dodge=0,0
 for _,w in ipairs(M.wounds(enemy)) do
  local severity=w.missing and 1 or .5
  local part=w.part
  if part:find("arm") or part:find("branch") then power=power+(profile.arm_power or 0)*severity
  elseif part:find("wing") then power=power+(profile.wing_power or 0)*severity;dodge=dodge+(profile.wing_dodge or 0)*severity
  elseif part:find("leg") or part:find("root") then power=power+(profile.leg_power or 0)*severity;dodge=dodge+(profile.leg_dodge or 0)*severity
  elseif part=="head" then power=power+.15*severity end
 end
 return math.min(.85,power),math.min(.6,dodge)
end
-- A persisted solo initiative ledger. Legacy encounters resume at the hero
-- decision boundary; future party initiatives can replace the two actor IDs.
local function legacy_hero_turns(e)
 return math.max(0,((e.enemy and e.enemy.turn) or 0)-(e.surprise=="hero_surprised" and 1 or 0))
end
function M.hero_turn_number(e)
 return ((e.turns and e.turns.hero) or legacy_hero_turns(e))+1
end
local function turn_state(e)
 if not e.turns then
  e.turns={next="hero",hero=legacy_hero_turns(e),enemy=(e.enemy and e.enemy.turn) or 0}
 end
 return e.turns
end
local function complete_turn(e,c,actor,extra,acting,round_size)
 local turns=turn_state(e)
 turns[actor]=(turns[actor] or 0)+1
 turns.next=actor=="hero" and "enemy" or "hero"
 if not c.alive or not e.enemy or e.state~="combat" then return end
 local group=M.enemies(e)
 local divisor=(round_size or #group)+1
 if actor=="hero" then
  effects.advance(e)
  for _,foe in ipairs(group) do if effects.active(foe,"braced") then foe.effects.braced=nil end end
 end
 local s=stats.calculate(c)
 -- Preserve the same passive total over a complete round, regardless of
 -- the number of enemies. Early kills naturally skip their response recovery.
 e.stamina=math.min(s.max_stamina,(e.stamina or s.max_stamina)+s.stamina_recovery/divisor+(extra or 0))
 for _,foe in ipairs(group) do
  if foe.health>0 then foe.stamina=math.min(foe.max_stamina or 50,(foe.stamina or 50)+4/divisor+(actor=="enemy" and foe==acting and foe.resting and 8 or 0)) end
  foe.resting=nil
 end
end
local function enemy_turn(d,c,rng,ability,stunned,intent,foe,round_size)
 local e=d.expedition
 foe=foe or e.enemy
 local s=stats.calculate(c)
 local received=0
 local enemy_action="none"
 foe.stamina=foe.stamina or 50
 -- The hero may have destroyed the final arm after the intent was shown.
 if intent=="crush" and not can_crush(foe) then intent="strike" end
 local cost=enemy_cost(intent)
 local can_attack=foe.stamina>=cost
 if can_attack and not stunned then foe.stamina=foe.stamina-cost end
 if stunned then
  enemy_action="stunned"
 elseif not can_attack or intent=="catch_breath" then
  enemy_action="catch_breath"
  foe.resting=true
 elseif intent=="brace" then
  enemy_action="brace"
  effects.apply(foe,"braced",1)
 elseif rng.chance(math.min(.95,s.dodge/100+(ability.evade or 0))) then
  enemy_action="dodged"
 else
   enemy_action=intent
   local multiplier=intent=="crush" and 1.6 or intent=="frenzy" and 1.8 or intent=="spores" and .7 or 1
   if intent=="spores" and not rng.chance(s.poison_resistance/100) then add_condition(c,"injuries","poisoned") end
   if intent=="hex" then c.survival.mind=math.max(0,c.survival.mind-10);c.survival.stress=math.min(100,c.survival.stress+8) end
   if intent=="regrow" then foe.health=math.min(foe.max_health or foe.health,foe.health+5) end
   received=math.max(1,math.floor((foe.attack*multiplier*effects.power(foe)*(1-(penalties(foe)))-math.floor(s.defense/2))*(1-(ability.guard or 0))))
   if intent=="terror" then c.survival.stress=math.min(100,c.survival.stress+math.ceil(12*(1-s.fear_resistance/100))) end
   if intent=="terror" or intent=="hex" then effects.apply(e,"shaken",2) end
   if intent=="drain" then c.survival.mind=math.max(0,c.survival.mind-6) end
   if intent=="venom" and not rng.chance(s.poison_resistance/100) then c.survival.stress=math.min(100,c.survival.stress+5);received=received+3;add_condition(c,"injuries","poisoned") end
   if intent=="crush" and not rng.chance(s.bleed_resistance/100) then add_condition(c,"injuries","bleeding") end
   local struck=rng.choice(parts)
   local limb=c.body_parts and c.body_parts[struck]
   if limb and not limb.missing then
    limb.health=math.max(0,limb.health-received*4)
    if limb.health==0 and struck~="head" and struck~="torso" then limb.missing=true end
    if limb.health<=50 then
     local injury=({left_arm="fractured_arm",right_arm="fractured_arm",left_leg="damaged_knee",right_leg="damaged_knee",torso="damaged_ribs",head="damaged_eye"})[struck]
     c.injuries=c.injuries or {};local found=false
     for _,id in ipairs(c.injuries) do if id==injury then found=true end end
     if not found then c.injuries[#c.injuries+1]=injury end
    end
   end
   hurt_hero(d,c,rng,received,foe.id)
  end
 if c.alive then breakdown(c,rng) end
 foe.turn=(foe.turn or 0)+1
 -- Only enemy-owned debuffs age here; brace is consumed by a hero turn.
 if effects.active(foe,"weakened") then
  local n=foe.effects.weakened-1;foe.effects.weakened=n>0 and n or nil
 end
 complete_turn(e,c,"enemy",nil,foe,round_size)
 return received,enemy_action
end
function M.take_loot(p)
 return change(p,function(d)
  local e=d.expedition
  if not e or e.state~="explore" or not e.pending_loot then return false,"error.action_unavailable" end
  if M.load(e)>=M.capacity then return false,"error.pack_full" end
  local id=e.pending_loot
  e.cargo=e.cargo or {};e.cargo[id]=(e.cargo[id] or 0)+1
  e.pending_loot=nil;e.loot_notice=id
  return true
 end)
end
function M.leave_loot(p)
 return change(p,function(d)
  local e=d.expedition
  if not e or e.state~="explore" or not e.pending_loot then return false,"error.action_unavailable" end
  e.pending_loot=nil;e.loot_notice=nil
  return true
 end)
end
function M.discard(p,id,category)
 return change(p,function(d)
  local e=d.expedition
  if not e or e.state~="explore" then return false,"error.action_unavailable" end
  if category=="legacy" and id=="ancient_coin" and (e.loot or 0)>0 then e.loot=e.loot-1;return true end
  if category~="supplies" and category~="cargo" then return false,"error.action_unavailable" end
  local list=category=="supplies" and e.supplies or e.cargo
  if not list or (list[id] or 0)<1 then return false,"error.action_unavailable" end
  list[id]=list[id]-1
  return true
 end)
end
local function apply_supply(e,c,id)
  if not e.supplies or (e.supplies[id] or 0)<1 then return false,"error.not_enough_supplies" end
  local function remove(condition)
   for i,v in ipairs(c.injuries or {}) do if v==condition then table.remove(c.injuries,i);return true end end
   return false
  end
  if id=="torch" and (e.torch or 100)<100 then e.torch=math.min(100,(e.torch or 100)+25)
  elseif id=="ration" and c.survival.hunger>0 then c.survival.hunger=math.max(0,c.survival.hunger-35)
  elseif id=="bandage" and remove("bleeding") then
  elseif id=="antidote" and remove("poisoned") then
  elseif id=="healing_salve" and c.survival.health<stats.calculate(c).max_health then
   c.survival.health=math.min(stats.calculate(c).max_health,c.survival.health+12)
  else return false,"error.supply_not_needed" end
  e.supplies[id]=e.supplies[id]-1
  return true

end
function M.use_supply(p,id)
 local e=p.expedition
 if e and e.state=="combat" then
  if id=="torch" or id=="ration" then return false,"error.action_unavailable" end
  return M.attack(p,M.targets(e.enemy)[1],"supply:"..id)
 end
 return change(p,function(d)
  local e=d.expedition;local c=M.character(d)
  if not e or not c or e.state~="explore" then return false,"error.action_unavailable" end
  local ok,err=apply_supply(e,c,id)
  if ok then e.status_damage=nil;e.health_notice=nil end
  return ok,err
 end)
end
function M.extinguish(p)
 return change(p,function(d)
  local e=d.expedition;if not e or e.state~="explore" then return false,"error.action_unavailable" end
  e.torch=0;return true
 end)
end
function M.stealth_chance(c,torch,awareness)
 local st=stats.calculate(c)
 local a=st.attributes
 local base=15+a.perception+a.agility*.8+(c.class=="rogue" and 5 or 0)+(((c.skill_levels or {}).ambush or 1)-1)*5-((c.equipment or {}).armor=="chainmail" and 8 or 0)
 local light=math.max(0,math.min(100,torch or 100))
 local multiplier=light==0 and 0 or math.ceil(light/25)/4
 local alert=awareness=="alerted" and 0 or awareness=="suspicious" and .5 or 1
 -- Hunger, leg injuries and mental deterioration reduce approach control.
 local mobility=math.min(1,st.speed/math.max(1,a.agility))
 local focus=math.min(1,st.accuracy/math.max(1,60+a.perception*2))
 return math.floor(math.max(0,math.min(80,base))*multiplier*alert*mobility*focus)
end
function M.advance(p)
 return change(p,function(d)
  local e=d.expedition
  local c=M.character(d)
  if not e or not c or e.state~="explore" then return false,"error.action_unavailable" end
  if e.pending_loot then return false,"error.resolve_pending_loot" end
  local rng=random.new(d.rng_state)
  if not e.layout then
   e.layout=dungeon.generate(rng);e.node=e.layout.entrance
  end
  local current=e.layout.nodes[e.node]
  local next_id=e.next_node or current.next
  if not next_id then return false,"error.action_unavailable" end
  if e.layout.nodes[next_id].kind=="exit" then
   if e.objective=="recover_relics" and (e.relics or 0)<2 or e.objective=="defeat_boss" and not e.boss_defeated then return false,"error.objective_incomplete" end
   e.node=next_id;e.next_node=nil;e.room=e.room+1
   d.rng_state=rng.get_state()
   finish(d,c,true)
   return true
  end
  e.room=e.room+1
  e.torch=math.max(0,(e.torch or 100)-6)
  local light=e.torch==0 and 5 or 4-math.floor((e.torch-1)/25)
  e.event_result=nil;e.loot_notice=nil;e.pending_loot=nil
  c.survival.hunger=math.min(100,c.survival.hunger+3)
  c.survival.stress=math.min(100,c.survival.stress+2*({1,1.1,1.25,1.5,2})[light]*(stats.calculate(c).stress_gain or 1)*(stats.calculate(c).narrow_passage_stress or 1))
  if not tick(d,c,rng) then d.rng_state=rng.get_state();return true end

  e.next_node=nil;e.node=next_id
  -- Repeated exposure along a straight corridor can escalate awareness.
  local look=e.layout.nodes[next_id]
  local perception=stats.calculate(c).attributes.perception
  local detection=math.max(.05,math.min(.9,.25+(e.torch or 100)/250+-M.stealth_chance(c,e.torch)/200-perception/100))
  for distance=1,4 do
   if not look or look.kind=="junction" or not look.next then break end
   local ahead=e.layout.nodes[look.next]
   if not ahead then break end
   if ahead.kind=="combat" or ahead.kind=="boss" then
    ahead.awareness=ahead.awareness or "unaware"
    if rng.chance(detection/distance) then
     ahead.awareness=ahead.awareness=="unaware" and "suspicious" or "alerted"
    end
    break
   end
   look=ahead
  end
  local tile=e.layout.nodes[next_id]
  if tile.kind=="combat" or tile.kind=="boss" then
   e.state="combat";e.effects=nil;e.reinforcements={};e.combat_log=nil;e.refused_action=nil
   local biome=biomes.biomes[e.biome or "crypt"]
   local grouped=tile.kind=="combat" and tile.extra_enemy_id~=nil
   local function create_enemy(id,boss,slot)
    local hp=12+math.floor(e.room/3)+((e.layout.rank or 1)-1)*5+biome.health
    local attack=5+math.floor(e.room/6)+((e.layout.rank or 1)-1)*2+biome.attack
    if grouped then hp=math.max(5,math.floor(hp*.75));attack=math.max(2,math.floor(attack*.75)) end
    if boss then hp=hp*2;attack=attack+3 end
    local foe={id=id,health=hp,max_health=hp,attack=attack,boss=boss or nil,slot=slot}
    anatomy(foe,rng,e.layout and e.layout.rank or 1)
    return foe
   end
   local boss=tile.kind=="boss"
   e.enemy=create_enemy(boss and ("boss_"..(e.biome or "crypt")) or tile.enemy_id or rng.choice(enemies.families[e.biome or "crypt"]),boss,1)
   if grouped then e.reinforcements[1]=create_enemy(tile.extra_enemy_id,false,2) end
   e.cooldowns={}
   local st=stats.calculate(c)
   local hero=M.stealth_chance(c,e.torch,tile.awareness)
   local foe=math.max(0,math.min(100-hero,({5,10,20,35,50})[light]+10-st.attributes.perception))
   if tile.awareness=="alerted" then hero=0;foe=math.min(100,foe+20) elseif tile.awareness=="suspicious" then foe=math.min(100-hero,foe+10) end
   local roll=rng.integer(1,100)
   e.surprise=roll<=hero and "enemy_surprised" or roll<=hero+foe and "hero_surprised" or "normal"
   e.stamina=math.floor(st.max_stamina*(e.surprise=="enemy_surprised" and 1 or e.surprise=="hero_surprised" and .25 or .65))
   local group=M.enemies(e)
   for _,target in ipairs(group) do
    target.max_stamina=50;target.stamina=math.floor(50*(e.surprise=="hero_surprised" and 1 or e.surprise=="enemy_surprised" and .25 or .65))
   end
   e.turns={next=e.surprise=="hero_surprised" and "enemy" or "hero",hero=0,enemy=0}
   if e.surprise=="hero_surprised" then
    local total,action,responses=0,"none",{}
    for _,target in ipairs(group) do
     if not c.alive then break end
     local received,outcome=enemy_turn(d,c,rng,{},false,M.intent(target,true),target,#group)
     total=total+received;action=outcome;responses[#responses+1]={slot=target.slot,id=target.id,action=outcome,received=received}
    end
    e.combat_log={skill="opening_enemy",damage=0,received=total,enemy_action=action,responses=responses}
   end
  elseif tile.kind~="empty" then
   e.event=tile.kind;e.state="event"
  end
  if e.state~="victory" then d.rng_state=rng.get_state() end
  return true
 end)
end
local choices={camp={rest=true,leave=true},merchant={trade=true,leave=true},stranger={help=true,leave=true},cursed_object={touch=true,leave=true},locked_door={force=true,leave=true},relic={recover=true},junction={left=true,right=true},chest={open=true,leave=true},trap={disarm=true,avoid=true},shrine={pray=true,leave=true}}
function M.choose(p,choice)
 return change(p,function(d)
  local e=d.expedition
  local c=M.character(d)
  if not e or not c or e.state~="event" or not choices[e.event] or not choices[e.event][choice] then return false,"error.action_unavailable" end
  local rng=random.new(d.rng_state)
  local st=stats.calculate(c)
  e.event_result="safe";e.health_notice=nil
  if e.event=="camp" and choice=="rest" then
   c.survival.health=math.min(st.max_health,c.survival.health+6)
   c.survival.mind=math.min(st.max_mind,c.survival.mind+8)
   c.survival.stress=math.max(0,c.survival.stress-10)
   c.survival.hunger=math.min(100,c.survival.hunger+5)
   e.event_result="rested"
  elseif e.event=="merchant" and choice=="trade" then
   if e.gold<10 then return false,"error.not_enough_gold" end
   if M.load(e)>=M.capacity then return false,"error.pack_full" end
   e.gold=e.gold-10;e.supplies=e.supplies or {}
   local id=rng.choice({"ration","bandage","antidote","healing_salve","torch"})
   e.supplies[id]=(e.supplies[id] or 0)+1;e.loot_notice=id;e.event_result="traded"
  elseif e.event=="stranger" and choice=="help" then
   if (e.supplies or {}).ration and e.supplies.ration>0 then
    e.supplies.ration=e.supplies.ration-1
    if rng.chance(.7) then drop(e,rng,false);e.event_result="gratitude"
    else c.survival.stress=math.min(100,c.survival.stress+8);e.event_result="betrayed" end
   else return false,"error.not_enough_supplies" end
  elseif e.event=="cursed_object" and choice=="touch" then
   if rng.chance(math.min(.85,.35+st.attributes.willpower*.025)) then
    drop(e,rng,true);e.event_result="curse_reward"
   else
    add_condition(c,"afflictions","paranoia")
    c.survival.mind=math.max(0,c.survival.mind-12)
    c.survival.stress=math.min(100,c.survival.stress+20);e.event_result="cursed"
   end
  elseif e.event=="locked_door" and choice=="force" then
   if rng.chance(math.min(.9,.25+st.attributes.strength*.04)) then
    e.gold=e.gold+12;drop(e,rng,false);e.event_result="treasure"
   else
    hurt_hero(d,c,rng,5,"locked_door")
    if not rng.chance(st.bleed_resistance/100) then add_condition(c,"injuries","bleeding") end
    e.event_result="injury"
   end
  elseif e.event=="relic" then
   e.relics=(e.relics or 0)+1;e.event_result="relic"
  elseif e.event=="junction" then
   e.path=choice
   if e.layout then e.next_node=e.layout.nodes[e.node][choice] end
   if rng.chance(.35) then e.gold=e.gold+8;e.event_result="gold" end
  elseif e.event=="chest" and choice=="open" then
   if rng.chance(.75) then e.gold=e.gold+15;drop(e,rng,false);e.event_result="treasure"
   else c.survival.stress=math.min(100,c.survival.stress+10);e.event_result="fright" end
  elseif e.event=="trap" and choice=="disarm" then
   if rng.chance(math.min(.9,.3+st.attributes.perception*.035)) then e.gold=e.gold+10;e.event_result="gold"
   else
    local biome=e.biome or "crypt"
    hurt_hero(d,c,rng,biome=="caverns" and 12 or 8,biomes.biomes[biome].hazard)
    if biome=="sewers" then c.survival.stress=math.min(100,c.survival.stress+12);if not rng.chance(st.poison_resistance/100) then add_condition(c,"injuries","poisoned") end end
    if biome=="woods" then c.survival.hunger=math.min(100,c.survival.hunger+8) end
    c.injuries=c.injuries or {}
    local found=false
    for _,id in ipairs(c.injuries) do if id=="damaged_knee" then found=true end end
    if not found then c.injuries[#c.injuries+1]="damaged_knee" end
    e.event_result="injury"
   end
  elseif e.event=="shrine" and choice=="pray" then
   if rng.chance(.65) then
    c.positive_quirks=c.positive_quirks or {}
    local found=false
    for _,id in ipairs(c.positive_quirks) do if id=="resolute" then found=true end end
    if not found then c.positive_quirks[#c.positive_quirks+1]="resolute" end
    c.survival.stress=math.max(0,c.survival.stress-10)
    e.event_result="blessing"
   else c.survival.stress=math.min(100,c.survival.stress+15);e.event_result="fright" end
  end
  if c.alive then breakdown(c,rng);e.state="explore" end
  e.event=nil
  d.rng_state=rng.get_state()
  return true
 end)
end
-- Ordinary skills use stamina, not cooldowns. Ignore old save entries.
function M.cooldown(e,skill) return 0 end
local abilities={
 slash={power=1},guard={guard=.65},shield_bash={power=.7,stun=.65},cleave={power=1.5},
 stab={power=1,accuracy=.15},evade={evade=.75},poison_strike={power=.8,poison=3},ambush={power=1.7},
 arcane_bolt={power=1,magic=true,mind=3},meditate={restore=10},fireball={power=1.7,magic=true,mind=8},ward={guard=.8,mind=4}
}
-- Advanced techniques require their associated weapon. Starter attacks remain
-- available without gear, since newly recruited adventurers start unequipped.
local required_weapon={cleave="blade",poison_strike="dagger",fireball="staff"}
local stamina_costs={flee=16,slash=12,guard=6,shield_bash=20,cleave=32,stab=10,evade=8,poison_strike=20,ambush=30,arcane_bolt=10,meditate=0,fireball=25,ward=10,catch_breath=0}
function M.stamina_cost(c,skill)
 local st=stats.calculate(c)
 return math.max(0,math.ceil((stamina_costs[skill] or 0)*(1-st.stamina_efficiency/100)/(1+((c.skill_levels or {})[skill] or 1)*.05-.05)))
end
abilities.catch_breath={}
abilities.flee={}
-- Provisional solo-combat escape balance. Wounds and hunger affect calculated
-- speed; the enemy's agility and boss status make escape harder.
function M.flee_chance(c,enemy,group_size)
 local st=stats.calculate(c)
 local _,dodge_penalty=penalties(enemy)
 return math.max(.15,math.min(.85,.35+st.speed*.025+dodge_penalty*.35-(enemies.definition(enemy.id).dodge or 0)*.5-(enemy.boss and .18 or 0)-math.max(0,(group_size or 1)-1)*.12))
end
function M.retreat(p)
 local e=p.expedition
 if not e then return false,"error.action_unavailable" end
 if e.state=="combat" and e.enemy then return M.attack(p,M.targets(e.enemy)[1],"flee") end
 return change(p,function(d)
  local ex=d.expedition
  local c=M.character(d)
  if not ex or not c or not c.alive or (ex.state~="explore" and ex.state~="event") then return false,"error.action_unavailable" end
  if ex.pending_loot then return false,"error.resolve_pending_loot" end
  finish(d,c,false,true)
  return true
 end)
end
-- Shared gate for UI and simulation; no save or RNG changes.
function M.action_status(c,e,skill)
 if not c or not e or e.state~="combat" or not c.alive or type(skill)~="string" or (e.turns and e.turns.next~="hero") then return false,"error.action_unavailable" end
 local supply=skill:match("^supply:(.+)$")
 if supply and supply~="bandage" and supply~="antidote" and supply~="healing_salve" then return false,"error.action_unavailable" end
 local known=skill=="catch_breath" or skill=="flee" or supply~=nil
 for _,id in ipairs(c.skills or {}) do if id==skill then known=true end end
 local ability=supply and {} or abilities[skill]
 if not known or not ability then return false,"error.action_unavailable" end
 local limbs=c.body_parts or {}
 local no_arms=limbs.left_arm and limbs.left_arm.missing and limbs.right_arm and limbs.right_arm.missing
 local missing=0
 for _,part in ipairs({"left_arm","right_arm"}) do
  if limbs[part] and limbs[part].missing then missing=missing+1 end
 end
 local physical=ability.power and not ability.magic
 if no_arms and (physical or supply or skill=="guard") then return false,"error.missing_arms" end
 if missing>0 and (skill=="shield_bash" or skill=="cleave") then return false,"error.missing_arms" end
 local weapon=required_weapon[skill]
 if weapon then
  local item=item_defs[(c.equipment or {}).weapon]
  if not item or item.weapon_type~=weapon then return false,"error.requires_"..weapon end
  if no_arms then return false,"error.missing_arms" end
 end
 if skill=="evade" and limbs.left_leg and limbs.left_leg.missing and limbs.right_leg and limbs.right_leg.missing then return false,"error.action_unavailable" end
 local st=stats.calculate(c)
 if (e.stamina or st.max_stamina)<M.stamina_cost(c,skill) then return false,"error.not_enough_stamina" end
 if c.survival.mind<(ability.mind or 0) then return false,"error.not_enough_mind" end
 if supply and ((e.supplies or {})[supply] or 0)<1 then return false,"error.not_enough_supplies" end
 return true
end
function M.attack(p,part,skill,target_index)
 return change(p,function(d)
  local e=d.expedition
  local c=M.character(d)
  if not e or not c or e.state~="combat" then return false,"error.action_unavailable" end
  local group=M.enemies(e)
  local index=target_index or 1
  local target=group[index]
  if not target then return false,"error.action_unavailable" end
  local body=anatomy(target)
  if not body[part] or body[part]<=0 then return false,"error.action_unavailable" end
  local allowed,reason=M.action_status(c,e,skill)
  if not allowed then return false,reason end
  turn_state(e)
  local supply=skill:match("^supply:(.+)$")
  local ability=supply and {} or abilities[skill]
  local initial=stats.calculate(c)
  e.stamina=e.stamina or initial.max_stamina
  local stamina_cost=M.stamina_cost(c,skill)
  if supply then local ok,err=apply_supply(e,c,supply);if not ok then return false,err end end
  e.stamina=e.stamina-stamina_cost
  local cost=ability.mind or 0
  local rng=random.new(d.rng_state)
  if not tick(d,c,rng) then d.rng_state=rng.get_state();return true end
  e.cooldowns={} -- clear legacy ordinary cooldowns on the first accepted turn
  if c.survival.mind<cost then
   e.stamina=math.min(initial.max_stamina,e.stamina+stamina_cost)
   skill="hesitate";ability={};cost=0
  end
  if not supply and skill~="catch_breath" and skill~="hesitate" and c.survival.mind==0 and rng.chance(.25) then
   e.stamina=math.min(initial.max_stamina,e.stamina+stamina_cost)
   skill="hesitate";ability={};cost=0
   e.refused_action=true
  else e.refused_action=nil end
  c.survival.mind=math.max(0,c.survival.mind-cost)
  local s=stats.calculate(c)
  local level=(c.skill_levels or {})[skill] or 1
  local scale=1+(level-1)*.25
  if skill=="flee" and rng.chance(M.flee_chance(c,e.enemy,#group)) then
   e.combat_log={skill="flee",damage=0,received=0,enemy_action="none"}
   complete_turn(e,c,"hero",nil,nil,#group)
   e.enemy=nil;e.reinforcements=nil;e.cooldowns={};e.effects=nil;e.refused_action=nil
   d.rng_state=rng.get_state()
   finish(d,c,false,true)
   return true
  end
  local damage=0
  local enemy_def=enemies.definition(target.id)
  local _,dodge_penalty=penalties(target)
  local intents={}
  for i,foe in ipairs(group) do intents[foe]=M.enemy_intent(e,i) end
  local enemy_action="none"
  local stunned=false
  local hit,critical,poison_damage=false,false,0
  if ability.restore then c.survival.mind=math.min(s.max_mind,c.survival.mind+math.floor(ability.restore*scale)) end
  if ability.power then
   local chance=math.min(.98,(part=="head" and .55 or part=="torso" and .9 or .75)*s.accuracy/100+(ability.accuracy or 0)+effects.accuracy(e)-math.max(0,(enemy_def.dodge or 0)-dodge_penalty)+dodge_penalty*.5)
   if rng.chance(chance) then
    hit=true
    local power=ability.magic and s.magic_attack or s.attack
    damage=math.max(1,math.floor(power*ability.power*scale*(part=="head" and 1.6 or 1)*.55))
    if not ability.magic then damage=math.max(1,damage-(enemy_def.armor or 0)) end
    damage=math.max(1,math.floor(damage*enemies.resistance(target.id,ability.magic and "magic" or "physical")))
    if rng.chance(s.critical_chance/100) then critical=true;damage=math.floor(damage*1.5) end
    damage=math.max(1,math.floor(damage*effects.damage_taken(target)))
    if skill=="shield_bash" then effects.apply(target,"weakened",2) end
    if ability.poison and rng.chance(1-enemies.resistance(target.id,"poison")) then target.poison=3;target.poison_damage=math.ceil(ability.poison*scale) end
    stunned=ability.stun and rng.chance(ability.stun*(1-enemies.resistance(target.id,"stun"))) or false
    body[part]=math.max(0,body[part]-damage)
    if body[part]==0 and (part=="torso" or part=="head" and enemies.anatomy(target.id).head_fatal) then damage=math.max(damage,target.health) end
   end
  end
  target.health=target.health-damage
  local defeated,poison_total,other_damage={},0,0
  for _,foe in ipairs(group) do
   if foe.poison and foe.poison>0 and foe.health>0 then
    local amount=foe.poison_damage or 3;foe.health=foe.health-amount;foe.poison=foe.poison-1
    poison_total=poison_total+amount
    if foe==target then damage=damage+amount else other_damage=other_damage+amount end
   end
   if foe.health<=0 then defeated[#defeated+1]=foe.slot or 1 end
  end
  poison_damage=poison_total
  complete_turn(e,c,"hero",skill=="catch_breath" and 8 or 0,nil,#group)
  local boss_killed=false
  for i=#group,1,-1 do
   local foe=group[i]
   if foe.health<=0 then
    if foe.boss then e.boss_defeated=true;boss_killed=true;e.gold=e.gold+35;e.xp=e.xp+50 end
    e.gold=e.gold+12;e.xp=e.xp+25
    d.statistics.enemies_killed=(d.statistics.enemies_killed or 0)+1
    remove_enemy(e,i)
   end
  end
  local received,responses=0,{}
  if not e.enemy then
   -- One encounter reward roll avoids a queue of inaccessible items while
   -- foes remain alive; individual kills still award gold and XP.
   if boss_killed or rng.chance(.35) then drop(e,rng,boss_killed) end
   e.state="explore";e.reinforcements=nil;e.cooldowns={};e.effects=nil
   if c.alive then breakdown(c,rng) end
  else
   if skill=="meditate" then effects.apply(e,"focused",2) end
   for _,foe in ipairs(M.enemies(e)) do
    if not c.alive then break end
    local value,action=enemy_turn(d,c,rng,ability,foe==target and stunned,intents[foe],foe,#group)
    received=received+value;enemy_action=action
    responses[#responses+1]={slot=foe.slot or 1,id=foe.id,action=action,received=value}
   end
  end
  e.combat_log={skill=skill,damage=damage+other_damage,target_damage=damage,received=received,enemy_action=enemy_action,hit=ability.power and hit or nil,missed=ability.power and not hit or nil,critical=critical,poison_damage=poison_damage,target_slot=target.slot or 1,defeated=defeated,responses=responses}
  d.rng_state=rng.get_state()
  return true
 end)
end
function M.close(p)
 return change(p,function(d)
  if not d.expedition or (d.expedition.state~="victory" and d.expedition.state~="death" and d.expedition.state~="retreat") then return false,"error.action_unavailable" end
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

