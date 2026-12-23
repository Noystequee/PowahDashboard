local root=""
local f=io.open("powah.lua","rb")
if f then f:close() else root="powah_project/" end
local files,manifest={}, {version="1.0.0",files={}}
for _,name in ipairs({"install.lua","powah.lua"}) do
  local h=assert(io.open(root..name,"rb"));local s=h:read("*a");h:close()
  assert(load(s,"@"..name));files[name]=s
  local a,b=1,0
  for i=1,#s do a=(a+s:byte(i))%65521;b=(b+a)%65521 end
  manifest.files[name]={size=#s,adler32=a+b*65536}
end
for _,mode in ipairs({"fresh","update","corrupt","write-fail"}) do
  local installed={}
  if mode~="fresh" then installed["/powah"]="old powah";installed["/powah-update"]="old update" end
  local env=setmetatable({},{__index=_G})
  env.os={epoch=function()return 123 end,getComputerID=function()return 2 end}
  env.print=function(...) end
  local launched=false
  env.shell={run=function(p) assert(p=="/powah");launched=true;return true end}
  env.textutils={unserializeJSON=function(s)assert(s=="manifest");return manifest end}
  env.http={get=function(url)
    assert(url:find("?fresh=",1,true))
    local name=url:match("/main/([^?]+)")
    local data=name=="manifest.json" and "manifest" or files[name]
    if mode=="corrupt" and name=="powah.lua" then data=data:sub(1,100) end
    return {readAll=function()return data end,close=function()end}
  end}
  env.fs={
    exists=function(p)return installed[p]~=nil end,
    isDir=function(p)return false end,
    copy=function(a,b)assert(installed[a]);installed[b]=installed[a] end,
    delete=function(p)installed[p]=nil end,
    open=function(p,m)
      if m=="r" then return {readAll=function()return installed[p]end,close=function()end} end
      if mode=="write-fail" and p=="/powah-update" then return nil end
      return {write=function(s)installed[p]=s end,close=function()end}
    end
  }
  assert(load(files["install.lua"],"@install","t",env))()
  if mode=="corrupt" or mode=="write-fail" then
    assert(not launched and installed["/powah"]=="old powah" and installed["/powah-update"]=="old update",mode)
  else
    assert(launched and installed["/powah"]==files["powah.lua"] and installed["/powah-update"]==files["install.lua"],mode)
    if mode=="update" then assert(installed["/powah.bak"]=="old powah" and installed["/powah-update.bak"]=="old update") end
  end
  print("PASS install",mode)
end
