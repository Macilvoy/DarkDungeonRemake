local M={}
M.max_level=30
local growth={
 knight={"strength","endurance","willpower","perception"},
 rogue={"agility","perception","luck","strength"},
 mage={"intelligence","willpower","perception","endurance"}
}
function M.required(level) return 100+50*(math.max(1,level)-1) end
function M.preview(c)
 local xp,level=c.experience,c.level
 while level<M.max_level and xp>=M.required(level) do xp=xp-M.required(level);level=level+1 end
 return level,xp
end
function M.realize(c)
 local target,xp=M.preview(c)
 local g=growth[c.class] or growth.knight
 for level=c.level+1,target do
  local primary=g[(level-2)%2+1]
  local secondary=g[3+math.floor((level-2)/2)%2]
  c.attributes[primary]=c.attributes[primary]+1
  if level%2==0 then c.attributes[secondary]=c.attributes[secondary]+1 end
 end
 c.level=target;c.experience=xp
end
function M.skill_requirement(index,current)
 if current==0 then return index==4 and 5 or index==3 and 3 or 1 end
 return current==1 and 4 or 8
end
return M
