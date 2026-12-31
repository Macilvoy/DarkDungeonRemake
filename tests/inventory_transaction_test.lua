local M={}
function M.run()
 local save=require("services.save_service")
 local inventory=require("services.inventory_service")
 local original=save.save
 local ok,err=pcall(function()
  save.save=function() return true end
  local p={rng_state=12345,company={gold=1000,inventory={},roster={{id="hero",alive=true,equipment={}}}}}
  assert(inventory.buy(p,"iron_sword","Blacksmith"))
  assert(inventory.buy(p,"iron_sword","Blacksmith"))
  local list=inventory.list(p,"iron_sword")
  local first,second=list[1].uid,list[2].uid
  assert(first~=second)
  assert(inventory.equip(p,"hero","iron_sword",second))
  assert(p.company.roster[1].equipment_instances.weapon.uid==second)
  assert(inventory.upgrade(p,"hero","weapon"))
  assert(inventory.equip(p,"hero","iron_sword",first))
  assert(p.company.roster[1].equipment_instances.weapon.uid==first)
  assert(inventory.list(p,"iron_sword")[1].uid==second)
  assert(inventory.list(p,"iron_sword")[1].upgrade==1)
  assert(inventory.unequip(p,"hero","weapon"))
  local gold=p.company.gold
  local value=inventory.value("iron_sword",inventory.list(p,"iron_sword")[1])
  assert(inventory.sell(p,"iron_sword","Blacksmith",second))
  assert(p.company.gold==gold+math.floor(value/2))
  assert(inventory.count(p,"iron_sword")==1)
  gold=p.company.gold
  save.save=function() return false end
  assert(not inventory.buy(p,"iron_sword","Blacksmith"))
  assert(p.company.gold==gold and inventory.count(p,"iron_sword")==1)
  save.save=function() return true end
  assert(not inventory.sell(p,"iron_sword","Blacksmith","invalid"))
  assert(inventory.count(p,"iron_sword")==1)
 end)
 save.save=original
 assert(ok,err)
 print("Inventory transaction tests passed")
end
return M
