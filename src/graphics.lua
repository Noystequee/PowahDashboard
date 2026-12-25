-- Noystequee | Primitives graphiques et typographie pour Pixelbox Lite.
-- Coordonnees graphiques en sous-pixels (2 x 3 par caractere), texte natif superpose.
local G={}
local cache=setmetatable({},{__mode="k"})
local hex="0123456789abcdef"
local code={}
for i=0,15 do code[2^i]=hex:sub(i+1,i+1) end
local glyph={
  ["0"]={"0110","1001","1001","1001","1001","1001","0110"},
  ["1"]={"010","110","010","010","010","010","111"},
  ["2"]={"0110","1001","0001","0010","0100","1000","1111"},
  ["3"]={"1110","0001","0001","0110","0001","0001","1110"},
  ["4"]={"0010","0110","1010","1010","1111","0010","0010"},
  ["5"]={"1111","1000","1000","1110","0001","0001","1110"},
  ["6"]={"0110","1000","1000","1110","1001","1001","0110"},
  ["7"]={"1111","0001","0010","0010","0100","0100","0100"},
  ["8"]={"0110","1001","1001","0110","1001","1001","0110"},
  ["9"]={"0110","1001","1001","0111","0001","0001","0110"},
  ["."]={"00","00","00","00","00","11","11"},
  ["%"]={"11001","11010","00010","00100","01000","01011","10011"},
  ["-"]={"000","000","000","111","000","000","000"},
  ["+"]={"000","010","010","111","010","010","000"},
  ["K"]={"1001","1010","1100","1100","1010","1001","1001"},
  ["M"]={"10001","11011","10101","10101","10001","10001","10001"},
  ["G"]={"0110","1001","1000","1011","1001","1001","0111"},
  ["T"]={"11111","00100","00100","00100","00100","00100","00100"},
  ["P"]={"1110","1001","1001","1110","1000","1000","1000"},
  ["O"]={"0110","1001","1001","1001","1001","1001","0110"},
  ["W"]={"10001","10001","10001","10101","10101","11011","01010"},
  ["A"]={"0110","1001","1001","1111","1001","1001","1001"},
  ["H"]={"1001","1001","1001","1111","1001","1001","1001"},
  ["F"]={"1111","1000","1000","1110","1000","1000","1000"},
  ["E"]={"1111","1000","1000","1110","1000","1000","1111"},
  ["S"]={"0111","1000","1000","0110","0001","0001","1110"},
  ["L"]={"1000","1000","1000","1000","1000","1000","1111"},
  ["I"]={"111","010","010","010","010","010","111"},
  ["N"]={"1001","1101","1101","1011","1011","1001","1001"},
  ["B"]={"1110","1001","1001","1110","1001","1001","1110"},
  ["J"]={"0011","0001","0001","0001","0001","1001","0110"},
  ["D"]={"1110","1001","1001","1001","1001","1001","1110"},
  ["m"]={"00000","00000","11010","10101","10101","10101","10101"},
  ["s"]={"0000","0000","0111","1000","0110","0001","1110"},
  ["h"]={"1000","1000","1110","1001","1001","1001","1001"},
  ["j"]={"010","000","010","010","010","010","110"},
  ["k"]={"1000","1000","1001","1010","1100","1010","1001"}
}
function G.begin(t,bg)
  local w,h=t.getSize()
  local s=cache[t]
  if not s or s.w~=w or s.h~=h then
    s={w=w,h=h,W=w*2,H=h*3,rows={},overlays={}}
    local y=1
    local output={getSize=function()return w,h end,setCursorPos=function(_,yy)y=yy end,
      blit=function(a,b,c)s.rows[y]={a,b,c}end}
    s.box=Pixelbox.new(output,bg)
    cache[t]=s
  else s.box:clear(bg);s.overlays={} end
  local a=s.box.canvas
  local function pixel(x,y,c)
    x,y=math.floor(x+0.5),math.floor(y+0.5)
    if x>=1 and x<=s.W and y>=1 and y<=s.H then a[y][x]=c end
  end
  local function rect(x,y,wid,hei,c)
    x,y,wid,hei=math.floor(x),math.floor(y),math.floor(wid),math.floor(hei)
    if wid<=0 or hei<=0 then return end
    for yy=math.max(y,1),math.min(y+hei-1,s.H) do
      local row=a[yy]
      for xx=math.max(x,1),math.min(x+wid-1,s.W) do row[xx]=c end
    end
  end
  local function round(x,y,wid,hei,r,c)
    if wid<=0 or hei<=0 then return end
    r=math.max(0,math.min(r,math.floor(math.min(wid,hei)/2)))
    for yy=0,hei-1 do
      local off=math.max(0,r-1-math.min(yy,hei-1-yy))
      local inset=off>0 and math.floor(r-math.sqrt(math.max(0,r*r-off*off))+0.5) or 0
      rect(x+inset,y+yy,wid-2*inset,1,c)
    end
  end
  local function outline(x,y,wid,hei,r,border,fill)
    round(x,y,wid,hei,r,border)
    round(x+1,y+1,wid-2,hei-2,math.max(0,r-1),fill)
  end
  local function line(x1,y1,x2,y2,c,thickness)
    x1,y1,x2,y2=math.floor(x1+0.5),math.floor(y1+0.5),math.floor(x2+0.5),math.floor(y2+0.5)
    local dx,dy=math.abs(x2-x1),-math.abs(y2-y1)
    local sx,sy=x1<x2 and 1 or -1,y1<y2 and 1 or -1
    local err=dx+dy
    while true do
      if thickness and thickness>1 then rect(x1,y1,thickness,thickness,c) else pixel(x1,y1,c) end
      if x1==x2 and y1==y2 then break end
      local e=2*err
      if e>=dy then err=err+dy;x1=x1+sx end
      if e<=dx then err=err+dx;y1=y1+sy end
    end
  end
  local function arc(cx,cy,r,wide,ratio,track,fill)
    local atan=math.atan2 or math.atan
    for yy=-r,r do
      for xx=-r,r do
        local d=xx*xx+yy*yy
        if d<=r*r and d>=(r-wide)*(r-wide) then
          -- Depart a 7h30, ouverture vers le bas, progression horaire.
          local angle=(atan(yy,xx)+math.pi*1.25)%(2*math.pi)
          if angle<=math.pi*1.5 then
            pixel(cx+xx,cy+yy,angle<=math.pi*1.5*ratio and ratio>0 and fill or track)
          end
        end
      end
    end
  end
  local function text(x,y,width,value,fg,back,align)
    x,y,width=math.floor(x),math.floor(y),math.floor(width)
    if y<1 or y>h or x<1 or x>w or width<=0 then return end
    width=math.min(width,w-x+1)
    value=tostring(value or "")
    if #value>width then value=width>=3 and value:sub(1,width-2)..".." or value:sub(1,width) end
    if align=="right" then x=x+width-#value
    elseif align=="center" then x=x+math.floor((width-#value)/2) end
    if #value>0 then s.overlays[#s.overlays+1]={x,y,value,code[fg],code[back]} end
  end
  local function letter(c)return glyph[c] or glyph[c:upper()]end
  local function measure(value,scale)
    local n=0
    for i=1,#value do local p=letter(value:sub(i,i));if not p then return math.huge end;n=n+(#p[1]+1)*scale end
    return n-scale
  end
  local function digits(x,y,width,value,color,maxScale,align)
    value=tostring(value)
    local scale=maxScale or 1
    while scale>1 and measure(value,scale)>width do scale=scale-1 end
    local len=measure(value,scale)
    if len>width then return false end
    if align=="center" then x=x+math.floor((width-len)/2)
    elseif align=="right" then x=x+width-len end
    for i=1,#value do
      local g=letter(value:sub(i,i))
      for yy=1,7 do
        for xx=1,#g[yy] do
          if g[yy]:sub(xx,xx)=="1" then rect(x+(xx-1)*scale,y+(yy-1)*scale,scale,scale,color) end
        end
      end
      x=x+(#g[1]+1)*scale
    end
    return true
  end
  local function finish()
    s.box:render()
    for _,v in ipairs(s.overlays) do
      local x,y,txt,fg,bg2=table.unpack(v);local n=#txt
      local row=s.rows[y]
      row[1]=row[1]:sub(1,x-1)..txt..row[1]:sub(x+n)
      row[2]=row[2]:sub(1,x-1)..string.rep(fg,n)..row[2]:sub(x+n)
      row[3]=row[3]:sub(1,x-1)..string.rep(bg2,n)..row[3]:sub(x+n)
    end
    for y=1,h do local row=s.rows[y];t.setCursorPos(1,y);t.blit(row[1],row[2],row[3]) end
  end
  return {w=w,h=h,W=s.W,H=s.H,pixel=pixel,rect=rect,round=round,outline=outline,line=line,arc=arc,text=text,digits=digits,measure=measure,finish=finish}
end
return G
