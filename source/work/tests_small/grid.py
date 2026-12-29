import sys; from PIL import Image
o,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); f=[Image.open(p).convert('RGB') for p in sys.argv[4:]]
h=int(w*f[0].height/f[0].width); r=-(-len(f)//c); g=Image.new('RGB',(c*w,r*h))
for i,m in enumerate(f): g.paste(m.resize((w,h)),((i%c)*w,(i//c)*h))
g.save(o,quality=88)
