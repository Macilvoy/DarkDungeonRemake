local M={}
local equipment=require("systems.equipment_instances")
local function path(name) return sys.get_save_file("dark_dungeons",name) end
local function validate(p)
 if type(p)~="table" then return false,"Invalid save data" end
 if next(p)==nil then return false,"not_found" end
 if p.version~=1 then return false,"Unsupported save version" end
 if type(p.company)~="table" or type(p.company.roster)~="table" or type(p.rng_state)~="number" or type(p.statistics)~="table" then return false,"Invalid profile structure" end
 return true
end
local function read(name)
 local ok,p=pcall(function() return sys.load(path(name)) end)
 if not ok then return nil,tostring(p) end
 local valid,err=validate(p)
 if not valid then return nil,err end
 return p
end
local function write(name,p)
 local ok,result=pcall(function() return sys.save(path(name),p) end)
 if not ok then return false,tostring(result) end
 if not result then return false,"Save operation failed" end
 return true
end
function M.save(p)
 local valid,err=validate(p)
 if not valid then return false,err end
 local previous,why=read("profile")
 if why=="Unsupported save version" then return false,why end
 if previous then
  local ok,reason=write("profile_backup",previous)
  if not ok then return false,reason end
 end
 return write("profile",p)
end
function M.load()
 local p,err=read("profile")
 if not p then
  if err=="Unsupported save version" then return nil,err end
  local backup,why=read("profile_backup")
  if not backup then
   if err=="not_found" and why=="not_found" then return nil,"not_found" end
   return nil,"Profile recovery failed: "..tostring(err).."; "..tostring(why)
  end
  p=backup
 end
 local ok,why=pcall(equipment.ensure,p)
 if not ok then return nil,"Equipment migration failed: "..tostring(why) end
 return p
end
return M
