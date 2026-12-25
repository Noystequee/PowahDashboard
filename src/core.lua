-- PowahDashboard | Noystequee | 2.0.0
-- CC:Tweaked / CraftOS 1.9. Lecture seule, detection automatique des cellules.
local VERSION="2.0.0"
local INTERVAL=1
local REFRESH_HISTORY=10
local TREND_SECONDS=90
local args={...}
local preferred=args[1]
local pc=term.current()
local monitor,monitorName
local palettes={}
local page=1
local pageCount=1
local nextPageAt=0
local cells,errors={},{}
local total,capacity=0,0
local signature=nil
local samples={}
local trend={}
local rate=nil
local dirty=true
local saturated=false
local clock=function() return os.epoch("utc")/1000 end

local C={
  bg=colors.black,panel=colors.gray,muted=colors.lightGray,
  text=colors.white,accent=colors.cyan,good=colors.lime,
  warn=colors.orange,bad=colors.red,purple=colors.purple,track=colors.blue,
  edge=colors.brown,subtle=colors.lightBlue,shadow=colors.magenta
}
local custom={
  [C.bg]=0x080F18,[C.panel]=0x101D2B,[C.muted]=0xA7BBCD,
  [C.text]=0xF0F7FE,[C.accent]=0x59DBF4,[C.good]=0x60F0B7,
  [C.warn]=0xFFBF65,[C.bad]=0xFF7385,[C.purple]=0xACA0F8,[C.track]=0x263D50,
  [C.edge]=0x23384A,[C.subtle]=0x1A2B3D,[C.shadow]=0x103B43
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
    samples={};trend={};rate=nil;signature=newSig;dirty=false
  end
  if #nextErrors==0 and #nextCells>0 and not saturated then
    samples[#samples+1]={time=now,energy=sum}
    while #samples>1 and now-samples[1].time>REFRESH_HISTORY do table.remove(samples,1) end
    if #samples>=2 and now>samples[1].time then
      rate=(sum-samples[1].energy)/(now-samples[1].time)
    else rate=nil end
  end
  if #nextErrors==0 and #nextCells>0 and not saturated then
    if #trend==0 or now-trend[#trend].time>=0.8 then
      trend[#trend+1]={time=now,ratio=math.max(0,math.min(1,sum/max))}
    end
    while #trend>1 and (now-trend[1].time>TREND_SECONDS or #trend>100) do table.remove(trend,1) end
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
-- Police pixel de 3 x 5 cellules. Les chiffres importants sont lisibles de loin.
local font={
 ["0"]={"111","101","101","101","111"},["1"]={"010","110","010","010","111"},
 ["2"]={"111","001","111","100","111"},["3"]={"111","001","111","001","111"},
 ["4"]={"101","101","111","001","001"},["5"]={"111","100","111","001","111"},
 ["6"]={"111","100","111","101","111"},["7"]={"111","001","010","010","010"},
 ["8"]={"111","101","111","101","111"},["9"]={"111","101","111","001","111"},
 ["."]={"0","0","0","0","1"},["-"]={"000","000","111","000","000"},
 ["+"]={"000","010","111","010","000"},
 ["K"]={"101","101","110","101","101"},["M"]={"10001","11011","10101","10001","10001"},
 ["G"]={"111","100","101","101","111"},["T"]={"111","010","010","010","010"},
 ["P"]={"111","101","111","100","100"},["%"]={"1001","0010","0110","0100","1001"}
}
local hex="0123456789abcdef"
local function blitCode(c)
  local i=0
  while c>1 do c=c/2;i=i+1 end
  return hex:sub(i+1,i+1)
end
local function renderLegacy(t,primary)
  local w,h=t.getSize()
  if w<7 or h<4 then return end
  local colored=t.isColor()
  local buff={}
  local fg,bg=blitCode(colors.white),blitCode(colors.black)
  for y=1,h do
    buff[y]={text={},fore={},back={}}
    for x=1,w do buff[y].text[x]=" ";buff[y].fore[x]=fg;buff[y].back[x]=bg end
  end
  local function line(x,y,width,value,color,back,align)
    x,y,width=math.floor(x),math.floor(y),math.floor(width)
    if y<1 or y>h or x>w or x<1 or width<=0 then return end
    width=math.min(width,w-x+1)
    value=tostring(value or "")
    if #value>width then value=width>=3 and value:sub(1,width-2)..".." or value:sub(1,width) end
    local pad=width-#value
    if align=="right" then value=string.rep(" ",pad)..value
    elseif align=="center" then local l=math.floor(pad/2);value=string.rep(" ",l)..value..string.rep(" ",pad-l)
    else value=value..string.rep(" ",pad) end
    local fc=colored and blitCode(color or C.text) or fg
    local bc=colored and blitCode(back or C.bg) or bg
    local r=buff[y]
    for j=0,width-1 do r.text[x+j]=value:sub(j+1,j+1);r.fore[x+j]=fc;r.back[x+j]=bc end
  end
  local function rect(x,y,cw,ch,back)
    for yy=y,y+ch-1 do line(x,yy,cw,"",C.text,back) end
  end
  local function row(y,v,color,back,align) line(1,y,w,v,color,back,align) end
  local function bar(x,y,cw,ch,ratio,color,back)
    if cw<1 or ch<1 then return end
    local used=math.floor(cw*ratio+0.5)
    for yy=y,y+ch-1 do
      if colored then
        line(x,yy,used,"",color,color)
        line(x+used,yy,cw-used,"",back or C.track,back or C.track)
      else line(x,yy,cw,string.rep("#",used)..string.rep("-",cw-used)) end
    end
  end
  local function fontWidth(value,scale)
    local n=0
    for i=1,#value do local g=font[value:sub(i,i):upper()];if not g then return math.huge end;n=n+(#g[1]+1)*scale end
    return n-scale
  end
  local function big(x,y,cw,value,color,back)
    if not colored then return false end
    local scale=fontWidth(value,2)<=cw and cw>=32 and 2 or 1
    if fontWidth(value,scale)>cw then return false end
    local start=x
    for i=1,#value do
      local g=font[value:sub(i,i):upper()]
      for yy=1,5 do
        for xx=1,#g[yy] do
          if g[yy]:sub(xx,xx)=="1" then line(start+(xx-1)*scale,y+yy-1,scale,"",color,color) end
        end
      end
      start=start+(#g[1]+1)*scale
    end
    return true
  end
  local function flush()
    if t.blit then
      for y=1,h do local r=buff[y];t.setCursorPos(1,y);t.blit(table.concat(r.text),table.concat(r.fore),table.concat(r.back)) end
    else
      -- Compatibilite avec les terminaux n'offrant pas blit.
      for y=1,h do
        local r=buff[y];local x=1
        while x<=w do
          local j=x
          while j<w and r.fore[j+1]==r.fore[x] and r.back[j+1]==r.back[x] do j=j+1 end
          t.setCursorPos(x,y)
          t.setTextColor(2^(tonumber(r.fore[x],16)));t.setBackgroundColor(2^(tonumber(r.back[x],16)))
          t.write(table.concat(r.text,"",x,j));x=j+1
        end
      end
    end
  end
  local count=#cells+#errors
  local ratio=percent(total,capacity)
  local status=#errors>0 and "PARTIEL" or saturated and "LIMITE API" or #cells>0 and "EN LIGNE" or "HORS LIGNE"
  local statusColor=#errors>0 and C.warn or saturated and C.warn or #cells>0 and C.good or C.bad
  row(1," POWAH  /  ENERGIE",C.accent,C.panel)
  if w>=46 then
    line(w-#VERSION-1,1,#VERSION+2,VERSION,C.muted,C.panel,"right")
    local info=#cells.."/"..count.."  "..status
    line(w-#VERSION-#info-4,1,#info+1,info,statusColor,C.panel,"right")
  elseif w>=23 then line(w-#VERSION-1,1,#VERSION+2,VERSION,C.muted,C.panel,"right") end
  if #cells==0 then
    row(math.max(2,math.floor(h/2)-1),count>0 and "CELLULES INACCESSIBLES" or "AUCUNE CELLULE DETECTEE",C.warn,C.bg,"center")
    row(math.max(3,math.floor(h/2)),count>0 and "Verifier API et connexion" or "Activer les modems cables",C.muted,C.bg,"center")
    row(h," Detection automatique...",C.accent,C.panel)
    if primary then pageCount=1;page=1 end
    flush();return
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
  local footer
  if #errors>0 then footer=" PARTIEL : "..#errors.." cellule(s) inaccessible(s)"
  elseif saturated then footer=" ATTENTION : limite API possible"
  elseif rate then footer=" AUTO / "..#cells.." cellules / Actualise 1s"
  else footer=" AUTO / "..#cells.." cellules / Mesure en cours" end
  local footerColor=(#errors>0 or saturated) and C.warn or C.accent
  local function pages(available)
    local n=math.max(1,math.ceil(#cells/math.max(1,available)))
    if primary then
      pageCount=n
      if page>n then page=1 end
      if n>1 and clock()>=nextPageAt then page=page%n+1;nextPageAt=clock()+10 end
    end
    return (page-1)%n+1,n
  end
  if h<17 or w<43 then
    row(3,current,C.text,C.bg,"center")
    row(4,pct(ratio).." / "..maximum,chargeColor(ratio),C.bg,"center")
    if h>=6 then bar(2,5,w-2,1,ratio,chargeColor(ratio)) end
    if h>=7 then row(6,rateText,rateColor,C.bg,"center") end
    if h>=9 then row(7,etaLabel.." "..eta,C.muted,C.bg,"center") end
    if h>=12 then
      row(9," CELLULES  /  "..#cells,C.accent,C.panel)
      local avail=h-10;local pg,pgs=pages(avail)
      for i=1,avail do
        local cell=cells[(pg-1)*avail+i]
        if cell then
          local back=i%2==1 and C.panel or C.bg
          row(9+i,"",C.text,back)
          line(2,9+i,math.floor(w/2)-1,cell.label,C.text,back)
          line(math.floor(w/2)+1,9+i,w-math.floor(w/2),pct(percent(cell.energy,cell.capacity)),chargeColor(percent(cell.energy,cell.capacity)),back,"right")
        end
      end
    elseif primary then pageCount=1 end
    row(h,h<10 and (#cells.."/"..count.." cellules"..(#errors>0 and " !" or saturated and " API?" or " OK")) or footer,footerColor,C.panel,h<10 and "center" or nil)
    flush();return
  end

  -- Vue principale : une grande reserve, deux cartes KPI et une grille de batteries.
  local margin=2;local W=w-2*margin+2
  local left=math.floor((W-1)*0.58)
  local right=W-left-1
  local x1=margin;local x2=x1+left+1
  local heroY=3
  local heroH=h>=32 and 12 or h>=24 and 10 or 7
  rect(x1,heroY,left,heroH,C.panel)
  line(x1+1,heroY+1,left-2,"ENERGIE STOCKEE",C.accent,C.panel)
  local heroBottom=heroY+heroH-1
  local reserveColor=chargeColor(ratio)
  if heroH>=11 then
    local num=compact(total)
    local artY=heroY+2
    if not big(x1+2,artY,left-4,num,C.text,C.panel) then
      line(x1+2,artY+1,left-4,current,C.text,C.panel)
    end
    line(x1+1,heroBottom-3,left-2,current.." / "..maximum,C.muted,C.panel)
    line(x1+1,heroBottom-2,left-10,"CHARGE",C.muted,C.panel)
    line(x1+left-9,heroBottom-2,8,pct(ratio),reserveColor,C.panel,"right")
    bar(x1+1,heroBottom-1,left-2,2,ratio,reserveColor)
  else
    line(x1+1,heroY+2,left-2,current,C.text,C.panel)
    line(x1+1,heroY+3,left-2,"sur "..maximum,C.muted,C.panel)
    line(x1+1,heroBottom-2,left-2,pct(ratio),reserveColor,C.panel,"right")
    bar(x1+1,heroBottom-1,left-2,2,ratio,reserveColor)
  end

  local aH=math.floor((heroH-1)/2)
  local bY=heroY+aH+1;local bH=heroH-aH-1
  rect(x2,heroY,right,aH,C.panel)
  line(x2+1,heroY,right-2,"SOLDE NET",C.muted,C.panel)
  line(x2+1,heroY+math.max(1,math.floor(aH/2)),right-2,rateText,rateColor,C.panel)
  if aH>=5 then line(x2+1,heroY+aH-1,right-2,rate and (rate>0 and "Recharge" or rate<0 and "Decharge" or "Stable") or "Mesure en cours",C.muted,C.panel) end
  rect(x2,bY,right,bH,C.panel)
  line(x2+1,bY,right-2,etaLabel,C.muted,C.panel)
  line(x2+1,bY+math.max(1,math.floor(bH/2)),right-2,eta,C.text,C.panel)
  if bH>=5 then line(x2+1,bY+bH-1,right-2,"Estimation au rythme actuel",C.muted,C.panel) end
  local after=heroBottom+2

  -- Historique reel du taux de charge, echelle locale explicite.
  -- Sur petit ecran, garder la priorite aux cellules.
  local cols=w>=88 and 4 or w>=64 and 3 or 2
  local graphH=h>=36 and 8 or h>=29 and 6 or 0
  local requiredRows=math.ceil(#cells/cols)
  local availableWithoutGraph=h-after-2
  if requiredRows<=3 and availableWithoutGraph>=requiredRows*5-1 then
    graphH=math.min(graphH,availableWithoutGraph-(requiredRows*5-1)-1)
  end
  if graphH<5 then graphH=0 end
  if graphH>0 then
    rect(x1,after,W,graphH,C.panel)
    line(x1+1,after,W-2,"HISTORIQUE   /   90 s",C.accent,C.panel)
    local gx=x1+9;local gw=W-11
    local gy=after+2;local gh=graphH-3
    if #trend<2 then
      line(gx,gy+math.floor(gh/2),gw,"Collecte des donnees...",C.muted,C.panel,"center")
    else
      local low,high=1,0
      for _,sample in ipairs(trend) do low=math.min(low,sample.ratio);high=math.max(high,sample.ratio) end
      local lo=math.max(0,math.floor((low-0.01)*20)/20)
      local hi=math.min(1,math.ceil((high+0.01)*20)/20)
      if hi-lo<0.05 then if hi>=1 then lo=math.max(0,hi-0.05) else hi=math.min(1,lo+0.05) end end
      line(x1+1,gy,7,pct(hi),C.muted,C.panel,"right")
      line(x1+1,gy+gh-1,7,pct(lo),C.muted,C.panel,"right")
      for j=0,gh-1 do line(gx,gy+j,gw,"",C.text,(j==0 or j==gh-1) and C.track or C.subtle) end
      local lastTime=trend[#trend].time
      local points={}
      for _,s in ipairs(trend) do
        local col=math.floor((1-math.min(1,math.max(0,(lastTime-s.time)/TREND_SECONDS)))*(gw-1)+0.5)
        points[col]=math.max(0,math.min(gh-1,math.floor((hi-s.ratio)/(hi-lo)*(gh-1)+0.5)))
      end
      local prevX,prevY
      for j=0,gw-1 do
        if points[j]~=nil then
          local py=points[j]
          if prevX then
            for xx=prevX,j do
              local yy=j==prevX and py or math.floor(prevY+(py-prevY)*(xx-prevX)/(j-prevX)+0.5)
              line(gx+xx,gy+yy,1,"",C.accent,C.accent)
            end
          else line(gx+j,gy+py,1,"",C.accent,C.accent) end
          prevX,prevY=j,py
        end
      end
      line(gx,after+graphH-1,gw,"-90 s",C.muted,C.panel)
      line(gx+gw-10,after+graphH-1,10,"Maintenant",C.muted,C.panel,"right")
    end
    after=after+graphH+1
  end

  local gridY=after+1
  local gridH=h-gridY-1
  local maxRows=math.max(1,math.floor((gridH+1)/5))
  local wanted=math.ceil(#cells/cols)
  local nr=math.min(maxRows,wanted)
  local cardH=math.max(3,math.floor((gridH-(nr-1))/nr))
  local pg,pgs=pages(cols*nr)
  line(x1,after,W,"CELLULES   /   "..#cells.." CONNECTEES",C.accent,C.bg)
  if pgs>1 then
    local paging="Page "..pg.."/"..pgs.."  N / Toucher"
    line(x1+W-math.min(#paging,W),after,math.min(#paging,W),paging,C.muted,C.bg,"right")
  end
  local base=math.floor((W-cols+1)/cols)
  local extra=(W-cols+1)%cols
  for index=1,cols*nr do
    local cell=cells[(pg-1)*cols*nr+index]
    if not cell then break end
    local col=(index-1)%cols;local rr=math.floor((index-1)/cols)
    local cw=base+(col<extra and 1 or 0)
    local x=x1+col*(base+1)+math.min(col,extra)
    local y=gridY+rr*(cardH+1)
    local r=percent(cell.energy,cell.capacity);local cc=chargeColor(r)
    rect(x,y,cw,cardH,C.panel)
    line(x,y,1,"",cc,cc)
    line(x+2,y,cw-3,cell.label,C.text,C.panel)
    if cardH>=5 then
      line(x+1,y+1,cw-2,compact(cell.energy).." / "..compact(cell.capacity).." FE",C.muted,C.panel)
      line(x+1,y+2,cw-2,pct(r),cc,C.panel,"right")
      bar(x+1,y+cardH-2,cw-2,2,r,cc)
    else
      line(x+1,y+1,cw-2,pct(r).."  "..compact(cell.energy).."/"..compact(cell.capacity),cc,C.panel)
      bar(x+1,y+cardH-1,cw-2,1,r,cc)
    end
  end
  row(h,footer,footerColor,C.panel)
  flush()
end

local function render(t,primary)
  local w,h=t.getSize()
  if t.isColor() and t.blit and w>=64 and h>=26 then
    local ratio=percent(total,capacity)
    local rateText=rate and ((rate>0 and "+" or "")..compact(rate).." FE/s") or "-- FE/s"
    local rateColor=rate and (rate>0 and C.good or rate<0 and C.warn or C.muted) or C.muted
    local etaLabel,eta="ESTIMATION","--"
    if not saturated and #errors==0 then
      if ratio>=1 and (not rate or rate>=0) then etaLabel,eta="STOCKAGE","Plein"
      elseif rate and rate>0 then etaLabel,eta="PLEIN DANS",timeText((capacity-total)/rate)
      elseif rate and rate<0 then etaLabel,eta="VIDE DANS",timeText(total/-rate)
      elseif rate then etaLabel,eta="STOCKAGE","Stable" end
    end
    local function pages(available,count)
      local n=math.max(1,math.ceil((count or #cells)/math.max(1,available)))
      if primary then
        pageCount=n
        if page>n then page=1 end
        if n>1 and clock()>=nextPageAt then page=page%n+1;nextPageAt=clock()+10 end
      end
      return (page-1)%n+1,n
    end
    local ok,err=pcall(Dashboard.render,t,{
      C=C,cells=cells,errors=errors,total=total,capacity=capacity,ratio=ratio,trend=trend,
      rateText=rateText,rateColor=rateColor,etaLabel=etaLabel,eta=eta,
      version=VERSION,saturated=saturated,compact=compact,pct=pct,percent=percent,
      cellLabel=cellLabel,chargeColor=chargeColor,pages=pages
    })
    if ok then return end
    -- Le tableau reste utilisable si un ancien terminal ne supporte pas le rendu.
  end
  renderLegacy(t,primary)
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
  nextPageAt=clock()+10
  refresh()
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
      page=page%math.max(1,pageCount)+1;nextPageAt=clock()+10
      refresh()
    end
  end
end
local ok,why=pcall(run)
if monitor then restore(monitor) end
restore(pc)
pc.setBackgroundColor(colors.black);pc.setTextColor(colors.white);pc.clear();pc.setCursorPos(1,1)
if not ok and tostring(why)~="Terminated" then print("Erreur Powah : "..tostring(why)) end
