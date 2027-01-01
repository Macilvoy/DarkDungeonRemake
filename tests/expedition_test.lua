local M={}
function M.run()
 local save=require("services.save_service")
 local expedition=require("services.expedition_service")
 local generator=require("systems.character_generator")
 local random=require("systems.random")
 local original=save.save
 local ok,err=pcall(function()
  save.save=function() return true end
  local function profile()
   local rng=random.new(12345)
   local c=generator.generate(rng,"hero","knight","initial")
   c.injuries={};c.negative_quirks={};c.afflictions={}
   return {rng_state=rng.get_state(),statistics={},company={gold=100,inventory={ration=20},roster={c},selected_character_id=c.id,dungeon_offers={{id=1,biome="crypt",rank=1,objective="find_exit"}}}}
  end
  local enemies=require("data.enemies")
  for id in pairs(enemies.definitions) do
   for _,kind in ipairs({"physical","magic"}) do
    assert(enemies.resistance(id,kind)>0)
   end
   for _,kind in ipairs({"poison","stun"}) do
    local value=enemies.resistance(id,kind)
    assert(value>=0 and value<=1)
   end
  end
  assert(enemies.resistance("restless_dead","poison")==1)
  assert(enemies.resistance("crypt_guardian","magic")>1)
  assert(enemies.resistance("boss_crypt","stun")>enemies.resistance("crypt_guardian","stun"))
  assert(enemies.resistance("unknown","physical")==1)
  assert(enemies.resistance("unknown","poison")==0)
  -- Fresh offers honor the approved count and never duplicate biomes.
  for seed=1,50 do
   local offered=profile()
   offered.rng_state=seed*10000;offered.company.dungeon_offers=nil
   assert(expedition.offers(offered))
   local offers=offered.company.dungeon_offers
   assert(#offers>=2 and #offers<=3)
   local seen={}
   for _,offer in ipairs(offers) do
    assert(not seen[offer.biome] and offer.rank==1)
    seen[offer.biome]=true
   end
  end
  local p=profile()
  assert(not expedition.start(p,"hero",1,{ration=17}))
  assert(not p.expedition and p.company.inventory.ration==20)
  assert(expedition.start(p,"hero",1,{ration=16}))
  assert(expedition.load(p.expedition)==16)
  p.expedition.pending_loot="tomb_blade"
  assert(not expedition.take_loot(p))
  local room=p.expedition.room
  local moved,reason=expedition.advance(p)
  assert(not moved and reason=="error.resolve_pending_loot" and p.expedition.room==room and p.expedition.pending_loot=="tomb_blade")
  assert(expedition.discard(p,"ration","supplies"))
  assert(expedition.take_loot(p))
  assert(expedition.load(p.expedition)==16)
  p.expedition.pending_loot="tomb_blade"
  save.save=function() return false end
  assert(not expedition.leave_loot(p) and p.expedition.pending_loot=="tomb_blade")
  save.save=function() return true end
  assert(expedition.leave_loot(p) and not p.expedition.pending_loot)
  assert(not expedition.leave_loot(p))
  local function exit_next(p)
   p.expedition.layout={rank=1,nodes={a={next="b"},b={kind="exit"}}}
   p.expedition.node="a"
  end
  exit_next(p)
  p.expedition.objective="defeat_boss"
  assert(not expedition.advance(p))
  assert(p.expedition.node=="a")
  p.expedition.boss_defeated=true
  local survivor=p.company.roster[1]
  survivor.survival.health=1
  survivor.survival.mind=0;survivor.mind_broken=true
  p.expedition.status_damage={{id="bleeding",hp=1,mind=0}};p.expedition.health_notice="critical"
  survivor.survival.hunger=100
  survivor.survival.stress=99
  survivor.injuries={"bleeding"}
  local exit_rng=p.rng_state
  local exit_light=p.expedition.torch
  assert(expedition.advance(p))
  assert(p.expedition.state=="victory")
  survivor=p.company.roster[1]
  assert(survivor.survival.health==require("systems.stat_calculator").calculate(survivor).max_health and survivor.survival.stress==99)
  assert(survivor.survival.mind==require("systems.stat_calculator").calculate(survivor).max_mind)
  assert(p.expedition.stamina==require("systems.stat_calculator").calculate(survivor).max_stamina)
  assert(survivor.survival.hunger==0 and #survivor.injuries==0)
  assert(not survivor.mind_broken and not p.expedition.health_notice and not p.expedition.status_damage)
  assert(p.expedition.torch==exit_light) -- Equipment loot may consume RNG when its instance is rolled.
  assert(p.company.inventory.ration==19)
  assert(p.company.inventory.tomb_blade==1)
  assert(#p.company.equipment_instances.tomb_blade==1)
  assert(p.statistics.expeditions_completed==1)
  assert(not expedition.advance(p))
  assert(expedition.close(p))
  assert(not p.expedition and not p.company.roster[1].busy)
  p=profile()
  assert(expedition.start(p,"hero",1,{ration=2}))
  p.company.roster[1].survival.health=1
  p.company.roster[1].injuries={"bleeding"}
  p.expedition.layout={rank=1,nodes={a={next="b"},b={kind="empty",next="c"},c={kind="empty",next="d"},d={kind="empty",next="e"},e={kind="empty",next="f"},f={kind="empty"}}}
  p.expedition.node="a";p.rng_state=10000
  -- First damage to zero enters critical state and remains alive.
  assert(expedition.advance(p))
  assert(p.expedition.state=="explore" and expedition.is_critical(p.company.roster[1]))
  assert(p.expedition.health_notice=="critical" and not p.statistics.characters_lost)
  -- A later damaging tick uses the death resistance stat.
  p.rng_state=30000
  assert(expedition.advance(p) and p.expedition.health_notice=="deathblow_survived")
  assert(expedition.is_critical(p.company.roster[1]))
  -- Zero HP by itself is not fatal; non-damaging movement can continue.
  p.company.roster[1].injuries={}
  assert(expedition.advance(p) and p.expedition.state=="explore")
  p.expedition.supplies.healing_salve=1
  assert(expedition.use_supply(p,"healing_salve") and not expedition.is_critical(p.company.roster[1]))
  assert(p.company.roster[1].survival.health>0 and not p.expedition.health_notice)
  -- A new drop to zero restarts the protection. Subsequent failed resistance
  -- is transactional and still produces exactly one memorial record.
  p.company.roster[1].survival.health=1
  p.company.roster[1].injuries={"bleeding"};p.rng_state=10000
  assert(expedition.advance(p) and p.expedition.health_notice=="critical")
  p.rng_state=100000
  save.save=function()return false end
  assert(not expedition.advance(p) and expedition.is_critical(p.company.roster[1]))
  assert(not p.statistics.characters_lost and p.rng_state==100000)
  save.save=function()return true end
  assert(expedition.advance(p))
  assert(p.expedition.state=="death" and p.expedition.health_notice=="deathblow")
  assert(p.company.memorial[1].cause=="bleeding")
  assert(p.statistics.characters_lost==1)
  assert(expedition.close(p))
  assert(#p.company.roster==0 and not p.company.selected_character_id)
  assert(p.company.inventory.ration==18)

  local stats=require("systems.stat_calculator")
  local function combat()
   local q=profile()
   assert(expedition.start(q,"hero",1,{}))
   local hero=q.company.roster[1]
   hero.injuries={};hero.afflictions={};hero.negative_quirks={};hero.positive_quirks={}
   hero.survival.hunger=0;hero.survival.stress=0
   q.expedition.state="combat"
   q.expedition.enemy={id="crypt_guardian",health=1000,max_health=1000,attack=1,stamina=50,max_stamina=50,turn=0}
   q.expedition.stamina=0
   return q
  end
  -- Combat enemy strikes use the same critical transition. Deterministic
  -- high attack and zero agility force a hit for these checks.
  local critical=combat()
  local ch=critical.company.roster[1]
  ch.survival.health=1;ch.attributes.agility=1
  critical.expedition.enemy.attack=100
  critical.rng_state=100000
  assert(expedition.attack(critical,"torso","catch_breath"))
  assert(critical.expedition.state=="combat" and expedition.is_critical(critical.company.roster[1]))
  assert(critical.expedition.health_notice=="critical")
  -- Poison, starvation, traps and locked doors must obey the same rule.
  for _,event in ipairs({"trap","locked_door"}) do
   local hazard=combat()
   hazard.expedition.state="event";hazard.expedition.enemy=nil;hazard.expedition.event=event
   hazard.company.roster[1].survival.health=1
   hazard.rng_state=120000
   assert(expedition.choose(hazard,event=="trap" and "disarm" or "force"))
   assert(hazard.expedition.state=="explore" and expedition.is_critical(hazard.company.roster[1]))
   hazard.expedition.state="event";hazard.expedition.event=event
   hazard.rng_state=100000
   assert(expedition.choose(hazard,event=="trap" and "disarm" or "force"))
   assert(hazard.expedition.state=="death" and hazard.statistics.characters_lost==1)
  end
  local starved=combat()
  starved.expedition.state="explore";starved.expedition.enemy=nil
  starved.expedition.layout={rank=1,nodes={a={next="b"},b={kind="empty",next="c"},c={kind="empty"}}}
  starved.expedition.node="a";starved.company.roster[1].survival.health=1
  starved.company.roster[1].survival.hunger=100
  starved.company.roster[1].injuries={"poisoned"}
  starved.rng_state=100000
  assert(expedition.advance(starved) and expedition.is_critical(starved.company.roster[1]))
  assert(#starved.expedition.status_damage==2 and starved.expedition.health_notice=="critical")
  starved.rng_state=120000
  assert(expedition.advance(starved) and starved.expedition.state=="death")
  -- A surprise strike on encounter entry is damage too, not an automatic
  -- death when it first reduces the hero to zero.
  local stealth_hero=profile().company.roster[1]
  local full=expedition.stealth_chance(stealth_hero,100)
  assert(full>0 and full<=80)
  assert(expedition.stealth_chance(stealth_hero,0)==0)
  assert(expedition.stealth_chance(stealth_hero,50)==math.floor(full*.5))
  assert(expedition.stealth_chance(stealth_hero,100,"alerted")==0)
  local saw_surprise=false
  for seed=1,100 do
   local ambushed=profile()
   assert(expedition.start(ambushed,"hero",1,{}))
   ambushed.expedition.layout={rank=1,nodes={a={next="b"},b={kind="combat",enemy_id="crypt_guardian",awareness="alerted"}}}
   ambushed.expedition.node="a";ambushed.expedition.torch=0
   ambushed.company.roster[1].survival.health=1
   ambushed.rng_state=seed*1000
   assert(expedition.advance(ambushed))
   if ambushed.expedition.surprise=="hero_surprised" then
    assert(ambushed.expedition.state=="combat" and expedition.is_critical(ambushed.company.roster[1]))
    assert(ambushed.expedition.health_notice=="critical")
    assert(ambushed.expedition.turns.next=="hero" and ambushed.expedition.turns.hero==0 and ambushed.expedition.turns.enemy==1)
    assert(ambushed.expedition.combat_log.skill=="opening_enemy" and ambushed.expedition.enemy.turn==1)
    assert(ambushed.expedition.enemy.stamina==40)
    saw_surprise=true;break
   end
  end
  assert(saw_surprise)
  -- Unlike the old guaranteed free hit, an enemy initiative turn can miss.
  local dodged=false
  for seed=1,100 do
   local q=profile()
   assert(expedition.start(q,"hero",1,{}))
   local h=q.company.roster[1];h.attributes.agility=50
   local hp=h.survival.health
   q.expedition.layout={rank=1,nodes={a={next="b"},b={kind="combat",enemy_id="crypt_guardian",awareness="alerted"}}}
   q.expedition.node="a";q.expedition.torch=0;q.rng_state=seed*1000
   assert(expedition.advance(q))
   if q.expedition.surprise=="hero_surprised" and q.expedition.combat_log.enemy_action=="dodged" then
    assert(q.company.roster[1].survival.health==hp)
    assert(q.expedition.turns.hero==0 and q.expedition.turns.enemy==1 and q.expedition.turns.next=="hero")
    dodged=true;break
   end
  end
  assert(dodged)
  local legacy=combat()
  legacy.expedition.enemy.turn=4;legacy.expedition.surprise="hero_surprised"
  assert(expedition.hero_turn_number(legacy.expedition)==4 and not legacy.expedition.turns)
  assert(expedition.attack(legacy,"torso","catch_breath"))
  assert(legacy.expedition.turns.hero==4 and legacy.expedition.turns.enemy==5 and legacy.expedition.turns.next=="hero")
  assert(expedition.hero_turn_number(legacy.expedition)==5)
  local order=combat()
  order.expedition.turns={hero=0,enemy=0,next="enemy"}
  assert(not expedition.attack(order,"torso","catch_breath"))
  order.expedition.turns.next="hero"
  order.expedition.enemy.stamina=0
  order.rng_state=100000
  assert(expedition.attack(order,"torso","catch_breath"))
  assert(order.expedition.turns.hero==1 and order.expedition.turns.enemy==1 and order.expedition.turns.next=="hero")
  assert(order.expedition.combat_log.enemy_action=="catch_breath" and order.expedition.enemy.stamina==12)
  assert(order.expedition.stamina==math.min(require("systems.stat_calculator").calculate(order.company.roster[1]).max_stamina,require("systems.stat_calculator").calculate(order.company.roster[1]).stamina_recovery+8))
  local before_order=order.expedition.turns.hero
  save.save=function()return false end
  assert(not expedition.attack(order,"torso","catch_breath") and order.expedition.turns.hero==before_order)
  save.save=function()return true end
  -- Enemy intent is affordable at the next response, including exactly the
  -- passive recovery from the hero turn; opening ambushes do not get it.
  local foe={id="crypt_guardian",turn=0,stamina=10,max_stamina=50}
  assert(expedition.intent(foe)=="strike" and expedition.intent(foe,true)=="catch_breath")
  foe.stamina=9;assert(expedition.intent(foe)=="catch_breath")
  foe.turn=1;foe.stamina=20;assert(expedition.intent(foe)=="strike")
  foe.stamina=40;assert(expedition.intent(foe)=="crush")
  foe.parts={left_arm=0,right_arm=0,torso=10};assert(expedition.intent(foe)=="strike")
  local effects=require("systems.combat_effects")
  local tactical=combat();local th=tactical.company.roster[1]
  th.skills={"meditate","slash","shield_bash","cleave","poison_strike","fireball"}
  th.survival.mind=stats.calculate(th).max_mind;th.attributes.agility=1
  tactical.expedition.stamina=40;tactical.expedition.enemy.stamina=0
  assert(expedition.attack(tactical,"torso","meditate"))
  assert(effects.active(tactical.expedition,"focused") and tactical.expedition.effects.focused==2)
  save.save=function()return false end
  assert(not expedition.attack(tactical,"torso","catch_breath") and tactical.expedition.effects.focused==2)
  save.save=function()return true end
  assert(expedition.attack(tactical,"torso","catch_breath") and tactical.expedition.effects.focused==1)
  assert(expedition.attack(tactical,"torso","catch_breath") and not effects.active(tactical.expedition,"focused"))
  -- Refresh never stacks and independent buffs/debuffs combine.
  effects.apply(tactical.expedition,"focused",2);effects.apply(tactical.expedition,"focused",2)
  effects.apply(tactical.expedition,"shaken",2)
  assert(tactical.expedition.effects.focused==2 and math.abs(effects.accuracy(tactical.expedition)-.05)<.001)
  assert(#expedition.combat_effects(tactical.expedition)==2)
  -- A low-health, limb-wounded normal enemy telegraphs a defensive turn.
  tactical=combat();local te=tactical.expedition.enemy
  te.health=25;te.max_health=100;te.turn=2;te.stamina=40
  te.parts={torso=100,head=45,left_arm=0,right_arm=35,left_leg=35,right_leg=35}
  te.part_max={torso=100,head=45,left_arm=35,right_arm=35,left_leg=35,right_leg=35}
  assert(expedition.intent(te)=="brace")
  assert(expedition.attack(tactical,"torso","catch_breath"))
  assert(tactical.expedition.combat_log.enemy_action=="brace" and tactical.expedition.combat_log.received==0)
  assert(effects.active(tactical.expedition.enemy,"braced") and tactical.expedition.enemy.stamina==38)
  assert(expedition.attack(tactical,"torso","catch_breath") and not effects.active(tactical.expedition.enemy,"braced"))
  -- Combat feedback is per-action, never inherited from another attack or save.
  tactical=combat();tactical.expedition.enemy.poison=1;tactical.expedition.enemy.poison_damage=3
  assert(expedition.attack(tactical,"torso","catch_breath") and tactical.expedition.combat_log.poison_damage==3)
  assert(expedition.attack(tactical,"torso","catch_breath") and tactical.expedition.combat_log.poison_damage==0)
  assert(not tactical.expedition.combat_log.hit and not tactical.expedition.combat_log.critical and not tactical.expedition.combat_log.missed)
  -- A successful bash weakens two enemy responses, even when one is stunned.
  tactical=combat();th=tactical.company.roster[1];th.skills={"shield_bash"};tactical.expedition.stamina=40;tactical.rng_state=1
  assert(expedition.attack(tactical,"torso","shield_bash"))
  assert(tactical.expedition.combat_log.hit and tactical.expedition.enemy.effects.weakened==1)
  assert(expedition.attack(tactical,"torso","catch_breath") and not effects.active(tactical.expedition.enemy,"weakened"))
  tactical=combat();th=tactical.company.roster[1];th.skills={"cleave","poison_strike","fireball","slash","arcane_bolt"};tactical.expedition.stamina=100
  local allowed,why=expedition.action_status(th,tactical.expedition,"cleave")
  assert(not allowed and why=="error.requires_blade")
  assert(expedition.action_status(th,tactical.expedition,"slash"))
  th.equipment.weapon="iron_sword";assert(expedition.action_status(th,tactical.expedition,"cleave"))
  assert(not expedition.action_status(th,tactical.expedition,"poison_strike"))
  th.equipment.weapon="iron_dagger";assert(expedition.action_status(th,tactical.expedition,"poison_strike"))
  th.equipment.weapon="crystal_staff";assert(expedition.action_status(th,tactical.expedition,"fireball"))
  th.body_parts.left_arm.missing=true;th.body_parts.right_arm.missing=true
  assert(not expedition.action_status(th,tactical.expedition,"fireball"))
  assert(expedition.action_status(th,tactical.expedition,"arcane_bolt"))
  -- Real overflow from opening a chest; a legacy coin stack must be discardable.
  local overflow=profile();assert(expedition.start(overflow,"hero",1,{ration=15}))
  overflow.expedition.loot=1;overflow.expedition.state="event";overflow.expedition.event="chest";overflow.rng_state=1
  assert(expedition.choose(overflow,"open") and overflow.expedition.pending_loot and expedition.load(overflow.expedition)==16)
  assert(not expedition.take_loot(overflow))
  assert(expedition.discard(overflow,"ancient_coin","legacy") and overflow.expedition.pending_loot)
  save.save=function()return false end
  assert(not expedition.take_loot(overflow) and overflow.expedition.pending_loot and expedition.load(overflow.expedition)==15)
  save.save=function()return true end
  assert(expedition.take_loot(overflow) and not overflow.expedition.pending_loot and expedition.load(overflow.expedition)==16)
  -- A real mixed encounter has two independent enemies and a single hero
  -- decision per round. A full round retains the solo passive recovery budget.
  local mixed=combat();local me=mixed.expedition
  me.enemy.slot=1;me.enemy.stamina=30
  me.reinforcements={{id="cave_bat",slot=2,health=1000,max_health=1000,attack=1,stamina=30,max_stamina=50,turn=0}}
  local expected_recovery=stats.calculate(mixed.company.roster[1]).stamina_recovery
  assert(#expedition.enemies(me)==2 and expedition.enemy_intent(me,2)=="strike")
  assert(not expedition.attack(mixed,"torso","catch_breath",3))
  local old_rng=mixed.rng_state
  save.save=function()return false end
  assert(not expedition.attack(mixed,"torso","catch_breath",2) and mixed.rng_state==old_rng and me.enemy.turn==0 and me.reinforcements[1].turn==0)
  save.save=function()return true end
  assert(expedition.attack(mixed,"torso","catch_breath",2))
  me=mixed.expedition
  assert(me.turns.hero==1 and me.turns.enemy==2 and me.turns.next=="hero")
  assert(me.enemy.turn==1 and me.reinforcements[1].turn==1 and #me.combat_log.responses==2)
  assert(math.abs(me.stamina-(expected_recovery+8))<.001)
  assert(math.abs(me.enemy.stamina-22)<.001 and math.abs(me.reinforcements[1].stamina-22)<.001)
  assert(me.combat_log.responses[1].slot==1 and me.combat_log.responses[2].slot==2)
  -- Target another enemy, leave the first untouched and do not complete the tile.
  me.reinforcements[1].health=1;me.stamina=40;mixed.rng_state=1
  assert(expedition.attack(mixed,"torso","slash",2))
  me=mixed.expedition
  assert(me.state=="combat" and #expedition.enemies(me)==1 and me.enemy.slot==1 and me.enemy.health==1000)
  assert(me.combat_log.target_slot==2 and me.combat_log.defeated[1]==2 and #me.combat_log.responses==1)
  assert(mixed.statistics.enemies_killed==1 and not me.pending_loot)
  me.enemy.health=1;me.stamina=40;mixed.rng_state=1
  assert(expedition.attack(mixed,"torso","slash",1) and mixed.expedition.state=="explore")
  assert(mixed.statistics.enemies_killed==2 and not mixed.expedition.enemy and not mixed.expedition.reinforcements)
  -- Killing the primary promotes the survivor without copying its state or
  -- renumbering its stable encounter slot. Poison ticks on all living foes.
  mixed=combat();me=mixed.expedition;me.enemy.slot=1;me.enemy.health=1;me.enemy.poison=1;me.enemy.poison_damage=3
  me.reinforcements={{id="cave_bat",slot=2,health=100,max_health=100,attack=1,turn=2,stamina=30,poison=2,poison_damage=4}}
  assert(expedition.attack(mixed,"torso","catch_breath"))
  me=mixed.expedition;assert(me.enemy.slot==2 and me.enemy.health==96 and me.enemy.poison==1 and me.enemy.turn==3)
  assert(me.combat_log.poison_damage==7 and me.combat_log.damage==7 and me.combat_log.target_damage==3)
  assert(me.combat_log.defeated[1]==1 and #me.combat_log.responses==1)
  -- The generator persists second foe IDs and opening surprise gives each
  -- surviving foe one actual response before the first hero decision.
  local ambush_group=false
  for seed=1,80 do
   local q=profile();assert(expedition.start(q,"hero",1,{}));q.rng_state=seed*10000
   q.expedition.layout={rank=1,nodes={a={next="b"},b={kind="combat",enemy_id="restless_dead",extra_enemy_id="crypt_guardian",next="c"},c={kind="exit"}}}
   q.expedition.node="a";q.expedition.torch=0
   assert(expedition.advance(q))
   assert(#expedition.enemies(q.expedition)==2)
   if q.expedition.surprise=="hero_surprised" then
    assert(q.expedition.turns.hero==0 and q.expedition.turns.enemy==2 and #q.expedition.combat_log.responses==2)
    ambush_group=true;break
   end
  end
  assert(ambush_group)
  -- A fatal first enemy response must not execute the next attacker or
  -- produce another graveyard entry. The result remains separate from loot.
  local fatal_group=false
  for seed=1,40 do
   mixed=combat();me=mixed.expedition;me.enemy.slot=1;me.enemy.attack=200
   me.reinforcements={{id="cave_bat",slot=2,health=100,max_health=100,attack=200,turn=0,stamina=50}}
   mixed.company.roster[1].survival.health=0;mixed.company.roster[1].attributes.agility=1;mixed.rng_state=seed*10000
   assert(expedition.attack(mixed,"torso","catch_breath"))
   if mixed.expedition.state=="death" and #mixed.expedition.combat_log.responses==1 then
    assert(mixed.expedition.reinforcements[1].turn==0 and #mixed.company.memorial==1 and mixed.statistics.characters_lost==1)
    fatal_group=true;break
   end
  end
  assert(fatal_group)

  -- New condition history is recorded once, with encounter context, only
  -- after a successful save. A failed write must not leak an acquired injury.
  local history=profile()
  assert(expedition.start(history,"hero",1,{}))
  history.expedition.state="event";history.expedition.event="trap";history.rng_state=120000
  save.save=function()return false end
  assert(not expedition.choose(history,"disarm") and not history.expedition.condition_history)
  save.save=function()return true end
  assert(expedition.choose(history,"disarm"))
  local records=history.expedition.condition_history
  assert(records and #records==1 and records[1].id=="damaged_knee" and records[1].source=="event" and records[1].detail=="trap")
  history.expedition.state="event";history.expedition.event="trap";history.rng_state=120000
  assert(expedition.choose(history,"disarm") and #history.expedition.condition_history==1)
  local survivor=history.company.roster[1]
  survivor.survival.hunger=90
  survivor.injuries={"damaged_knee","bleeding","poisoned"}
  local hp,mind,stress=survivor.survival.health,survivor.survival.mind,survivor.survival.stress
  assert(expedition.retreat(history) and #history.expedition.condition_history==1)
  survivor=history.company.roster[1]
  assert(survivor.survival.hunger==0 and #survivor.injuries==1 and survivor.injuries[1]=="damaged_knee")
  local restored=require("systems.stat_calculator").calculate(survivor)
  assert(survivor.survival.health==restored.max_health and survivor.survival.mind==restored.max_mind and survivor.survival.stress==stress)
  assert(history.expedition.stamina==restored.max_stamina)
  -- Extraction is transactional, does not complete objectives, and cannot
  -- silently discard pending loot or grant the same rewards twice.
  local extracted=profile()
  assert(expedition.start(extracted,"hero",1,{ration=2}))
  local ex=extracted.expedition
  ex.objective="recover_relics";ex.relics=2;ex.gold=51;ex.xp=25
  ex.cargo={tomb_blade=1};ex.pending_loot="ancient_coin"
  local before_xp=extracted.company.roster[1].experience
  local success,reason=expedition.retreat(extracted)
  assert(not success and reason=="error.resolve_pending_loot")
  assert(expedition.leave_loot(extracted))
  save.save=function() return false end
  assert(not expedition.retreat(extracted))
  assert(extracted.company.gold==100 and extracted.expedition.state=="explore" and extracted.company.roster[1].busy)
  save.save=function() return true end
  assert(expedition.retreat(extracted))
  assert(extracted.expedition.state=="retreat" and extracted.expedition.reward_gold==25 and extracted.expedition.reward_xp==25)
  assert(extracted.company.gold==125 and extracted.company.inventory.ration==20)
  assert(extracted.company.inventory.tomb_blade==1 and #extracted.company.equipment_instances.tomb_blade==1)
  assert(extracted.company.roster[1].experience==before_xp+25 and extracted.company.roster[1].alive)
  assert(not extracted.company.roster[1].busy and extracted.statistics.expeditions_retreated==1)
  assert(not extracted.statistics.expeditions_completed and not extracted.statistics.characters_lost)
  assert(not expedition.retreat(extracted) and not expedition.advance(extracted))
  assert(expedition.close(extracted) and not extracted.expedition)
  assert(not expedition.close(extracted) and extracted.company.gold==125)

  local fleeing=combat()
  local fleeing_hero=fleeing.company.roster[1]
  local prior_health=fleeing_hero.survival.health
  assert(not expedition.retreat(fleeing) and fleeing.expedition.enemy.turn==0)
  fleeing.expedition.stamina=40;fleeing.rng_state=120000
  assert(expedition.retreat(fleeing))
  assert(fleeing.expedition.state=="combat" and fleeing.expedition.enemy.turn==1)
  assert(fleeing.expedition.combat_log.skill=="flee")
  assert(fleeing.company.roster[1].survival.health<=prior_health)
  fleeing.expedition.stamina=40;fleeing.rng_state=1
  save.save=function()return false end
  assert(not expedition.retreat(fleeing) and fleeing.expedition.state=="combat" and fleeing.rng_state==1)
  save.save=function()return true end
  assert(expedition.retreat(fleeing))
  assert(fleeing.expedition.state=="retreat" and not fleeing.expedition.enemy)
  assert(fleeing.statistics.expeditions_retreated==1 and not fleeing.statistics.enemies_killed)
  assert(fleeing.company.roster[1].alive and expedition.close(fleeing))
  -- Shared UI/simulation gate blocks unaffordable actions without a save or RNG change,
  -- and legacy cooldown data no longer blocks a normal stamina action.
  local gate=combat()
  local gh=gate.company.roster[1]
  local allowed,why=expedition.action_status(gh,gate.expedition,"slash")
  assert(not allowed and why=="error.not_enough_stamina")
  local seed=gate.rng_state
  assert(not expedition.attack(gate,"torso","slash") and gate.rng_state==seed)
  gate.expedition.stamina=40;gate.expedition.cooldowns={slash=5}
  assert(expedition.action_status(gh,gate.expedition,"slash"))
  assert(expedition.cooldown(gate.expedition,"slash")==0)
  gh.body_parts.left_arm.missing=true;gh.body_parts.right_arm.missing=true
  allowed,why=expedition.action_status(gh,gate.expedition,"slash")
  assert(not allowed and why=="error.missing_arms")
  assert(not expedition.attack(gate,"torso","slash") and gate.expedition.enemy.turn==0)
  gate.expedition.supplies={bandage=1}
  assert(not expedition.action_status(gh,gate.expedition,"supply:bandage"))
  assert(not expedition.action_status(gh,gate.expedition,"guard"))
  gh.body_parts.right_arm.missing=false
  gh.skills={"slash","cleave","shield_bash","evade"}
  assert(not expedition.action_status(gh,gate.expedition,"cleave"))
  assert(not expedition.action_status(gh,gate.expedition,"shield_bash"))
  assert(expedition.action_status(gh,gate.expedition,"supply:bandage"))
  gh.body_parts.left_leg.missing=true;gh.body_parts.right_leg.missing=true
  assert(not expedition.action_status(gh,gate.expedition,"evade"))
  gh.body_parts.left_leg.missing=false;gh.body_parts.right_leg.missing=false
  assert(expedition.action_status(gh,gate.expedition,"evade"))
  gh.skills={"slash","arcane_bolt"};gh.survival.mind=2
  allowed,why=expedition.action_status(gh,gate.expedition,"arcane_bolt")
  assert(not allowed and why=="error.not_enough_mind")
  assert(expedition.attack(gate,"torso","slash") and not next(gate.expedition.cooldowns))
  -- Refusal consumes a turn but does not grant the catch-breath bonus.
  local q=combat();local hero=q.company.roster[1]
  hero.survival.mind=0;hero.mind_broken=true;q.rng_state=1
  q.expedition.stamina=40
  assert(expedition.attack(q,"torso","slash"))
  hero=q.company.roster[1]
  assert(q.expedition.refused_action and q.expedition.combat_log.skill=="hesitate")
  assert(q.expedition.enemy.turn==1 and q.expedition.enemy.health==1000)
  assert(q.expedition.stamina==math.min(stats.calculate(hero).max_stamina,40+stats.calculate(hero).stamina_recovery))
  -- Spending the last Mind on a valid skill executes it; it is not a refusal.
  q=combat();hero=q.company.roster[1];hero.skills={"arcane_bolt"};hero.survival.mind=3
  q.rng_state=10000;q.expedition.stamina=40
  assert(expedition.attack(q,"torso","arcane_bolt"))
  assert(not q.expedition.refused_action and q.expedition.combat_log.skill=="arcane_bolt")
  assert(q.company.roster[1].survival.mind==0 and q.company.roster[1].mind_broken)
  -- Medical supplies consume one turn and cannot be used when unavailable.
  q=combat();hero=q.company.roster[1];hero.injuries={"bleeding"};q.expedition.supplies={bandage=1}
  assert(expedition.use_supply(q,"bandage"))
  assert(q.expedition.enemy.turn==1 and q.expedition.supplies.bandage==0)
  assert(#q.company.roster[1].injuries==0)
  local turn=q.expedition.enemy.turn
  assert(not expedition.use_supply(q,"bandage") and q.expedition.enemy.turn==turn)
  assert(not expedition.use_supply(q,"ration") and q.expedition.enemy.turn==turn)
  q.expedition.state="explore";q.expedition.status_damage={{id="bleeding",hp=1,mind=0}}
  q.expedition.supplies.bandage=1;q.company.roster[1].injuries={"bleeding"}
  assert(expedition.use_supply(q,"bandage") and not q.expedition.status_damage)
 end)
 save.save=original
 assert(ok,err)
 print("Expedition transaction tests passed")
end
return M

