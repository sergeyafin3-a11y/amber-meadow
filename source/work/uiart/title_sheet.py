import glob,os,io
from fontTools.ttLib import TTFont
from PIL import Image,ImageDraw,ImageFont
B=os.path.expanduser('~/dl/fonts/x'); 
c=[('podkova',800),('podkova',700),('kurale',400),('gabriela',400),('yeseva-one',400),('alice',400),('vollkorn',900),('alegreya',900),('lobster',400),('ruslan-display',400),('kelly-slab',400),('underdog',400),('playpen-sans',800),('shantell-sans',800),('neucha',400),('balsamiq-sans',700),('merienda',800),('el-messiri',700)]
im=Image.new('RGB',(1500,900),'#f3e6c8'); d=ImageDraw.Draw(im)
i=0
for n,w in c:
    p=f'{B}/{n}/files/{n}-cyrillic-{w}-normal.woff'
    if not os.path.exists(p): print('no',n,w); continue
    f=TTFont(p); f.flavor=None; b=io.BytesIO(); f.save(b); b.seek(0); ft=ImageFont.truetype(b,70)
    x,y=(i%2)*750+10,(i//2)*98+4; d.text((x,y),n,fill='#c33'); d.text((x+10,y+8),'Янтарный луг',font=ft,fill='#3a2a20'); i+=1
im.save(os.path.expanduser('~/work/out/title.png'))
