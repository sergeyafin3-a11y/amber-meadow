import numpy as np, math, random
from PIL import Image, ImageDraw
R=random.Random(5); S=1024; out=Image.new('RGBA',(1024,1024),(150,150,150,0))
def leafpoly(x,y,a,l,w,pt=1.0):
    P=[]
    for i in range(9): t=i/8; r=math.sin(t**.8*math.pi)**.8*w/2; P.append((t*l,r))
    for i in range(8,-1,-1): t=i/8; r=math.sin(t**.8*math.pi)**.8*w/2; P.append((t*l,-r))
    c,s=math.cos(a),math.sin(a); return [(x+p*c-q*s,y+p*s+q*c) for p,q in P]
def leaf(d,x,y,a,l,w,t,rib=True):
    P=leafpoly(x,y,a,l,w); g=int(t); d.polygon(P,fill=(g,g,g,255)); e=int(t*.55); d.line(P+[P[0]],fill=(e,e,e,255),width=max(3,int(w*.07)))
    if rib:
        c,s=math.cos(a),math.sin(a); k=int(min(255,t*1.25)); d.line([(x+l*.1*c,y+l*.1*s),(x+l*.85*c,y+l*.85*s)],fill=(k,k,k,255),width=max(2,int(w*.08)))
def blade(d,x,y,a,l,w,t,curve):
    L=[];Q=[];n=8
    for i in range(n+1):
        u=i/n; an=a+curve*u*u; px=x+math.cos(an)*l*u; py=y-math.sin(an)*l*u; ww=w*(1-u)**.7/2+1; L.append((px-math.sin(an)*ww,py-math.cos(an)*ww)); Q.append((px+math.sin(an)*ww,py+math.cos(an)*ww))
    g=int(t); d.polygon(L+Q[::-1],fill=(g,g,g,255)); e=int(t*.6); d.line(Q,fill=(e,e,e,255),width=4); return px,py,an
def cell(i,fn):
    im=Image.new('RGBA',(S,S),(150,150,150,0)); d=ImageDraw.Draw(im); fn(d); a=np.array(im)[...,3]/255.; g=np.array(im)[...,0]/255.
    # расплывание цвета под прозрачным краем
    from scipy.ndimage import gaussian_filter as G
    b=a.copy(); f=G(g*a,14)/np.maximum(G(a,14),1e-3); far=G(a,14)<.01; f[far]=.58; g=np.where(a>.5,g,f)
    im=Image.fromarray((np.dstack([g,g,g,a])*255).astype('u1')).resize((236,236),Image.LANCZOS); bg=Image.new('RGBA',(256,256),(148,148,148,0)); bg.paste(im,(10,18)); out.paste(bg,((i%4)*256,(i//4)*256))
def clump(n,l,w,rr,k=1.):
    def f(d):
        for i in range(n):
            u=1-i/n; r=rr*math.sqrt(u)*(.85+.3*R.random()); a=R.random()*7; x=512+math.cos(a)*r; y=512+math.sin(a)*r*.92
            aa=math.atan2(y-512,x-512)+R.uniform(-.9,.9) if r>60 else R.random()*7
            leaf(d,x-math.cos(aa)*l*.5,y-math.sin(aa)*l*.5,aa,l*R.uniform(.75,1.15),w*R.uniform(.8,1.15),R.uniform(105,150)+75*(1-u)*k+ (512-y)*.05)
    return f
def pine(d):
    for s in range(5):
        a0=math.radians(-90+(s-2)*34)+R.uniform(-.1,.1); L=430-abs(s-2)*60; x0,y0=512,900
        for i in range(34):
            u=i/33; x=x0+math.cos(a0)*L*u*1.8*.98; y=y0+math.sin(a0)*L*u*1.8; l=150*(1-u*.55)
            for sd in(-1,1): blade(d,x,y,-(a0+sd*R.uniform(.55,.95)),l*R.uniform(.8,1.1),20,R.uniform(95,150)+60*u,0)
def birchc(d):
    for s in range(7):
        x=512+(s-3)*105+R.uniform(-30,30); y=130+R.uniform(0,110); d.line([(512,90),(x,y)],fill=(90,90,90,255),width=6); xx=x
        n=9
        for i in range(n):
            y2=y+i*82; xx+=R.uniform(-14,14); d.line([(xx,y2-82 if i else y),(xx,y2)],fill=(95,95,95,255),width=5)
            if y2>930: break
            for sd in(-1,1): leaf(d,xx,y2,math.pi/2+sd*R.uniform(.4,1.0),R.uniform(80,110),R.uniform(50,66),R.uniform(110,200))
def grass(n,ln,w,sp,ear=None):
    def f(d):
        for i in range(n):
            x=512+R.uniform(-150,150); a=math.pi/2-(x-512)/150*sp+R.uniform(-.14,.14); l=ln*R.uniform(.55,1.05); t=R.uniform(110,205)
            px,py,an=blade(d,x,1010,a,l,w*R.uniform(.7,1.2),t,-(x-512)/150*sp*1.2+R.uniform(-.3,.3))
            if ear and R.random()<ear[0]: ear[1](d,px,py,an)
    return f
def wheatear(d,x,y,a):
    for k in range(9):
        u=k*22
        for sd in(-1,1): leaf(d,x+math.cos(a)*u-0,y-math.sin(a)*u,-(a+sd*.42),64,28,R.uniform(170,235),False)
    for sd in(-.25,-.1,.1,.25): blade(d,x+math.cos(a)*150,y-math.sin(a)*150,a+sd,120,7,190,0)
def cattail(d,x,y,a):
    c,s=math.cos(a),-math.sin(a); d.line([(x-c*10,y-s*10),(x+c*140,y+s*140)],fill=(70,70,70,255),width=46); d.line([(x+c*140,y+s*140),(x+c*190,y+s*190)],fill=(130,130,130,255),width=8)
def daisies(d):
    for i in range(7):
        x=R.uniform(230,800);y=R.uniform(170,560); px=512+(x-512)*.3; d.line([(px,1010),((px+x)/2+R.uniform(-20,20),(1010+y)/2),(x,y)],fill=(80,80,80,255),width=12)
def weed(d):
    for i in range(16):
        a=math.radians(R.uniform(12,168)); l=R.uniform(300,620)*(.6+.4*math.sin(a)); x,y=512+R.uniform(-40,40),1000
        leaf(d,x,y,-a,l,R.uniform(70,110),R.uniform(100,200))
def oak(d):
    # округлые крупные листья, реже
    clump(30,200,130,330)(d)
def straw(d):
    for i in range(120):
        x=512+R.uniform(-330,330); y=512+R.uniform(-330,330)*.9; a=R.gauss(0,.5); l=R.uniform(220,460); blade(d,x-math.cos(a)*l/2,y+math.sin(a)*l/2,a,l,14,R.uniform(120,235),R.uniform(-.3,.3))
def fern(d):
    for i in range(9):
        a=math.radians(20+i*17.5+R.uniform(-5,5)); l=620*(.65+.35*math.sin(a)); blade(d,512,1000,a,l,14,120,0)
        for k in range(3,16):
            u=k/16; x=512+math.cos(a)*l*u;y=1000-math.sin(a)*l*u
            for sd in(-1,1): leaf(d,x,y,-(a+sd*.9),150*(1-u)+35,34,R.uniform(110,200),False)
cell(0,clump(64,150,86,370)); cell(1,clump(52,170,92,360)); cell(2,oak); cell(3,clump(90,115,62,380))
cell(4,pine); cell(5,pine); cell(6,birchc); cell(7,birchc)
cell(8,grass(26,900,34,.55)); cell(9,grass(34,640,30,.8)); cell(10,grass(20,720,20,.32,(.85,wheatear))); cell(11,grass(18,780,34,.3,(.3,cattail)))
cell(12,fern); cell(13,straw); cell(14,weed); cell(15,clump(36,190,60,340))
import os; out.save(os.path.expanduser('~/work/props/art/tex/leaf.png'),optimize=True)
bg=Image.new('RGBA',(1024,1024),(90,120,60,255)); bg.alpha_composite(out); bg.convert('RGB').save('/tmp/leaf_prev.png')
