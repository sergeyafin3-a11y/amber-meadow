import numpy as np, math, random, os
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as G
R=random.Random(3); S=1024
def wrap(d,P,g,line=0):
    for ox in(-S,0,S):
        for oy in(-S,0,S):
            Q=[(x+ox,y+oy) for x,y in P]
            if max(q[0] for q in Q)<0 or min(q[0] for q in Q)>S or max(q[1] for q in Q)<0 or min(q[1] for q in Q)>S: continue
            if line: d.line(Q,fill=g,width=line)
            else: d.polygon(Q,fill=g)
def dabs(n,l,w,am,lo,hi,base=None):
    im=Image.new('L',(S,S),128) if base is None else base; d=ImageDraw.Draw(im)
    for i in range(n):
        x,y=R.random()*S,R.random()*S; a=R.gauss(0,am); L=l*R.uniform(.5,1.3); W=w*R.uniform(.5,1.3); cv=R.uniform(-.25,.25); P=[];Q=[]
        for k in range(9):
            t=k/8; an=a+cv*t; px=x+math.cos(an)*L*t; py=y+math.sin(an)*L*t; ww=W/2*(math.sin((t*.86+.09)*math.pi)**.6)*R.uniform(.82,1.1); P.append((px-math.sin(an)*ww,py+math.cos(an)*ww)); Q.append((px+math.sin(an)*ww,py-math.cos(an)*ww))
        wrap(d,P+Q[::-1],int(R.uniform(lo,hi)))
    return im
def noise(sx,sy,seed):
    n=np.random.RandomState(seed).normal(size=(S,S)); n=G(n,(sy,sx),mode='wrap'); return n/n.std()
r=dabs(420,300,90,.5,70,190); r=dabs(500,170,44,.6,60,200,r); r=np.array(r)/255.; r=G(r,1.4,mode='wrap')*.55+G(r,9,mode='wrap')*.45
r=(r-r.mean())/r.std()*.17+.5+noise(60,40,1)*.05
g=noise(90,1.6,2)*.6+noise(160,5,3)*.8+noise(30,.9,4)*.35; g=g/g.std(); g=.5+np.tanh(g*.8)*.3
b=dabs(2600,150,7,.45,40,230); b=dabs(900,110,6,.9,150,250,b); b=G(np.array(b)/255.,.8,mode='wrap'); b=(b-b.mean())/b.std()*.2+.5
a=(np.clip(np.dstack([r,g,b]),0,1)*255).astype('u1'); Image.fromarray(a).resize((512,512),Image.LANCZOS).save(os.path.expanduser('~/work/props/art/tex/leaf_strokes.png'))
Image.fromarray(np.hstack([a[...,i] for i in range(3)])).resize((1536,512)).save('/tmp/str.png')
