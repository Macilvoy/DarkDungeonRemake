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
  local p=profile()
  assert(not expedition.start(p,"hero",1,{ration=17}))
  assert(not p.expedition and p.company.inventory.ration==20)
  assert(expedition.start(p,"hero",1,{ration=16}))
  assert(expedition.load(p.expedition)==16)
  p.expedition.pending_loot="tomb_blade"
  assert(not expedition.take_loot(p))
  assert(expedition.discard(p,"ration","supplies"))
  assert(expedition.take_loot(p))
  assert(expedition.load(p.expedition)==16)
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
 end)
 save.save=original
 assert(ok,err)
 print("Expedition transaction tests passed")
end
return M
