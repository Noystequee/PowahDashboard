-- Simulation locale du reseau CC:Tweaked et des ecrans.
local modes={"wide","actual","medium","minimum","normal","compact","small"}
local path="powah.lua"
local f=io.open(path,"r");if f then f:close() else path="powah_v20/powah.lua" end
local function simulate(mode)
  local colors={}
  for i,name in ipairs({"white","orange","magenta","lightBlue","yellow","lime","pink","gray","lightGray","cyan","purple","blue","brown","green","red","black"}) do colors[name]=2^(i-1) end
  local stage,now=0,0
  local cells={}
  for i=0,5 do cells["powah:energy_cell_"..i]={energy=80000000,capacity=100000000} end
  local monConnected=true
  local snapshots,pcSnapshots={},{}
  local function screen(w,h,save)
    local x,y=1,1
    local rows={}
    local t={}
    t.getSize=function() return w,h end
    t.isColor=function() return true end
    t.setTextScale=function() end
    t.setTextColor=function() end
    t.setBackgroundColor=function() end
    t.getPaletteColor=function() return 0,0,0 end
    t.setPaletteColor=function() end
    t.clear=function() rows={};for i=1,h do rows[i]=string.rep(" ",w) end end
    t.setCursorPos=function(a,b) assert(a>=1 and a<=w and b>=1 and b<=h,"out of bounds cursor");x,y=a,b end
    t.write=function(s)
      assert(x+#s-1<=w,"out of bounds text")
      rows[y]=rows[y]:sub(1,x-1)..s..rows[y]:sub(x+#s)
      x=x+#s
    end
    t.blit=function(s,fg,bg)
      assert(#s==w and #fg==w and #bg==w and x==1,"invalid row blit")
      assert(fg:match("^[0-9a-f]+$") and bg:match("^[0-9a-f]+$"),"invalid color")
      rows[y]=s
      if y==h then local copy={};for i=1,h do copy[i]=rows[i] end;save[stage]=copy end
    end
    return t
  end
  local w,h=mode=="actual" and 96 or mode=="minimum" and 64 or mode=="wide" and 101 or mode=="medium" and 77 or mode=="normal" and 57 or mode=="compact" and 29 or 17,mode=="actual" and 39 or mode=="minimum" and 26 or mode=="wide" and 40 or mode=="medium" and 35 or mode=="normal" and 24 or mode=="compact" and 12 or 7
  local mon=screen(w,h,snapshots)
  local pc=screen(51,19,pcSnapshots)
  local env=setmetatable({},{__index=_G})
  env.colors=colors;env.term={current=function()return pc end};env.print=function(m) error(m) end
  env.peripheral={
    getNames=function()
      local list={}
      if monConnected then list[#list+1]="top" end
      for name in pairs(cells) do list[#list+1]=name end
      list[#list+1]="minecraft:generator_0"
      return list
    end,
    getType=function(name) return name=="top" and "monitor" or cells[name] and "powah:energy_cell" or "energy_storage" end,
    wrap=function(name) assert(name=="top");return mon end,
    getMethods=function(name) return {"getEnergy","getEnergyCapacity"} end,
    call=function(name,method)
      local c=assert(cells[name],"Non-Powah device included")
      if c.error then error("detached") end
      return method=="getEnergy" and c.energy or c.capacity
    end
  }
  local timer=0
  env.os={
    epoch=function() return now*1000 end,
    startTimer=function() timer=timer+1;return timer end,
    pullEvent=function()
      if stage==0 then
        local text=table.concat(snapshots[0],"\n")
        assert(text:find("480M"),text)
        if mode=="normal" or mode=="medium" or mode=="wide" or mode=="actual" or mode=="minimum" then assert(text:find("600M") and text:find("80.0%%") and text:find("6 CONNECTEES"),text) end
        if mode=="actual" or mode=="wide" or mode=="medium" or mode=="minimum" then
          assert(text:find("[\128-\159]"),"Pixelbox absent")
          assert(text:find("RESERVE TOTALE"),"rendu graphique de secours")
        end
        stage=1;now=1
        cells["powah:energy_cell_0"].energy=81000000
        return "timer",timer
      elseif stage==1 then
        assert(table.concat(snapshots[1],"\n"):find("+1.00M"),table.concat(snapshots[1],"\n"))
        if mode=="wide" then assert(table.concat(snapshots[1],"\n"):find("HISTORIQUE"),"graph absent") end
        stage=2;now=2
        cells["powah:energy_cell_6"]={energy=10000000,capacity=20000000}
        return "peripheral","powah:energy_cell_6"
      elseif stage==2 then
        local text=table.concat(snapshots[2],"\n")
        assert(text:find("491M") and text:find("%-%- FE/s"),text)
        if mode=="wide" or mode=="actual" or mode=="medium" then assert(text:find("Cellule 6"),"new cell hidden on a large display") end
        stage=3;now=3
        cells["powah:energy_cell_1"]=nil
        return "peripheral_detach","powah:energy_cell_1"
      elseif stage==3 then
        local text=table.concat(snapshots[3],"\n")
        assert(text:find("411M") and text:find("%-%- FE/s"),text)
        stage=4;now=4
        cells["powah:energy_cell_0"]={energy=5000000,capacity=200000000}
        return "peripheral","powah:energy_cell_0"
      elseif stage==4 then
        local text=table.concat(snapshots[4],"\n")
        assert(text:find("335M") and text:find("%-%- FE/s"),text)
        stage=5;now=5
        cells["powah:energy_cell_2"].error=true
        return "timer",timer
      elseif stage==5 then
        local text=table.concat(snapshots[5],"\n")
        assert(text:find("255M") and text:find("%-%- FE/s"),text)
        if mode~="small" then assert(text:find("PARTIEL"),text) end
        stage=6;now=6;monConnected=false
        return "peripheral_detach","top"
      elseif stage==6 then
        assert(table.concat(pcSnapshots[6],"\n"):find("255M"))
        stage=7;now=7;cells={}
        return "timer",timer
      elseif stage==7 then
        assert(table.concat(pcSnapshots[7],"\n"):find("AUCUNE CELLULE DETECTEE"))
        error("Terminated",0)
      end
      error("too many events")
    end}
  assert(loadfile(path,"t",env))()
  assert(stage==7,"simulation ended prematurely")
  print("PASS",mode,w,h,"hotplug + replacement + failure + monitor detach")
end
for _,mode in ipairs(modes) do simulate(mode) end
