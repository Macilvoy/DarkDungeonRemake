local M={}
function M.run()
 local save=require("services.save_service")
 local company=require("services.company_service")
 local recovery=require("services.recovery_service")
 local original=save.save
 local ok,err=pcall(function()
  save.save=function() return true end
  local p={rng_state=12345,next_character_id=1,statistics={},company={gold=0,roster={},inventory={}}}
  assert(company.initialize(p))
  local gold=p.company.gold
  assert(company.initialize(p) and p.company.gold==gold)
  local id=p.company.recruit_candidates[1].id
  assert(company.price(p)==0 and company.recruit(p,id))
  assert(p.company.gold==gold and p.company.selected_character_id==id)
  assert(not company.recruit(p,id))
  local second=p.company.recruit_candidates[1].id
  local price=company.price(p)
  assert(company.recruit(p,second))
  assert(p.company.gold==gold-price)
  p.company.gold=1000
  p.company.roster[1].injuries={"bleeding","poisoned"}
  p.company.roster[2].injuries={"bleeding"}
  assert(recovery.start(p,id,"Sanitarium",100,"bleeding"))
  local deadline=p.company.roster[1].recovery.ends_at
  assert(not recovery.start(p,second,"Sanitarium",100,"bleeding"))
  assert(not company.dismiss(p,id))
  assert(recovery.complete(p,deadline-1))
  assert(p.company.roster[1].busy)
  save.save=function() return false end
  assert(not recovery.complete(p,deadline))
  assert(p.company.roster[1].busy)
  save.save=function() return true end
  assert(recovery.complete(p,deadline))
  assert(not p.company.roster[1].busy)
  assert(#p.company.roster[1].injuries==1 and p.company.roster[1].injuries[1]=="poisoned")
  assert(recovery.start(p,second,"Sanitarium",deadline,"bleeding"))
  assert(not company.promote(p))
  p.statistics.expeditions_completed=3
  assert(company.promote(p) and p.company.rank_index==2)
 end)
 save.save=original
 assert(ok,err)
 print("Company and recovery tests passed")
end
return M
