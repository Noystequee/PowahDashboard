# Affiche les vrais octets de blit du simulateur; les glyphes texte sont approches.
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
pal={k:('#'+v) for k,v in (l.split('\t') for l in Path('palette.tsv').read_text().splitlines())}
defaults=['f0f0f0','f2b233','e57fd8','99b2f2','dede6c','7fcc19','f2b2cc','4c4c4c','999999','4c99b2','b266e5','3366cc','7f664c','57a64e','cc4c4c','111111']
for i,v in enumerate(defaults): pal.setdefault(format(i,'x'),'#'+v)
rows=[tuple(l.decode('latin1').split('\t')) for l in Path('preview.tsv').read_bytes().split(b'\n') if l]
cw,ch=10,15
im=Image.new('RGB',(len(rows[0][0])*cw,len(rows)*ch),'black');d=ImageDraw.Draw(im)
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf',12)
for y,(s,fg,bg) in enumerate(rows):
    for x,(c,f,b) in enumerate(zip(s,fg,bg)):
        px,py=x*cw,y*ch
        d.rectangle((px,py,px+cw-1,py+ch-1),fill=pal[b])
        if 128<=ord(c)<=159:
            mask=ord(c)-128
            for i in range(5):
                if mask&(1<<i):
                    dx,dy=i%2,i//2
                    d.rectangle((px+dx*5,py+dy*5,px+dx*5+4,py+dy*5+4),fill=pal[f])
        elif c!=' ':
            d.text((px+1,py+1),c,font=font,fill=pal[f])
im.save(sys.argv[1] if len(sys.argv)>1 else 'preview.png')
