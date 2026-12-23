-- PowahDashboard | Noystequee
-- Installation / mise a jour autonome. N'affecte aucun fichier de quarry.
local ROOT="https://raw.githubusercontent.com/Noystequee/PowahDashboard/main/"
local nonce=tostring(os.epoch("utc")).."_"..os.getComputerID()
local function receive(name,version)
  local url=ROOT..name.."?fresh="..nonce..(version and "&v="..version or "")
  local response,why,failed=http.get(url,{["Cache-Control"]="no-cache"})
  if not response then
    if failed then failed.close() end
    error("Telechargement impossible : "..name.." ("..tostring(why)..")",0)
  end
  local data=response.readAll();response.close()
  return data
end
local function checksum(s)
  local a,b=1,0
  for i=1,#s do a=(a+s:byte(i))%65521;b=(b+a)%65521 end
  return a+b*65536
end
local function backupName(path)
  local n=0;local candidate=path..".bak"
  while fs.exists(candidate) do n=n+1;candidate=path..".bak."..n end
  return candidate
end
local function write(path,s)
  local f=assert(fs.open(path,"w"));f.write(s);f.close()
  local r=assert(fs.open(path,"r"));local actual=r.readAll();r.close()
  assert(actual==s,"Ecriture incomplete : "..path)
end
local function install()
  assert(http and http.get,"API HTTP desactivee")
  print("POWAH / Installation")
  local manifest=textutils.unserializeJSON(receive("manifest.json"))
  assert(type(manifest)=="table" and type(manifest.version)=="string" and manifest.version:match("^%d+%.%d+%.%d+$") and type(manifest.files)=="table","Manifeste invalide")
  local items={{file="powah.lua",path="/powah"},{file="install.lua",path="/powah-update"}}
  for _,item in ipairs(items) do
    local entry=assert(manifest.files[item.file],"Fichier absent du manifeste")
    item.data=receive(item.file,manifest.version)
    assert(#item.data==entry.size and checksum(item.data)==entry.adler32,"Version incoherente : "..item.file)
    assert(load(item.data,"@"..item.file))
    if fs.exists(item.path) and fs.isDir(item.path) then error("Un dossier existe deja : "..item.path,0) end
  end
  local ok,why=pcall(function()
    for _,item in ipairs(items) do
      if fs.exists(item.path) then
        local backup=backupName(item.path);fs.copy(item.path,backup);item.backup=backup
      end
    end
    for _,item in ipairs(items) do item.touched=true;write(item.path,item.data) end
  end)
  if not ok then
    for _,item in ipairs(items) do
      if item.touched then
        pcall(function()
          if fs.exists(item.path) then fs.delete(item.path) end
          if item.backup then fs.copy(item.backup,item.path) end
        end)
      end
    end
    error("Installation interrompue : "..tostring(why),0)
  end
  print("Installe : "..manifest.version)
  print("Relancer : powah | Mettre a jour : powah-update")
  shell.run("/powah")
end
local ok,why=pcall(install)
if not ok and tostring(why)~="Terminated" then print("ERREUR : "..tostring(why)) end
