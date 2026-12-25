-- Simulateur de rendu, avec les donnees de test des sept cellules.
local w,h=tonumber(arg[1]) or 96,tonumber(arg[2]) or 39
local mode=arg[3] or "mixed"
local colors={};for i,name in ipairs({"white","orange","magenta","lightBlue","yellow","lime","pink","gray","lightGray","cyan","purple","blue","brown","green","red","black"}) do colors[name]=2^(i-1) end
local now=0
local values={400000,397000,393000,387000,643000,1600000,404000}
local palette={};local rows={}
local x,y=1,1
local mon={}
mon.getSize=function()return w,h end;mon.isColor=function()return true end
mon.getPaletteColor=function()return 0,0,0 end
mon.setPaletteColor=function(c,v)palette[("%x"):format(math.floor(math.log(c,2)))]=v end
mon.setTextColor=function()end;mon.setBackgroundColor=function()end
mon.setTextScale=function()end
mon.setCursorPos=function(a,b)x,y=a,b end
mon.clear=function()end
mon.blit=function(s,f,b)
  rows[y]={s,f,b}
  if y==h and now==90 then
    local f=assert(io.open("preview.tsv","wb"))
    for i=1,h do f:write(rows[i][1],"\t",rows[i][2],"\t",rows[i][3],"\n") end;f:close()
    local p=assert(io.open("palette.tsv","w"));for k,v in pairs(palette) do p:write(k,"\t",("%06x"):format(v),"\n") end;p:close()
  end
end
local env=setmetatable({},{__index=_G})
env.colors=colors;env.term={current=function()return mon end};env.print=function(m)error(m)end
env.peripheral={getNames=function()local ns={};for i=0,6 do ns[#ns+1]="powah:energy_cell_"..i end;return ns end,
 getType=function()return "powah:energy_cell" end,getMethods=function()return {"getEnergy","getEnergyCapacity"}end,
 call=function(n,m) local i=tonumber(n:match("_(%d+)$"))+1
  if m=="getEnergyCapacity" or mode=="full" then return 1600000 end
  -- Variation historique fictive uniquement pour le simulateur visuel.
  local change=now<70 and (70-now)*6000 + 20*1410 or (90-now)*1410
  return values[i]+(i==1 and change or 0)
 end}
local timer=0
env.os={epoch=function()return now*1000 end,startTimer=function()timer=timer+1;return timer end,
pullEvent=function() if now>=90 then error("Terminated",0)end;now=now+1;return "timer",timer end}
assert(loadfile("powah.lua","t",env))()
