-- Presentation only: room state remains owned by expedition_service.
local M = {}
M.width = 1000
M.height = 1110
M.x = 540
M.y = 1050
M.step_duration = 0.32
function M.frame(expedition)
    if expedition.state == "combat" then return "crypt_combat" end
    return ((expedition.room or 0) % 2 == 0) and "crypt_corridor_01" or "crypt_corridor_02"
end
function M.visible(e)
 local light=e.torch or 100
 local depth=light==0 and 1 or math.ceil(light/25)+1
 local result={}
 local nodes=e.layout and e.layout.nodes or {}
 local current=nodes[e.node]
 local id=e.next_node or (current and current.next)
 for i=1,depth do
  local tile=nodes[id]
  if not tile then break end
  result[#result+1]={distance=i,kind=tile.kind,enemy_id=tile.enemy_id,id=id}
  if tile.kind=="junction" then break end
  id=tile.next
 end
 return result
end
-- Perspective projection in reference-screen coordinates.
function M.project(distance)
 local z=math.max(.35,distance)
 local scale=1/(1+z*.65)
 return {x=M.x,y=M.y-210*scale,width=M.width*scale,height=M.height*scale,scale=scale}
end
function M.layers(e)
 local result={}
 local light=e.torch or 100
 local depth=light==0 and 1 or math.ceil(light/25)+1
 local visible=M.visible(e)
 if e.layout then depth=math.min(depth,math.max(1,#visible)) end
 for d=depth,1,-1 do
  local p=M.project(d)
  p.distance=d
  p.brightness=(.025+.975*light/100)*(.72^(d-1))
  result[#result+1]=p
 end
 return result
end
return M
