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
