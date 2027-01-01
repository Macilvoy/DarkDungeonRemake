-- Encounter-local effects. Durations count completed turns of the affected
-- actor, not rounds or wall-clock time. Reapplication refreshes, never stacks.
local M={}
local definitions={focused={accuracy=.20},shaken={accuracy=-.15},weakened={power=.80},braced={damage_taken=.70}}
function M.active(actor,id)
 return actor and actor.effects and (actor.effects[id] or 0)>0 or false
end
function M.apply(actor,id,turns)
 assert(definitions[id] and turns>0)
 actor.effects=actor.effects or {}
 actor.effects[id]=math.max(actor.effects[id] or 0,turns)
end
function M.advance(actor)
 for id,turns in pairs(actor.effects or {}) do
  actor.effects[id]=turns>1 and turns-1 or nil
 end
end
function M.accuracy(actor)
 local value=0
 for id,def in pairs(definitions) do if M.active(actor,id) then value=value+(def.accuracy or 0) end end
 return value
end
function M.power(actor) return M.active(actor,"weakened") and definitions.weakened.power or 1 end
function M.damage_taken(actor) return M.active(actor,"braced") and definitions.braced.damage_taken or 1 end
function M.list(actor)
 local out={}
 for _,id in ipairs({"focused","shaken","weakened","braced"}) do
  if M.active(actor,id) then out[#out+1]={id=id,turns=actor.effects[id]} end
 end
 return out
end
return M
