-- PowahDashboard | Noystequee | Version 2.0.0
-- Distribution autonome generee depuis src/ et vendor/.
local Pixelbox=(function()
local pixelbox = {initialized=false,shared_data={},internal={}}

pixelbox.url     = "https://pixels.devvie.cc"
pixelbox.license = [[MIT License

Copyright (c) 2024 9551Dev

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

local box_object = {}

local t_cat  = table.concat

local sampling_lookup = {
    {2,3,4,5,6},
    {4,1,6,3,5},
    {1,4,5,2,6},
    {2,6,3,5,1},
    {3,6,1,4,2},
    {4,5,2,3,1}
}

local texel_character_lookup  = load("return {"..string.rep("false,",599).."[0]=false}","=pb_preload","t")()
local texel_foreground_lookup = load("return {"..string.rep("false,",599).."[0]=false}","=pb_preload","t")()
local texel_background_lookup = load("return {"..string.rep("false,",599).."[0]=false}","=pb_preload","t")()
local to_blit = {}

pixelbox.internal.texel_character_lookup  = texel_character_lookup
pixelbox.internal.texel_foreground_lookup = texel_foreground_lookup
pixelbox.internal.texel_background_lookup = texel_background_lookup

pixelbox.internal.to_blit_lookup  = to_blit
pixelbox.internal.sampling_lookup = sampling_lookup

local function generate_identifier(s1,s2,s3,s4,s5,s6)
    return  s2 * 1 +
            s3 * 3 +
            s4 * 4 +
            s5 * 20 +
            s6 * 100
end

local function calculate_texel(v1,v2,v3,v4,v5,v6)
    local texel_data = {v1,v2,v3,v4,v5,v6}

    local state_lookup = {}
    for i=1,6 do
        local subpixel_state = texel_data[i]
        local current_count = state_lookup[subpixel_state]

        state_lookup[subpixel_state] = current_count and current_count + 1 or 1
    end

    local sortable_states = {}
    for k,v in pairs(state_lookup) do
        sortable_states[#sortable_states+1] = {
            value = k,
            count = v
        }
    end

    table.sort(sortable_states,function(a,b)
        return a.count > b.count
    end)

    local texel_stream = {}
    for i=1,6 do
        local subpixel_state = texel_data[i]

        if subpixel_state == sortable_states[1].value then
            texel_stream[i] = 1
        elseif subpixel_state == sortable_states[2].value then
            texel_stream[i] = 0
        else
            local sample_points = sampling_lookup[i]
            for sample_index=1,5 do
                local sample_subpixel_index = sample_points[sample_index]
                local sample_state          = texel_data   [sample_subpixel_index]

                local common_state_1 = sample_state == sortable_states[1].value
                local common_state_2 = sample_state == sortable_states[2].value

                if common_state_1 or common_state_2 then
                    texel_stream[i] = common_state_1 and 1 or 0

                    break
                end
            end
        end
    end

    local char_num = 128
    local stream_6 = texel_stream[6]
    if texel_stream[1] ~= stream_6 then char_num = char_num + 1  end
    if texel_stream[2] ~= stream_6 then char_num = char_num + 2  end
    if texel_stream[3] ~= stream_6 then char_num = char_num + 4  end
    if texel_stream[4] ~= stream_6 then char_num = char_num + 8  end
    if texel_stream[5] ~= stream_6 then char_num = char_num + 16 end

    local state_1,state_2
    if #sortable_states > 1 then
        state_1 = sortable_states[  stream_6+1].value
        state_2 = sortable_states[2-stream_6  ].value
    else
        state_1 = sortable_states[1].value
        state_2 = sortable_states[1].value
    end

    return char_num,state_1,state_2
end

local function base_n_rshift(n,base,shift)
    return math.floor(n/(base^shift))
end

local real_entries = 0
local function generate_lookups()
    for i = 0, 15 do
        to_blit[2^i] = ("%x"):format(i)
    end

    for encoded_pattern=0,6^6 do
        local subtexel_1 = base_n_rshift(encoded_pattern,6,0) % 6
        local subtexel_2 = base_n_rshift(encoded_pattern,6,1) % 6
        local subtexel_3 = base_n_rshift(encoded_pattern,6,2) % 6
        local subtexel_4 = base_n_rshift(encoded_pattern,6,3) % 6
        local subtexel_5 = base_n_rshift(encoded_pattern,6,4) % 6
        local subtexel_6 = base_n_rshift(encoded_pattern,6,5) % 6

        local pattern_lookup = {}
        pattern_lookup[subtexel_6] = 5
        pattern_lookup[subtexel_5] = 4
        pattern_lookup[subtexel_4] = 3
        pattern_lookup[subtexel_3] = 2
        pattern_lookup[subtexel_2] = 1
        pattern_lookup[subtexel_1] = 0

        local pattern_identifier = generate_identifier(
            pattern_lookup[subtexel_1],pattern_lookup[subtexel_2],
            pattern_lookup[subtexel_3],pattern_lookup[subtexel_4],
            pattern_lookup[subtexel_5],pattern_lookup[subtexel_6]
        )

        if not texel_character_lookup[pattern_identifier] then
            real_entries = real_entries + 1
            local character,sub_state_1,sub_state_2 = calculate_texel(
                subtexel_1,subtexel_2,
                subtexel_3,subtexel_4,
                subtexel_5,subtexel_6
            )

            local color_1_location = pattern_lookup[sub_state_1] + 1
            local color_2_location = pattern_lookup[sub_state_2] + 1

            texel_foreground_lookup[pattern_identifier] = color_1_location
            texel_background_lookup[pattern_identifier] = color_2_location

            texel_character_lookup[pattern_identifier] = string.char(character)
        end
    end
end

pixelbox.internal.generate_lookups = generate_lookups
pixelbox.internal.calculate_texel  = calculate_texel
pixelbox.internal.make_pattern_id  = generate_identifier
pixelbox.internal.base_n_rshift    = base_n_rshift

function pixelbox.make_canvas_scanline(y_coord)
    return setmetatable({},{__newindex=function(self,key,value)
        if type(key) == "number" and key%1 ~= 0 then
            error(("Tried to write a float pixel. x:%s y:%s"):format(key,y_coord),2)
        else rawset(self,key,value) end
    end})
end

function pixelbox.make_canvas(source_table)
    local dummy_OOB = pixelbox.make_canvas_scanline("NONE")
    local dummy_mt  = getmetatable(dummy_OOB)

    function dummy_mt.tostring() return "pixelbox_dummy_oob" end

    return setmetatable(source_table or {},{__index=function(_,key)
        if type(key) == "number" and key%1 ~= 0 then
            error(("Tried to write float scanline. y:%s"):format(key),2)
        end

        return dummy_OOB
    end})
end

function pixelbox.setup_canvas(box,canvas_blank,color,keep_content)
    for y=1,box.height do

        local scanline
        if not rawget(canvas_blank,y) then
            scanline = pixelbox.make_canvas_scanline(y)

            rawset(canvas_blank,y,scanline)
        else
            scanline = canvas_blank[y]
        end

        for x=1,box.width do
            if not (scanline[x] and keep_content) then
                scanline[x] = color
            end
        end
    end

    return canvas_blank
end

function pixelbox.restore(box,color,keep_existing,keep_content)
    if not keep_existing then
        local new_canvas = pixelbox.setup_canvas(box,pixelbox.make_canvas(),color)

        box.canvas = new_canvas
        box.CANVAS = new_canvas
    else
        pixelbox.setup_canvas(box,box.canvas,color,keep_content)
    end
end

local color_lookup  = {}
local texel_body    = {0,0,0,0,0,0}
function box_object:render()
    local term = self.term
    local blit_line,set_cursor = term.blit,term.setCursorPos

    local canv = self.canvas

    local char_line,fg_line,bg_line = {},{},{}

    local x_offset,y_offset = self.x_offset,self.y_offset
    local width,height      = self.width,   self.height

    local sy = 0
    for y=1,height,3 do
        sy = sy + 1
        local layer_1 = canv[y]
        local layer_2 = canv[y+1]
        local layer_3 = canv[y+2]

        local n = 0
        for x=1,width,2 do
            local xp1 = x+1
            local b1,b2,b3,b4,b5,b6 =
                layer_1[x],layer_1[xp1],
                layer_2[x],layer_2[xp1],
                layer_3[x],layer_3[xp1]

            local char,fg,bg = " ",1,b1

            local single_color = b2 == b1
                            and  b3 == b1
                            and  b4 == b1
                            and  b5 == b1
                            and  b6 == b1

            if not single_color then
                color_lookup[b6] = 5
                color_lookup[b5] = 4
                color_lookup[b4] = 3
                color_lookup[b3] = 2
                color_lookup[b2] = 1
                color_lookup[b1] = 0

                local pattern_identifier =
                    color_lookup[b2]       +
                    color_lookup[b3] * 3   +
                    color_lookup[b4] * 4   +
                    color_lookup[b5] * 20  +
                    color_lookup[b6] * 100

                local fg_location = texel_foreground_lookup[pattern_identifier]
                local bg_location = texel_background_lookup[pattern_identifier]

                texel_body[1] = b1
                texel_body[2] = b2
                texel_body[3] = b3
                texel_body[4] = b4
                texel_body[5] = b5
                texel_body[6] = b6

                fg = texel_body[fg_location]
                bg = texel_body[bg_location]

                char = texel_character_lookup[pattern_identifier]
            end

            n = n + 1
            char_line[n] = char
            fg_line  [n] = to_blit[fg]
            bg_line  [n] = to_blit[bg]
        end

        set_cursor(1+x_offset,sy+y_offset)
        blit_line(
            t_cat(char_line,""),
            t_cat(fg_line,  ""),
            t_cat(bg_line,  "")
        )
    end
end

function box_object:clear(color)
    pixelbox.restore(self,to_blit[color or ""] and color or self.background,true,false)
end

function box_object:set_pixel(x,y,color)
    self.canvas[y][x] = color
end

function box_object:set_canvas(canvas)
    self.canvas = canvas
    self.CANVAS = canvas
end

function box_object:resize(w,h,color)
    self.term_width  = math.floor(w+0.5)
    self.term_height = math.floor(h+0.5)
    self.width       = math.floor(w+0.5)*2
    self.height      = math.floor(h+0.5)*3

    pixelbox.restore(self,color or self.background,true,true)
end

function pixelbox.module_error(module,str,level,supress_error)
    level = level or 1

    if module.__contact and not supress_error then
        local _,err_msg = pcall(error,str,level+2)
        printError(err_msg)
        error((module.__report_msg or "\nReport module issue at:\n-> __contact"):gsub("[%w_]+",module),0)
    elseif not supress_error then
        error(str,level+1)
    end
end

function box_object:load_module(modules)
    for k,module in ipairs(modules or {}) do
        local module_data = {
            __author     = module.author,
            __name       = module.name,
            __contact    = module.contact,
            __report_msg = module.report_msg
        }

        local module_fields,magic_methods = module.init(self,module_data,pixelbox,pixelbox.shared_data,pixelbox.initialized,modules)

        magic_methods    = magic_methods or {}
        module_data.__fn = module_fields


        if self.modules[module.id] and not modules.force then
            pixelbox.module_error(module_data,("Module ID conflict: %q"):format(module.id),2,modules.supress)
        else
            self.modules[module.id] = module_data
            if magic_methods.verified_load then
                magic_methods.verified_load()
            end
        end

        for fn_name in pairs(module_fields) do
            if self.modules.module_functions[fn_name] and not modules.force then
                pixelbox.module_error(module_data,("Module %q tried to register already existing element: %q"):format(module.id,fn_name),2,modules.supress)
            else
                self.modules.module_functions[fn_name] = {
                    id   = module.id,
                    name = fn_name
                }
            end
        end
    end
end

function pixelbox.new(terminal,bg,modules)
    local box = {
        modules = {module_functions={}}
    }

    box.background = bg or terminal.getBackgroundColor()

    local w,h = terminal.getSize()
    box.term  = terminal

    setmetatable(box,{__index = function(_,key)
        local module_fn = rawget(box.modules.module_functions,key)
        if module_fn then
            return box.modules[module_fn.id].__fn[module_fn.name]
        end

        return rawget(box_object,key)
    end})

    box.__pixelbox_lite = true

    box.term_width  = w
    box.term_height = h
    box.width       = w*2
    box.height      = h*3

    box.x_offset = 0
    box.y_offset = 0

    pixelbox.restore(box,box.background)

    if type(modules) == "table" then
        box:load_module(modules)
    end

    if not pixelbox.initialized then
        generate_lookups()

        pixelbox.initialized = true
    end

    return box
end

return pixelbox
end)()
local Graphics=(function()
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

end)()
local Dashboard=(function()
-- Noystequee | Interface graphique Powah, composants et disposition adaptative.
local UI={}
local function clip(v,a,b)return math.max(a,math.min(b,v))end
-- Toutes les dispositions de texte sont en caracteres.
local function xp(x)return (x-1)*2+1 end
local function yp(y)return (y-1)*3+1 end
function UI.render(t,D)
  local C=D.C
  local g=Graphics.begin(t,C.bg)
  local w,h=g.w,g.h
  local charge=D.chargeColor
  local fmt=D.compact
  local pct=D.pct
  local function txt(x,y,cw,v,col,back,align)
    g.text(x,y,cw,v,col or C.text,back or C.bg,align)
  end
  local function panel(x,y,cw,ch)
    g.outline(xp(x),yp(y),cw*2,ch*3,4,C.edge,C.panel)
  end
  local function badge(x,y,cw,value,col)
    g.round(xp(x),yp(y),cw*2,5,2,C.subtle)
    txt(x+1,y,cw-2,value,col,C.subtle,"center")
  end
  local function bolt(x,y,col)
    -- Eclair asymetrique, dessine par segments de sous-pixels.
    g.line(x+5,y,x+1,y+5,col,2)
    g.line(x+1,y+5,x+6,y+5,col,2)
    g.line(x+6,y+5,x+3,y+10,col,2)
  end
  local n=#D.cells+#D.errors
  local status=#D.errors>0 and "PARTIEL" or D.saturated and "LIMITE API" or #D.cells>0 and "EN LIGNE" or "HORS LIGNE"
  local statusCol=(#D.errors>0 or D.saturated) and C.warn or #D.cells>0 and C.good or C.bad
  -- En-tete : signature graphique, titre fonctionnel et etat reel du reseau.
  g.round(3,3,14,9,3,C.shadow);bolt(6,2,C.accent)
  g.digits(22,3,33,"POWAH",C.text,1)
  txt(29,2,w>=76 and 27 or 15,w>=76 and "CENTRALE ENERGETIQUE" or "ENERGIE",C.muted)
  local pill=#D.cells.."/"..n.."  "..status
  local pw=math.max(17,#pill+4)
  badge(w-pw,2,pw,pill,statusCol)
  g.rect(3,12,w*2-4,1,C.edge)
  if #D.cells==0 then
    local cy=math.floor(h/2)-1
    panel(math.floor(w/4),cy-5,math.floor(w/2),11)
    local cx=math.floor(w/2)
    bolt(xp(cx)-4,yp(cy-3),C.warn)
    txt(math.floor(w/4)+1,cy,math.floor(w/2)-2,n>0 and "CELLULES INACCESSIBLES" or "AUCUNE CELLULE DETECTEE",C.warn,C.panel,"center")
    txt(math.floor(w/4)+1,cy+2,math.floor(w/2)-2,n>0 and "Verifier API et connexion" or "Activer les modems cables",C.muted,C.panel,"center")
    txt(2,h,w-2,"Detection automatique...",C.accent)
    D.pages(1);g.finish();return
  end

  local r=D.ratio
  local cc=charge(r)
  local x1,y1=2,5
  local W=w-2
  local heroH=w>=82 and h>=35 and 17 or h>=32 and 14 or h>=29 and 13 or 12
  local heroEnd=y1+heroH-1
  local left=math.floor((W-1)*0.56)
  local x2=x1+left+1
  local right=W-left-1
  panel(x1,y1,left,heroH);panel(x2,y1,right,heroH)
  -- Reserve : arc de 270 degres et affichage typographique en sous-pixels.
  txt(x1+2,y1+1,left-4,"RESERVE TOTALE",C.accent,C.panel)
  local radius=math.min(19,math.floor((heroH*3-10)/2),math.floor(left*0.36))
  local cx=xp(x1)+radius+5
  local cy=yp(y1)+math.floor(heroH*3/2)+4
  -- L'arc prend toute la hauteur sans recouvrir le titre.
  cy=math.min(cy,yp(heroEnd+1)-radius-3)
  g.arc(cx,cy,radius,4,r,C.track,cc)
  local radiusInside=radius-5
  local centerValue=r>=1 and "100%" or pct(r)
  if g.measure(centerValue,1)>2*radiusInside+1 then centerValue=string.format("%.0f%%",r*100) end
  if not g.digits(cx-radiusInside,cy-5,2*radiusInside+1,centerValue,cc,1,"center") then
    txt(x1+1,y1+math.floor(heroH/2),math.floor(left/2),centerValue,cc,C.panel,"center")
  end
  local rx=math.ceil((cx+radius+3)/2)+1
  local rw=x1+left-rx-2
  local value=fmt(D.total)
  local vy=y1+3
  txt(rx,vy,rw,"ENERGIE STOCKEE",C.muted,C.panel)
  local scale=heroH>=15 and 2 or 1
  local digitY=yp(vy+1)
  if not g.digits(xp(rx),digitY,rw*2,value,C.text,scale) then
    txt(rx,vy+1,rw,value,C.text,C.panel)
  end
  local detailY=vy+(heroH>=15 and 6 or 4)
  txt(rx,detailY,rw,fmt(D.total).." FE",C.text,C.panel)
  txt(rx,detailY+1,rw,"Cap. "..fmt(D.capacity).." FE",C.muted,C.panel)
  txt(rx,heroEnd-2,rw,"CHARGE  "..pct(r),cc,C.panel)
  -- Repere secondaire fin, espace du contour du panneau.
  local gw=rw*2
  g.round(xp(rx),yp(heroEnd-1),gw,3,1,C.track)
  if r>0 then g.round(xp(rx),yp(heroEnd-1),math.max(1,math.floor(gw*r+0.5)),3,1,cc) end

  -- Flux et autonomie separes par une ligne fine, au-dessus du graphe.
  local netW=math.floor((right-3)/2)
  local netX=x2+2
  local etaX=netX+netW
  local etaW=x2+right-etaX-1
  txt(netX,y1+1,netW-1,"SOLDE NET",C.muted,C.panel)
  txt(etaX+1,y1+1,etaW-1,D.etaLabel,C.muted,C.panel)
  local rateText=D.rateText
  local etaValue=D.eta:match("^([^ ]+)") or "--"
  local rateValue=rateText:gsub(" FE/s","")
  if not g.digits(xp(netX),yp(y1+2),2*(netW-1),rateValue,D.rateColor,1) then
    txt(netX,y1+3,netW-1,rateValue,D.rateColor,C.panel)
  end
  if not g.digits(xp(etaX+1),yp(y1+2),2*(etaW-1),etaValue,C.text,1) then
    txt(etaX+1,y1+3,etaW-1,etaValue,C.text,C.panel)
  end
  txt(netX,y1+5,netW-1,rateText,D.rateColor,C.panel)
  txt(etaX+1,y1+5,etaW-1,D.eta,C.text,C.panel)
  g.rect(xp(netX)+netW*2-1,yp(y1+1),1,14,C.edge)
  txt(x2+2,y1+6,right-4,"HISTORIQUE  /  90 s",C.accent,C.panel)
  local graphTop=y1+8
  local graphBot=heroEnd-2
  local graphLeft=x2+8;local graphRight=x2+right-2
  local gx,gy=xp(graphLeft),yp(graphTop)
  local gw,gh=(graphRight-graphLeft+1)*2,math.max(3,(graphBot-graphTop+1)*3)
  if #D.trend<2 then
    txt(x2+2,graphTop+math.floor((graphBot-graphTop)/2),right-4,"Collecte des donnees...",C.muted,C.panel,"center")
  else
    local low,high=1,0
    for _,s in ipairs(D.trend) do low=math.min(low,s.ratio);high=math.max(high,s.ratio) end
    local lo=math.max(0,math.floor((low-0.01)*20)/20)
    local hi=math.min(1,math.ceil((high+0.01)*20)/20)
    if hi-lo<0.05 then if hi>=1 then lo=math.max(0,hi-0.05) else hi=math.min(1,lo+0.05) end end
    txt(x2+1,graphTop,6,pct(hi),C.muted,C.panel,"right")
    txt(x2+1,graphBot,6,pct(lo),C.muted,C.panel,"right")
    g.rect(gx,gy,gw,gh,C.subtle)
    g.rect(gx,gy+math.floor(gh/2),gw,1,C.track)
    g.rect(gx,gy+gh-1,gw,1,C.track)
    local pts={}
    local last=D.trend[#D.trend].time
    for _,s in ipairs(D.trend) do
      local xx=gx+math.floor((1-clip((last-s.time)/90,0,1))*(gw-1)+0.5)
      local yy=gy+1+math.floor(clip((hi-s.ratio)/(hi-lo),0,1)*(gh-3)+0.5)
      pts[xx]=yy
    end
    local px,py=nil,nil
    -- Surface coloree jusqu'a la ligne, sans extrapoler les donnees manquantes.
    local path={}
    for xx=gx,gx+gw-1 do
      if pts[xx] then
        local yy=pts[xx]
        if px then
          for p=px,xx do
            local q=math.floor(py+(yy-py)*(p-px)/(xx-px)+0.5)
            path[p]=q;g.rect(p,q+1,1,gy+gh-q-1,C.shadow)
          end
        else path[xx]=yy end
        px,py=xx,yy
      end
    end
    local lx,ly
    for xx=gx,gx+gw-1 do
      if path[xx] then
        if lx then
          g.line(lx,ly,xx,path[xx],C.accent)
          g.line(lx,ly-1,xx,path[xx]-1,C.accent)
        else g.rect(xx,path[xx]-1,1,2,C.accent) end
        lx,ly=xx,path[xx]
      end
    end
    txt(graphLeft,heroEnd-1,7,"-90 s",C.muted,C.panel)
    txt(graphRight-9,heroEnd-1,10,"Maintenant",C.muted,C.panel,"right")
  end

  -- Banc de cellules. Sur un grand ecran, batteries verticales en galerie.
  -- Sur un ecran plus court, cartes horizontales et pagination si necessaire.
  local sectionY=heroEnd+2
  local gridY=sectionY+2
  local gridH=h-gridY
  local items={}
  for _,c in ipairs(D.cells) do items[#items+1]=c end
  for _,name in ipairs(D.errors) do items[#items+1]={label=D.cellLabel(name),failed=true} end
  local totalItems=#items
  local tallCapacity=math.max(1,math.floor((W+1)/11))
  local tall=w>=82 and gridH>=12 and totalItems<=tallCapacity
  local cols,rows
  if tall then cols=totalItems;rows=1
  else
    cols=math.min(totalItems,math.max(1,math.floor((W+1)/18)))
    rows=math.max(1,math.floor((gridH+1)/6))
    rows=math.min(rows,math.ceil(totalItems/cols))
  end
  local per=math.max(1,cols*rows)
  local pg,pgs=D.pages(per,totalItems)
  local section="CELLULES   /   "..#D.cells.." CONNECTEES"
  txt(2,sectionY,w-3,section,C.accent)
  if pgs>1 then txt(w-26,sectionY,25,"Page "..pg.."/"..pgs.."  N / Toucher",C.muted,C.bg,"right") end
  local ch=math.floor((gridH-rows+1)/rows)
  local countPage=math.min(per,totalItems-(pg-1)*per)
  for row=1,rows do
    local used=math.min(cols,countPage-(row-1)*cols)
    if used<=0 then break end
    -- La derniere rangee occupe la largeur complete (pas de trou noir).
    local base=math.floor((W-used+1)/used)
    local extra=(W-used+1)%used
    for col=1,used do
      local i=(pg-1)*per+(row-1)*cols+col
      local c=items[i]
      local cw=base+(col<=extra and 1 or 0)
      local x=x1+(col-1)*(base+1)+math.min(col-1,extra)
      local y=gridY+(row-1)*(ch+1)
      panel(x,y,cw,ch)
      local cr=not c.failed and D.percent(c.energy,c.capacity) or 0
      local color=c.failed and C.bad or charge(cr)
      txt(x+1,y+1,cw-2,c.label,C.text,C.panel,"center")
      if tall then
        local px=xp(x)
        local py=yp(y)
        local ww=cw*2
        local bodyW=math.min(16,ww-8)
        local bx=px+math.floor((ww-bodyW)/2)
        local by=py+9
        local bh=math.min(24,ch*3-25)
        -- Batterie dessinee avec contour et borne, remplissage depuis le bas.
        g.round(bx+math.floor((bodyW-6)/2),by-3,6,3,1,color)
        g.outline(bx,by,bodyW,bh,3,color,C.track)
        local innerH=bh-4
        local amount=math.floor(innerH*cr+0.5)
        if amount>0 then
          g.round(bx+2,by+bh-2-amount,bodyW-4,amount,1,color)
        end
        local value=c.failed and "OFF" or ((cr>=1 and 100 or math.min(99,math.floor(cr*100+0.5))).."%")
        if not g.digits(px+2,by+bh+2,ww-4,value,color,1,"center") then
          txt(x+1,y+ch-4,cw-2,c.failed and "HORS LIGNE" or pct(cr),color,C.panel,"center")
        end
        if c.failed then
          txt(x+1,y+ch-2,cw-2,"Inaccessible",C.bad,C.panel,"center")
        else
          local function short(v)
            return (fmt(v):gsub("(%d+%.%d-)0+([kMGTP])","%1%2"):gsub("%.(%a)","%1"))
          end
          local amounts=short(c.energy).."/"..short(c.capacity)
          if #amounts+3<=cw-2 then amounts=amounts.." FE" end
          if #amounts>cw-2 then amounts=fmt(c.energy).." FE" end
          txt(x+1,y+ch-2,cw-2,amounts,C.text,C.panel,"center")
        end
      else
        local bw=math.max(5,cw-4)
        local bx=xp(x+2);local by=yp(y+ch-2)+1
        if c.failed then txt(x+1,y+2,cw-2,"Inaccessible",C.bad,C.panel,"center")
        else
          txt(x+1,y+2,cw-2,pct(cr).." / "..fmt(c.energy),color,C.panel,"center")
          if ch>=6 then txt(x+1,y+3,cw-2,"Cap. "..fmt(c.capacity).." FE",C.muted,C.panel,"center") end
        end
        g.round(bx,by,bw*2,2,1,C.track)
        if cr>0 then g.rect(bx,by,math.max(1,math.floor(bw*2*cr+0.5)),2,color) end
      end
    end
  end
  -- Pied : etat de la mesure et avertissements API, jamais de donnees fictives.
  local footer=#D.errors>0 and ("PARTIEL : "..#D.errors.." cellule(s) inaccessible(s)") or D.saturated and "ATTENTION : limite API possible" or ("AUTO  /  "..#D.cells.." cellules  /  Actualise 1s")
  txt(2,h,w-11,footer,statusCol,C.bg)
  txt(w-8,h,7,D.version,C.muted,C.bg,"right")
  g.finish()
end
return UI

end)()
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
