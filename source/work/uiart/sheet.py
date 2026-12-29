import sys,glob,os
from PIL import Image
fs=sorted(glob.glob(sys.argv[1])); W=1500; S=Image.new('RGB',(W,int(sys.argv[3])),'#7d9a6a'); x=y=rh=0; k=float(sys.argv[4]) if len(sys.argv)>4 else 1
for f in fs:
    im=Image.open(f).convert('RGBA'); im=im.resize((max(1,int(im.width*k)),max(1,int(im.height*k))))
    if x+im.width>W: x=0; y+=rh+6; rh=0
    S.paste(im,(x,y),im); x+=im.width+6; rh=max(rh,im.height)
S.save(sys.argv[2])
