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
  assert(expedition.advance(p))
  assert(p.expedition.state=="victory")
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
  assert(expedition.advance(p))
  assert(p.expedition.state=="death")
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
  gh.body_parts.right_arm.missing=false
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
  assert(q.expedition.stamina==math.min(stats.calculate(hero).max_stamina,40+stats.calculate(hero).stamina_recovery*2))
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

