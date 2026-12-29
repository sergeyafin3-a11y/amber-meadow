import glob,os,sys,io
from fontTools.ttLib import TTFont
from PIL import Image,ImageDraw,ImageFont
B=os.path.expanduser('~/dl/fonts/x'); names=sorted(os.listdir(B))
im=Image.new('RGB',(1500,len(names)*42//1+20),'#f3e6c8'); d=ImageDraw.Draw(im); y=6
ex={}
for n in names:
    fs=glob.glob(f'{B}/{n}/files/{n}-cyrillic-400-normal.woff') or glob.glob(f'{B}/{n}/files/{n}-cyrillic-*-normal.woff')
    if not fs: d.text((5,y),n+' NO CYR',fill='red'); y+=42; continue
    f=TTFont(fs[0]); f.flavor=None; b=io.BytesIO(); f.save(b); b.seek(0)
    ft=ImageFont.truetype(b,30); d.text((5,y),n,fill='#884422'); d.text((190,y),'Янтарный луг. Рябинка, подружись с лошадью; дочь Ёжик съел ещё щит',font=ft,fill='#3a2a20'); y+=42
im.save(sys.argv[1])
