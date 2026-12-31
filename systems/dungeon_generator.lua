local M={}
function M.generate(rng)
 local nodes={}
 local function add(kind)
  local id="room_"..(#nodes+1)
  nodes[#nodes+1]={id=id,kind=kind}
  return nodes[#nodes]
 end
 local function event()
  local kinds={"combat","combat","chest","trap","shrine","empty"}
  return kinds[rng.integer(1,#kinds)]
 end
 local entrance=add("empty")
 local current=entrance
 for section=1,3 do
  local junction=add("junction")
  current.next=junction.id
  local left=add(event())
  local right=add(event())
  junction.left=left.id;junction.right=right.id
  local left_end=add(event())
  local right_end=add(event())
  left.next=left_end.id;right.next=right_end.id
  local merge=add(event())
  left_end.next=merge.id;right_end.next=merge.id
  current=merge
 end
 local exit=add("exit")
 current.next=exit.id
 local by_id={}
 for _,node in ipairs(nodes) do by_id[node.id]=node end
 return {nodes=by_id,entrance=entrance.id,exit=exit.id}
end
return M
