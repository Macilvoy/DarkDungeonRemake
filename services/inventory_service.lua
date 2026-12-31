local items=require("data.items")
local save=require("services.save_service")
local instances=require("systems.equipment_instances")
local M={}
local function copy(v)
 if type(v)~="table" then return v end
 local t={} for k,x in pairs(v) do t[k]=copy(x) end return t
end
local function transaction(p,fn)
 local d=copy(p)
 d.company.inventory=d.company.inventory or {}
 instances.ensure(d)
 local ok,err=fn(d.company,d)
 if not ok then return false,err end
 if not save.save(d) then return false,"error.save_failed" end
 for k in pairs(p) do p[k]=nil end
 for k,v in pairs(d) do p[k]=v end
 return true
end
function M.count(p,id) return (p.company.inventory or {})[id] or 0 end
local function stock_day(now) return math.floor((now or os.time())/86400) end
function M.stock(p,id,now)
 local item=items[id]
 if not item or not item.stock then return nil end
 local market=p.company.market_stock
 if not market or market.day<stock_day(now) then return item.stock end
 return market.remaining[id] or item.stock
end
function M.buy(p,id,shop,now)
 local item=items[id]
 if not item or item.loot or item.shop~=shop then return false,"error.item_unavailable" end
 return transaction(p,function(c,d)
  if c.gold<item.price then return false,"error.not_enough_gold" end
  if item.stock then
   local day=stock_day(now)
   local remaining=M.stock(d,id,now)
   if remaining<=0 then return false,"error.item_unavailable" end
   if not c.market_stock or c.market_stock.day<day then c.market_stock={day=day,remaining={}} end
   c.market_stock.remaining[id]=remaining-1
  end
  c.gold=c.gold-item.price
  c.inventory[id]=(c.inventory[id] or 0)+1
  if item.slot then instances.add(d,id) end
  return true
 end)
end
function M.list(p,id)
 local result={}
 local stored=(p.company.equipment_instances or {})[id] or {}
 for i=1,M.count(p,id) do result[i]=stored[i] or {template=id,rarity=1,upgrade=0,modifiers=items[id].modifiers} end
 return result
end
function M.value(id,v)
 return math.floor(items[id].price*({1,1.15,1.4,1.8,2.5})[(v and v.rarity) or 1]*(1+.2*((v and v.upgrade) or 0)))
end
local function index_of(list,uid)
 if not uid then return 1 end
 for i,v in ipairs(list or {}) do if v.uid==uid then return i end end
end
function M.sell(p,id,shop,uid)
 local item=items[id]
 if not item or item.shop~=shop then return false,"error.item_unavailable" end
 return transaction(p,function(c)
  if (c.inventory[id] or 0)<1 then return false,"error.item_unavailable" end
  local value=item.price
  if item.slot then
   local list=c.equipment_instances[id];local index=index_of(list,uid)
   if not index or not list[index] then return false,"error.item_unavailable" end
   value=M.value(id,table.remove(list,index))
  end
  c.inventory[id]=c.inventory[id]-1
  c.gold=c.gold+math.floor(value/2)
  return true
 end)
end
local function available(c,id)
 for _,v in ipairs(c.roster) do if v.id==id and v.alive and not v.busy and not v.recovery then return v end end
end
function M.equip(p,character_id,id,uid)
 local item=items[id]
 if not item or not item.slot then return false,"error.item_unavailable" end
 return transaction(p,function(c)
  local v=available(c,character_id)
  if not v then return false,"error.adventurer_unavailable" end
  if (c.inventory[id] or 0)<1 then return false,"error.item_unavailable" end
  local list=c.equipment_instances[id];local index=index_of(list,uid)
  if not index or not list[index] then return false,"error.item_unavailable" end
  v.equipment=v.equipment or {}
  local old=v.equipment[item.slot]
  if old then
   c.inventory[old]=(c.inventory[old] or 0)+1
   c.equipment_instances[old]=c.equipment_instances[old] or {}
   table.insert(c.equipment_instances[old],v.equipment_instances[item.slot])
  end
  c.inventory[id]=c.inventory[id]-1
  v.equipment[item.slot]=id
  v.equipment_instances[item.slot]=table.remove(c.equipment_instances[id],index)
  v.equipment_upgrades=v.equipment_upgrades or {};v.equipment_upgrades[item.slot]=v.equipment_instances[item.slot].upgrade
  return true
 end)
end
function M.unequip(p,character_id,slot)
 return transaction(p,function(c)
  local v=available(c,character_id)
  if not v then return false,"error.adventurer_unavailable" end
  local id=(v.equipment or {})[slot]
  if not id then return false,"error.item_unavailable" end
  c.inventory[id]=(c.inventory[id] or 0)+1
  c.equipment_instances[id]=c.equipment_instances[id] or {}
  table.insert(c.equipment_instances[id],v.equipment_instances[slot]);v.equipment_instances[slot]=nil
  v.equipment[slot]=nil
  if v.equipment_upgrades then v.equipment_upgrades[slot]=nil end
  return true
 end)
end
function M.upgrade(p,character_id,slot)
 return transaction(p,function(c)
  local v=available(c,character_id)
  if not v then return false,"error.adventurer_unavailable" end
  local id=(v.equipment or {})[slot]
  local item=items[id]
  if not item or item.shop~="Blacksmith" then return false,"error.item_unavailable" end
  v.equipment_upgrades=v.equipment_upgrades or {}
  local level=v.equipment_upgrades[slot] or 0
  if level>=3 then return false,"error.max_upgrade" end
  local price=math.ceil(item.price*(level+1)/2)
  if c.gold<price then return false,"error.not_enough_gold" end
  c.gold=c.gold-price
  v.equipment_upgrades[slot]=level+1
  v.equipment_instances[slot].upgrade=level+1
  return true
 end)
end
return M
