local M={}
function M.run()
 local progression=require("systems.progression")
 local equipment=require("systems.equipment_instances")
 local dungeon=require("systems.dungeon_generator")
 local random=require("systems.random")
 local c={class="knight",level=1,experience=250,attributes={strength=10,endurance=10,willpower=10,perception=10}}
 progression.realize(c)
 assert(c.level==3 and c.experience==0)
 assert(c.attributes.strength==11 and c.attributes.endurance==11 and c.attributes.willpower==11)
 local p={rng_state=12345,company={inventory={iron_sword=2},roster={}}}
 equipment.ensure(p)
 local list=p.company.equipment_instances.iron_sword
 assert(#list==2 and list[1].uid~=list[2].uid)
 local uid=list[1].uid
 equipment.ensure(p)
 assert(#list==2 and list[1].uid==uid)
 for rank=1,7 do
  for seed=1,100 do
   local layout=dungeon.generate(random.new(seed),rank,"defeat_boss")
   local id=layout.entrance
   local seen={}
   local boss=false
   while id do
    assert(not seen[id],"cycle in dungeon")
    seen[id]=true
    local node=assert(layout.nodes[id])
    if node.kind=="boss" then boss=true end
    if node.kind=="exit" then assert(boss);break end
    id=assert(node.next or node.left)
   end
  end
 end
 print("Progression, equipment migration and dungeon graph tests passed")
end
return M
