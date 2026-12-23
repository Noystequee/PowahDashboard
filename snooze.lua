-- PowahDashboard | Noystequee
-- Screensaver independant pour CC:Tweaked. Toucher ou Q pour quitter.
local args={...}
local targetName=args[1]
local pc=term.current()
local target,chosen
local original={}
local previousScale
local frame=0
local fps=0.16
local chars="0123456789abcdef"
local function code(color)
  local i=0
  while color>1 do color=color/2;i=i+1 end
  return chars:sub(i+1,i+1)
end
local P={
  sky=colors.black,muted=colors.gray,star=colors.lightGray,
  bright=colors.white,glow=colors.blue,halo=colors.lightBlue,
  moon=colors.yellow,shadow=colors.orange,crater=colors.brown,
  ink=colors.magenta,zzz=colors.cyan,dim=colors.purple
}
local palette={
  [P.sky]=0x09121F,[P.muted]=0x55728B,[P.star]=0x8CA8BF,
  [P.bright]=0xD5E9F7,[P.glow]=0x101F31,[P.halo]=0x21394A,
  [P.moon]=0xFFE0A1,[P.shadow]=0xD6B77A,[P.crater]=0xC6A46F,
  [P.ink]=0x3E3440,[P.zzz]=0x7ED6DE,[P.dim]=0x57A2B8
}
local function setup(t)
  original={}
  if t.isColor() and t.getPaletteColor and t.setPaletteColor then
    for c,v in pairs(palette) do
      original[c]={t.getPaletteColor(c)}
      t.setPaletteColor(c,v)
    end
  end
  if t.setTextScale then
    if t.getTextScale then previousScale=t.getTextScale() end
    t.setTextScale(0.5)
  end
end
local function restore(t)
  if not t then return end
  if t.setPaletteColor then
    for c,v in pairs(original) do pcall(t.setPaletteColor,c,table.unpack(v)) end
  end
  if previousScale and t.setTextScale then pcall(t.setTextScale,previousScale) end
  pcall(t.setBackgroundColor,colors.black)
  pcall(t.setTextColor,colors.white)
  pcall(t.clear);pcall(t.setCursorPos,1,1)
  original={};previousScale=nil
end
local function monitor()
  local names=peripheral.getNames()
  table.sort(names)
  if targetName then
    if peripheral.getType(targetName)=="monitor" then return targetName end
    return nil
  end
  local first
  for _,n in ipairs(names) do
    if peripheral.getType(n)=="monitor" then
      if n=="top" then return n end
      if not first then first=n end
    end
  end
  return first
end
local function bind()
  local n=monitor()
  if target and n==chosen then return end
  restore(target)
  chosen=n
  target=n and peripheral.wrap(n) or pc
  setup(target)
end

local function draw(t,k)
  local w,h=t.getSize()
  if w<7 or h<4 then return end
  local color=t.isColor()
  local text,fg,bg={},{},{}
  local white,black=code(colors.white),code(colors.black)
  for y=1,h do
    text[y],fg[y],bg[y]={},{},{}
    for x=1,w do text[y][x]=" ";fg[y][x]=white;bg[y][x]=black end
  end
  local function char(x,y,s,c,b)
    x,y=math.floor(x+0.5),math.floor(y+0.5)
    if x<1 or x>w or y<1 or y>h then return end
    text[y][x]=s:sub(1,1)
    if c then fg[y][x]=color and code(c) or white end
    if b then bg[y][x]=color and code(b) or black end
  end
  local function write(x,y,s,c,b)
    for i=1,#s do char(x+i-1,y,s:sub(i,i),c,b) end
  end
  local function center(y,s,c)
    write(math.floor((w-#s)/2)+1,y,s,c)
  end
  -- Etoiles fixes, luminosite variable et mouvement doux des Zzz.
  local starCount=math.min(68,math.floor(w*h/27))
  for i=1,starCount do
    local x=1+((i*73+math.floor(i/7)*11+3)%w)
    local y=1+((i*47+math.floor(i/5)*7+5)%math.max(1,h-3))
    local twinkle=(k+i*5)%31
    local glyph=twinkle<3 and "+" or "."
    char(x,y,glyph,twinkle<3 and P.bright or twinkle<14 and P.star or P.muted)
  end
  if h>=11 and w>=23 and color then
    local r=math.max(2.6,math.min(5.8,(h-7)*0.43,w*0.17))
    local cx=math.floor(w/2)-2
    local cy=math.floor((h-4)/2)+1
    local pulse=(math.sin(k*0.19)+1)*0.5
    local glow=r+0.7+pulse*0.45
    for y=math.floor(cy-glow),math.ceil(cy+glow) do
      for x=math.floor(cx-glow*1.5),math.ceil(cx+glow*1.5) do
        local dx=(x-cx)/1.5;local dy=y-cy
        local d=math.sqrt(dx*dx+dy*dy)
        if d<=glow then
          local b
          if d<=r then
            if dx>r*0.37 or (dy>r*0.34 and d>r*0.69) then b=P.shadow else b=P.moon end
            if ((dx+r*0.58)^2+(dy+r*0.44)^2)<0.42 or
               ((dx-r*0.17)^2+(dy+r*0.60)^2)<0.30 or
               ((dx-r*0.40)^2+(dy-r*0.48)^2)<0.38 then b=P.crater end
          else b=d<=r+0.4+pulse*0.18 and P.halo or P.glow end
          char(x,y," ",nil,b)
        end
      end
    end
    -- Deux yeux fermes et une petite bouche, comme une lune endormie.
    local ex=math.max(1,math.floor(r*0.55))
    write(cx-ex-1,cy,"--",P.ink)
    write(cx+ex,cy,"--",P.ink)
    char(cx,cy+1,pulse>0.67 and "o" or "u",P.ink)
    -- Petits Z qui flottent vers le haut et disparaissent progressivement.
    for i=0,2 do
      local progress=((k+i*13)%39)/39
      local x=cx+math.floor(r*1.5)+1+math.floor(progress*math.max(2,w/12))
      local y=cy+1-math.floor(progress*math.max(4,cy-1))
      local glyph=progress<0.24 and "z" or "Z"
      char(x,y,glyph,progress>0.82 and P.dim or P.zzz)
    end
  else
    local y=math.max(2,math.floor(h/2)-1)
    local z=math.floor(k/4)%3+1
    center(y,"(-.-)",P.moon)
    if y+1<h then center(y+1,string.rep("z",z),P.zzz) end
  end
  local titleY=math.max(2,h-2)
  center(titleY,"SLEEP MODE",P.bright)
  if h>=6 then
    local footer=chosen and "Touch to wake" or "Press Q to wake"
    if #footer>w then footer="Q to wake" end
    center(h,footer,P.muted)
  end
  for y=1,h do
    t.setCursorPos(1,y)
    t.blit(table.concat(text[y]),table.concat(fg[y]),table.concat(bg[y]))
  end
end
local function run()
  bind()
  if chosen then
    print("SNOOZE | Monitor: "..chosen)
    print("Touch monitor, Q or Ctrl+T to exit.")
  end
  local timer=os.startTimer(fps)
  draw(target,frame)
  while true do
    local event,a=os.pullEvent()
    if event=="timer" and a==timer then
      frame=frame+1
      local ok=pcall(draw,target,frame)
      if not ok then
        restore(target);target=nil;chosen=nil
        bind()
      end
      timer=os.startTimer(fps)
    elseif event=="monitor_touch" and a==chosen then return
    elseif event=="char" and (a=="q" or a=="Q") then return
    elseif event=="peripheral" or event=="peripheral_detach" then
      bind()
    elseif event=="monitor_resize" or event=="term_resize" then
      pcall(draw,target,frame)
    end
  end
end
local ok,why=pcall(run)
restore(target)
if not ok and tostring(why)~="Terminated" then print("Snooze: "..tostring(why)) end
