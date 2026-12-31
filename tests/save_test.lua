local M={}
function M.run()
 local save=require("services.save_service")
 local original=sys
 local files={}
 local fail
 local function copy(v)
  if type(v)~="table" then return v end
  local t={} for k,x in pairs(v) do t[k]=copy(x) end return t
 end
 local ok,err=pcall(function()
  sys={
   get_save_file=function(_,name) return name end,
   load=function(name) return copy(files[name] or {}) end,
   save=function(name,p) if fail==name then return false end files[name]=copy(p);return true end
  }
  local p={version=1,rng_state=12345,statistics={},company={gold=100,roster={},inventory={}}}
  local loaded,why=save.load()
  assert(not loaded and why=="not_found")
  assert(save.save(p))
  p.company.gold=200
  assert(save.save(p))
  assert(save.load().company.gold==200)
  assert(files.profile_backup.company.gold==100)
  fail="profile_backup"
  p.company.gold=300
  assert(not save.save(p))
  assert(save.load().company.gold==200)
  fail=nil
  files.profile={broken=true,version=1}
  assert(save.load().company.gold==100)
  assert(save.save(p))
  assert(save.load().company.gold==300)
  files.profile.version=2
  assert(not save.load())
  assert(not save.save(p))
  assert(files.profile.version==2)
  files.profile={version=1}
  files.profile_backup={version=1}
  assert(not save.load())
 end)
 sys=original
 assert(ok,err)
 print("Save recovery tests passed")
end
return M
