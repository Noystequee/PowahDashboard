-- PowahDashboard | Noystequee | 1.0.0
-- CC:Tweaked / CraftOS 1.9. Lecture seule, detection automatique des cellules.
local VERSION="1.0.0"
local INTERVAL=1
local REFRESH_HISTORY=10
local args={...}
local preferred=args[1]
local pc=term.current()
local monitor,monitorName
local palettes={}
local page=1
local nextPageAt=0
local cells,errors={},{}
local total,capacity=0,0
local signature=nil
local samples={}
local rate=nil
local dirty=true
local saturated=false
local clock=function() return os.epoch("utc")/1000 end

local C={
  bg=colors.black,panel=colors.gray,muted=colors.lightGray,
  text=colors.white,accent=colors.cyan,good=colors.lime,
  warn=colors.orange,bad=colors.red,purple=colors.purple,track=colors.blue
}
local custom={
  [C.bg]=0x0B1220,[C.panel]=0x18263A,[C.muted]=0x8498B1,
  [C.text]=0xF0F6FF,[C.accent]=0x39D6E6,[C.good]=0x68E4A1,
  [C.warn]=0xFFBD6E,[C.bad]=0xFF7181,[C.purple]=0xA69CF6,[C.track]=0x24364D
}
local function style(t)
  if palettes[t] or not t.isColor() or not t.getPaletteColor or not t.setPaletteColor then return end
  local original={}
  for k,v in pairs(custom) do
    original[k]={t.getPaletteColor(k)}
    t.setPaletteColor(k,v)
  end
  palettes[t]=original
end
local function restore(t)
  if palettes[t] then
    for k,v in pairs(palettes[t]) do pcall(t.setPaletteColor,k,table.unpack(v)) end
    palettes[t]=nil
  end
end
local function names()
  local ok,list=pcall(peripheral.getNames)
  if not ok or type(list)~="table" then return {} end
  table.sort(list)
  return list
end
local function cellType(name)
  if name=="powah:energy_cell" or name:match("^powah:energy_cell_%d+$") then return true end
  local types={pcall(peripheral.getType,name)}
  if not types[1] then return false end
  for i=2,#types do
    local typ=types[i]
    if typ=="powah:energy_cell" or typ=="energyCell" or typ=="energy_cell" then return true end
  end
  return false
end
local function monitorType(name)
  local ok,typ=pcall(peripheral.getType,name)
  return ok and typ=="monitor"
end
local function findMonitor(list)
  local chosen
  if preferred then
    for _,name in ipairs(list) do
      if name==preferred and monitorType(name) then chosen=name;break end
    end
  else
    for _,name in ipairs(list) do
      if monitorType(name) then chosen=name;if name=="top" then break end end
    end
  end
  if chosen==monitorName and monitor then return end
  if monitor then restore(monitor) end
  monitor,monitorName=nil,nil
  if chosen then
    local ok,wrapped=pcall(peripheral.wrap,chosen)
    if ok and wrapped then
      monitor=wrapped;monitorName=chosen
      pcall(monitor.setTextScale,0.5)
      pcall(style,monitor)
    end
  end
end
local function finite(n)
  return type(n)=="number" and n==n and n>=0 and n<math.huge
end
local function getValue(name,method)
  local ok,v=pcall(peripheral.call,name,method)
  if ok and finite(v) then return v end
end
local function cellLabel(name)
  local n=name:match("_(%d+)$")
  return n and ("Cellule "..n) or name
end
local function scan(list)
  local nextCells,nextErrors={},{}
  local sum,max=0,0
  saturated=false
  for _,name in ipairs(list) do
    if cellType(name) then
      local methods={}
      local ok,result=pcall(peripheral.getMethods,name)
      if ok and type(result)=="table" then
        for _,method in ipairs(result) do methods[method]=true end
      end
      -- Advanced Peripherals peut fournir getMaxEnergy; CC:Tweaked getEnergyCapacity.
      local e=methods.getEnergy and getValue(name,"getEnergy")
      local c=methods.getMaxEnergy and getValue(name,"getMaxEnergy")
      if not c or c<=0 then c=methods.getEnergyCapacity and getValue(name,"getEnergyCapacity") end
      if e and c and c>0 then
        nextCells[#nextCells+1]={name=name,label=cellLabel(name),energy=e,capacity=c}
        sum=sum+e;max=max+c
        if c==2147483647 or e==2147483647 then saturated=true end
      else nextErrors[#nextErrors+1]=name end
    end
  end
  -- Trier les IDs numeriques sans placer 10 entre 1 et 2.
  table.sort(nextCells,function(a,b)
    local ai,bi=tonumber(a.name:match("_(%d+)$")),tonumber(b.name:match("_(%d+)$"))
    if ai and bi and ai~=bi then return ai<bi end
    return a.name<b.name
  end)
  local parts={}
  for _,cell in ipairs(nextCells) do parts[#parts+1]=cell.name..":"..tostring(cell.capacity) end
  local newSig=table.concat(parts,"|")
  local now=clock()
  -- Pas de faux pic d'energie si une cellule arrive, disparait ou change de capacite.
  if dirty or signature~=newSig or #nextErrors>0 or #nextCells==0 or saturated then
    samples={};rate=nil;signature=newSig;dirty=false
  end
  if #nextErrors==0 and #nextCells>0 and not saturated then
    samples[#samples+1]={time=now,energy=sum}
    while #samples>1 and now-samples[1].time>REFRESH_HISTORY do table.remove(samples,1) end
    if #samples>=2 and now>samples[1].time then
      rate=(sum-samples[1].energy)/(now-samples[1].time)
    else rate=nil end
  end
  cells,errors,total,capacity=nextCells,nextErrors,sum,max
end
local function compact(n)
  local sign=n<0 and "-" or ""
  n=math.abs(n)
  for _,unit in ipairs({{1e15,"P"},{1e12,"T"},{1e9,"G"},{1e6,"M"},{1e3,"k"}}) do
    if n>=unit[1] then
      local x=n/unit[1]
      local fmt=x>=100 and "%.0f" or x>=10 and "%.1f" or "%.2f"
      return sign..string.format(fmt,x)..unit[2]
    end
  end
  if n>0 and n<1 then return sign..string.format("%.2f",n) end
  return sign..string.format("%.0f",n)
end
local function percent(e,c) return c>0 and math.max(0,math.min(1,e/c)) or 0 end
local function pct(p) return string.format("%.1f%%",p*100) end
local function timeText(sec)
  if not finite(sec) then return "--" end
  if sec>=86400 then return ("%dj %dh"):format(math.floor(sec/86400),math.floor(sec%86400/3600)) end
  if sec>=3600 then return ("%dh %02dm"):format(math.floor(sec/3600),math.floor(sec%3600/60)) end
  if sec>=60 then return ("%dm %02ds"):format(math.floor(sec/60),math.floor(sec%60)) end
  return ("%ds"):format(math.floor(sec))
end
local function chargeColor(r)
  return r<0.15 and C.bad or r<0.4 and C.warn or C.good
end
local function render(t,primary)
  local w,h=t.getSize()
  if w<7 or h<4 then return end
  local colored=t.isColor()
  local bg,fg=C.bg,C.text
  local function line(x,y,width,value,color,back,align)
    if y<1 or y>h or x>w or width<=0 then return end
    x=math.max(1,x);width=math.min(width,w-x+1)
    value=tostring(value or "")
    if #value>width then value=width>=3 and value:sub(1,width-2)..".." or value:sub(1,width) end
    local pad=width-#value
    if align=="right" then value=string.rep(" ",pad)..value
    elseif align=="center" then local left=math.floor(pad/2);value=string.rep(" ",left)..value..string.rep(" ",pad-left)
    else value=value..string.rep(" ",pad) end
    t.setCursorPos(x,y)
    t.setBackgroundColor(colored and (back or bg) or colors.black)
    t.setTextColor(colored and (color or fg) or colors.white)
    t.write(value)
  end
  local function fill(y,x,n,ratio,color)
    if n<1 then return end
    local used=math.floor(n*ratio+0.5)
    if colored then
      line(x,y,used,"",color,color)
      line(x+used,y,n-used,"",C.track,C.track)
    else line(x,y,n,string.rep("#",used)..string.rep("-",n-used)) end
  end
  local function row(y,v,color,back,align) line(1,y,w,v,color,back,align) end
  local ratio=percent(total,capacity)
  t.setBackgroundColor(colored and C.bg or colors.black);t.setTextColor(colors.white);t.clear()
  local title=w>=30 and " POWAH / ENERGIE" or " POWAH"
  row(1,title,C.accent,C.panel)
  if w>=22 then line(w-#VERSION-1,1,#VERSION+2,VERSION,C.muted,C.panel,"right") end
  local count=#cells+#errors
  if #cells==0 then
    row(math.max(2,math.floor(h/2)-1),count>0 and "CELLULES INACCESSIBLES" or "AUCUNE CELLULE DETECTEE",C.warn,nil,"center")
    row(math.max(3,math.floor(h/2)),count>0 and "Verifier API et connexion" or "Activer les modems cables",C.muted,nil,"center")
    row(h," Detection automatique...",C.accent,C.panel)
    return
  end
  local current=compact(total).." FE";local maximum=compact(capacity).." FE"
  local rateText=rate and ((rate>0 and "+" or "")..compact(rate).." FE/s") or "-- FE/s"
  local rateColor=rate and (rate>0 and C.good or rate<0 and C.warn or C.muted) or C.muted
  local etaLabel,eta="ESTIMATION","--"
  if not saturated and #errors==0 then
    if ratio>=1 and (not rate or rate>=0) then etaLabel,eta="STOCKAGE","Plein"
    elseif rate and rate>0 then etaLabel,eta="PLEIN DANS",timeText((capacity-total)/rate)
    elseif rate and rate<0 then etaLabel,eta="VIDE DANS",timeText(total/-rate)
    elseif rate then etaLabel,eta="STOCKAGE","Stable" end
  end
  if h<11 or w<24 then
    row(2,current,C.text,nil,"center")
    if h>=5 then row(3,pct(ratio).." / "..maximum,chargeColor(ratio),nil,"center") end
    if h>=6 then fill(4,2,w-2,ratio,chargeColor(ratio)) end
    if h>=7 then row(5,rateText,rateColor,nil,"center") end
    if h>=8 then row(6,etaLabel.." "..eta,C.muted,nil,"center") end
    row(h,#cells.."/"..count.." cellules"..(#errors>0 and " !" or saturated and " API?" or " OK"),#errors>0 and C.warn or C.accent,C.panel,"center")
    return
  end
  local half=math.floor(w/2)
  row(3," ENERGIE STOCKEE",C.muted)
  line(2,4,math.max(1,w-10),current,C.text)
  line(math.max(1,w-8),4,8,pct(ratio),chargeColor(ratio),nil,"right")
  row(5," Capacite : "..maximum,C.muted)
  fill(6,2,w-2,ratio,chargeColor(ratio))
  line(2,8,half-2,"SOLDE NET",C.muted)
  line(half+1,8,w-half-1,etaLabel,C.muted)
  line(2,9,half-2,rateText,rateColor)
  line(half+1,9,w-half-1,eta,C.text)
  row(11," CELLULES / "..#cells.." CONNECTEES",C.accent,C.panel)
  if h>=14 then
    local available=math.max(1,h-13)
    local pages=math.max(1,math.ceil(#cells/available))
    local currentPage=math.min(page,pages)
    if primary and pages>1 and clock()>=nextPageAt then
      currentPage=page%pages+1;page=currentPage;nextPageAt=clock()+8
    end
    for i=1,available do
      local cell=cells[(currentPage-1)*available+i]
      if not cell then break end
      local y=11+i;local r=percent(cell.energy,cell.capacity)
      local back=i%2==1 and C.panel or C.bg
      row(y,"",C.text,back)
      local labelWidth=math.min(13,math.floor(w*0.32))
      line(2,y,labelWidth,cell.label,C.text,back)
      if w>=45 then
        local valueWidth=20
        local barW=w-labelWidth-valueWidth-4
        fill(y,labelWidth+3,barW,r,chargeColor(r))
        line(w-valueWidth,y,valueWidth,compact(cell.energy).."/"..compact(cell.capacity).." "..pct(r),C.text,back,"right")
      else
        local infoWidth=w-labelWidth-2
        line(labelWidth+2,y,infoWidth,compact(cell.energy).." / "..compact(cell.capacity).." "..pct(r),chargeColor(r),back,"right")
      end
    end
    if pages>1 then row(h-1," Page "..currentPage.."/"..pages.."  |  Toucher: suivante",C.muted,nil,"center") end
  end
  local footer
  if #errors>0 then footer=" PARTIEL : "..#errors.." cellule(s) inaccessible(s)"
  elseif saturated then footer=" ATTENTION : limite API possible"
  elseif rate then footer=" AUTO / "..#cells.." cellules / Actualise 1s"
  else footer=" AUTO / "..#cells.." cellules / Mesure en cours" end
  row(h,footer,(#errors>0 or saturated) and C.warn or C.accent,C.panel)
end

local function refresh()
  local list=names()
  findMonitor(list)
  scan(list)
  if monitor then
    local ok=pcall(render,monitor,true)
    if not ok then restore(monitor);monitor=nil;monitorName=nil end
  end
  pcall(render,pc,not monitor)
end
local function run()
  pcall(style,pc)
  refresh()
  nextPageAt=clock()+8
  local timer=os.startTimer(INTERVAL)
  while true do
    local event,a=os.pullEvent()
    if event=="timer" and a==timer then
      refresh();timer=os.startTimer(INTERVAL)
    elseif event=="peripheral" or event=="peripheral_detach" then
      if a and (cellType(a) or tostring(a):find("energy_cell",1,true)) then dirty=true end
      for _,cell in ipairs(cells) do if cell.name==a then dirty=true;break end end
      if a==monitorName and event=="peripheral_detach" then
        restore(monitor);monitor=nil;monitorName=nil
      end
      refresh()
    elseif event=="monitor_resize" or event=="term_resize" then
      refresh()
    elseif (event=="monitor_touch" and a==monitorName) or (event=="char" and a=="n") then
      page=page+1;nextPageAt=clock()+8
      -- Borner la page selon l'ecran actif.
      local t=monitor or pc
      local _,h=t.getSize();local available=math.max(1,h-13)
      if page>math.max(1,math.ceil(#cells/available)) then page=1 end
      refresh()
    end
  end
end
local ok,why=pcall(run)
if monitor then restore(monitor) end
restore(pc)
pc.setBackgroundColor(colors.black);pc.setTextColor(colors.white);pc.clear();pc.setCursorPos(1,1)
if not ok and tostring(why)~="Terminated" then print("Erreur Powah : "..tostring(why)) end
