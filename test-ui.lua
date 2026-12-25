-- Validation du rendu graphique, des pages automatiques et du toucher.
local colors={}
for i,name in ipairs({"white","orange","magenta","lightBlue","yellow","lime","pink","gray","lightGray","cyan","purple","blue","brown","green","red","black"}) do colors[name]=2^(i-1) end
local now,stage=0,0
local cells={}
for i=0,12 do cells["powah:energy_cell_"..i]={energy=800000,cap=1600000} end
local function screen(w,h)
  local rows={}
  local t={}
  local x,y=1,1
  t.getSize=function()return w,h end;t.isColor=function()return true end
  t.setTextScale=function()end;t.getPaletteColor=function()return 0,0,0 end
  t.setPaletteColor=function()end;t.setTextColor=function()end;t.setBackgroundColor=function()end
  t.clear=function()end;t.setCursorPos=function(a,b)assert(a>=1 and a<=w and b>=1 and b<=h);x,y=a,b end
  t.blit=function(s,f,b)
    assert(#s==w and #f==w and #b==w and x==1)
    rows[y]=s
  end
  return t,function()return table.concat(rows,"\n")end
end
local mon,snapshot=screen(96,39)
local pc=screen(51,19)
local env=setmetatable({},{__index=_G})
env.colors=colors;env.term={current=function()return pc end};env.print=function(m)error(m)end
env.peripheral={
 getNames=function()local ns={"top"};for n in pairs(cells) do ns[#ns+1]=n end;return ns end,
 getType=function(n)return n=="top" and "monitor" or "powah:energy_cell" end,
 wrap=function()return mon end,getMethods=function()return {"getEnergy","getEnergyCapacity"}end,
 call=function(n,m)return m=="getEnergy" and cells[n].energy or cells[n].cap end}
local timer=0
env.os={epoch=function()return now*1000 end,startTimer=function()timer=timer+1;return timer end,
pullEvent=function()
  local s=snapshot()
  assert(s:find("[\128-\159]"),"pas de Pixelbox")
  if stage==0 then
    assert(s:find("Page 1/2") and s:find("Cellule 0") and not s:find("Cellule 12"),s)
    stage=1;now=1;return "monitor_touch","top",20,25
  elseif stage==1 then
    assert(s:find("Page 2/2") and s:find("Cellule 12"),s)
    stage=2;now=12;return "timer",timer
  elseif stage==2 then
    assert(s:find("Page 1/2") and s:find("Cellule 0"),s)
    stage=3;now=13
    for i=7,12 do cells["powah:energy_cell_"..i]=nil end
    return "peripheral_detach","powah:energy_cell_12"
  elseif stage==3 then
    assert(s:find("7 CONNECTEES") and s:find("Cellule 6") and not s:find("Page 2/2"),s)
    stage=4;now=14
    cells={}
    return "peripheral_detach","powah:energy_cell_0"
  elseif stage==4 then
    assert(s:find("AUCUNE CELLULE DETECTEE"),s)
    error("Terminated",0)
  end
end}
assert(loadfile("powah.lua","t",env))()
assert(stage==4)
print("PASS Pixelbox: toucher, pagination, 13 -> 7 -> 0 cellules")
