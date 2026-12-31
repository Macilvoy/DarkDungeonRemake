local M={}
M.ranks={"F","E","D","C","B","A","S"}
function M.generate(rng,rank,objective)
 rank=math.max(1,math.min(7,math.floor(tonumber(rank) or 1)))
 local nodes={}
 local function add(kind)
  local id="room_"..(#nodes+1)
  nodes[#nodes+1]={id=id,kind=kind}
  return nodes[#nodes]
 end
 local function event()
  local roll=rng.integer(1,100)
  local empty=78-(rank-1)*3
  if roll<=empty-20 then return "empty" end
  if roll<=empty then return ({"camp","merchant","stranger","cursed_object","locked_door"})[math.floor((roll-(empty-20)-1)/4)+1] end
  if roll<=empty+10+(rank-1)*2 then return "combat" end
  if roll<=empty+15+(rank-1)*2 then return "trap" end
  if roll<=95 then return "chest" end
  return "shrine"
 end
 local entrance=add("empty")
 local current=entrance
 local sections=2+rank
 for section=1,sections do
  for i=1,2 do local n=add(event());current.next=n.id;current=n end
  local junction=add("junction")
  current.next=junction.id
  local left=add(event())
  local right=add(event())
  junction.left=left.id;junction.right=right.id
  local left_end=add(event())
  local right_end=add(event())
  left.next=left_end.id;right.next=right_end.id
  local merge=add(objective=="recover_relics" and section<=2 and "relic" or event())
  left_end.next=merge.id;right_end.next=merge.id
  current=merge
 end
 if objective=="defeat_boss" then local boss=add("boss");current.next=boss.id;current=boss end
 local exit=add("exit")
 current.next=exit.id
 local by_id={}
 for _,node in ipairs(nodes) do by_id[node.id]=node end
 return {nodes=by_id,entrance=entrance.id,exit=exit.id,rank=rank,route_length=sections*6+1+(objective=="defeat_boss" and 1 or 0)}
end
return M
