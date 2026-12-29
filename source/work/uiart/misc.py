import os,sys,io
from paint import *
from icons import _shoe,leaf,star,Sub,D as IC
from PIL import ImageFont
O=os.path.expanduser('~/work/uiart/out/kit'); F=os.path.expanduser('~/work/uiart/out/fonts/')
def go(name):
    r=G[name](); 
    if r is not None: r.save(f'{O}/{name}.png',optimize=True); print(name,r.size)
def hoop():
    c=Cv(640,unit=6.4,seed=4); m=c.mask([ell(50,50,47,47,n=160)])-c.mask([ell(50,50,40.5,40.5,n=160)]); c.fill(np.clip(m,0,1),'c79352',r=4,hi=.8,strokes=20,sa=.3)
    m=c.mask([ell(50,50,47,47,n=160)])-c.mask([ell(50,50,45,45,n=160)]); c([(44,1),(56,1),(57,9),(43,9)],'b8894a',r=3); c(ell(50,4.5,2.4,2.4),'e9c46a',r=2,ink=.8); c(stroke([(50,2),(50,7)],1.4),'8f98a3',ink=.5)
    c.shadow(.4,(.6,1.2),1.1); return c.img(400)
def hoop_bg(): # небо и луг, вышитые на ткани
    c=Cv(560,unit=5.6,seed=8); R=ell(50,50,49,49,n=120); m=c.mask([R])
    c.fill(m,'b9cfd0',ink=0,sh=0,hi=0); c(curve([(-10,64),(20,56),(50,62),(80,54),(110,62),(110,110),(-10,110)]),'dcc07a',ink=.35,clip=m,strokes=-10,sa=.3); c(curve([(-10,78),(30,72),(70,79),(110,72),(110,110),(-10,110)]),'c9a24e',ink=.3,clip=m,strokes=8,sa=.35)
    for x,y in [(24,24),(66,18),(80,32)]: c([ell(x,y,9,4),ell(x+6,y-2,7,4),ell(x-7,y+1,6,3)],'f6ecd6',ink=0,clip=m,sh=.1)
    w=(np.sin(c.xx*2.2)*.03+np.sin(c.yy*2.2)*.03+1); c.c*=w[...,None]; return c.img(320)
def round_mask():
    y,x=np.mgrid[0:256,0:256]; a=sm(125,122,np.hypot(x-127.5,y-127.5)); im=np.ones((256,256,4)); im[...,3]=a; return Image.fromarray((im*255).astype(np.uint8),'RGBA')
def peg():
    c=Cv(420,700,unit=7,seed=5); c([(16,4),(28,4),(29,60),(27,94),(20,94),(17,60)],'c99a5c',strokes=88,sa=.4,r=5); c([(32,6),(44,5),(43,60),(40,94),(33,94),(31,60)],'d6aa6c',strokes=88,sa=.4,r=5)
    for y in (40,44.5,49): c(stroke([(14,y),(30,y+1.4),(46,y)],3),'8f98a3',r=1.6,ink=.8)
    c.shadow(.4,(1,1.6),1.2); return c.img((72,120))
def rope():
    w,h=512,48; L=32; x=np.arange(w*2)[None,:].astype(np.float32); y=np.arange(h*2)[:,None].astype(np.float32); X=x/2; Y=(y/2-h/2)
    R=13+1.2*np.abs(np.sin((X-Y*.9)*np.pi/L*1)); d=R-np.abs(Y); ph=((X-Y*.95-np.abs(Y)*0)/L)%1.; sh=np.sin(ph*np.pi); rng=np.random.default_rng(3); f=tile_(pnoise(h*2,w*2,.8,5,rng))-.5
    C=hexc('d0a765')*(.62+.5*sh+f*.55)[...,None]; C=C*(1-.35*sm(-2,11,Y))[...,None]; C=C+(hexc('4a2f20')-C)*(sm(.10,.03,np.minimum(ph,1-ph))*.8)[...,None]; C=C+(hexc('3a241a')-C)*sm(2.6,1.2,d)[...,None]
    a=np.broadcast_to(sm(-.5,.7,d),(h*2,w*2)); im=np.concatenate([np.clip(C,0,1),a[...,None]],2); return Image.fromarray((im*255).astype(np.uint8),'RGBA').resize((w,h),Image.LANCZOS)
def tile_(a): return a
def stitches():
    c=Cv(512,24,unit=1,seed=2,wob=.0)
    for i in range(16): c(stroke([(i*32+5,12),(i*32+24,12)],4.4,4.4,smooth=False),'b5533c',ink=0,sh=.2,r=3,wash=.3)
    return c.img((512,24))
def seal():
    c=Cv(600,seed=12); c(curve([(50+math.cos(a)*(43+3.5*math.sin(a*3+1)+2*math.cos(a*5)),50+math.sin(a)*(43+3*math.cos(a*4))) for a in np.linspace(0,2*math.pi,16,endpoint=False)]),'a8322a',r=8,hi=.9)
    c(ell(50,50,31,31),'97291f',r=5,hi=.2,ink=.6,sh=.7); _shoe(c,50,51,17,19,6.5,'c2453a',holes=False); c.shadow(.4); return c.img(170)
def key():
    c=Cv(480,seed=14,wob=.25); r=lambda x0,y0,x1,y1,k:[(x,y) for cx,cy,a in [(x1-k,y1-k,0),(x0+k,y1-k,90),(x0+k,y0+k,180),(x1-k,y0+k,270)] for x,y in [(cx+k*math.cos(math.radians(a+t)),cy+k*math.sin(math.radians(a+t))) for t in range(0,91,15)]]
    c(r(8,8,92,94,18),'a9743d',r=6); c(r(11,8,89,82,16),'f7ead0',r=9,ink=.7,sh=.35,hi=.4); c.shadow(.35,(0,2),1.6); return c.img(112)
def bead():
    c=Cv(400,seed=15); c(ell(50,50,40,40),'b5533c',r=16,hi=.9); c(ell(50,50,9,9),'5a2318',ink=.6,sh=0); c.shadow(.4); return c.img(76)
def box():
    c=Cv(400,seed=16); c([(12,14),(88,10),(90,88),(10,90)],'a9743d',r=6,strokes=0,sa=.3); c([(22,24),(79,21),(80,78),(21,79)],'f4e4c0',r=5,ink=.8,sh=.5,hi=0); c.shadow(.3); return c.img(80)
def box_on():
    c=Cv(400,seed=16); c([(12,14),(88,10),(90,88),(10,90)],'a9743d',r=6,strokes=0,sa=.3); c([(22,24),(79,21),(80,78),(21,79)],'f4e4c0',r=5,ink=.8,sh=.5,hi=0); IC['check'](Sub(c,14,4,.82)); c.shadow(.3); return c.img(80)
def bar_fill():
    r=np.random.default_rng(6); h,w=40,400; g=pnoise(h,w,3,12,r)-.5; f=pnoise(h,w,1,2,r)-.5; y=np.linspace(0,1,h)[:,None]; v=np.clip(.86+g*.35+f*.12+.16*sm(.35,.1,y)-.22*sm(.6,1,y),0,1); a=np.ones_like(v); im=np.stack([v,v,v,a],2); return Image.fromarray((im*255).astype(np.uint8),'RGBA')
def day_hills():
    W,H=880,300; c=Cv(W,H,unit=3,seed=21); w=W/3
    c(curve([(-10,70),(30,54),(70,62),(120,42),(170,58),(220,48),(300,62),(310,120),(-10,120)]),'a9b3c4',ink=0,sh=0,strokes=-8)
    c(curve([(-10,80),(40,66),(100,74),(150,62),(210,72),(260,60),(310,72),(310,120),(-10,120)]),'c9a869',ink=.35,sh=.1,strokes=-6,sa=.35)
    for x,s,cc in [(26,1,'7f8a48'),(38,.7,'98893f'),(262,1.1,'8a7f42'),(248,.8,'a8803a'),(272,.7,'7f8a48')]:
        c(stroke([(x,82),(x,70)],2),'6b4427',ink=.4); c([ell(x,66,8*s,8*s),ell(x-5*s,69,5*s,5*s),ell(x+5*s,68,6*s,5*s)],cc,r=5,ink=.6)
    c([(196,60),(212,48),(228,60),(228,84),(196,84)],'a8402f',r=4,strokes=90,sa=.3); c(stroke([(192,62),(202,52),(212,46),(222,52),(232,62)],3.4),'5f6f80',ink=.7); c([(206,68),(218,68),(218,84),(206,84)],'5a2a20',ink=.7)
    c(curve([(-10,86),(60,80),(140,87),(220,81),(310,86),(310,120),(-10,120)]),'d6a848',ink=.4,sh=.1,strokes=-4,sa=.4)
    for x in range(8,190,18): c([(x-1.6,76),(x,74),(x+1.6,76),(x+1.6,92),(x-1.6,92)],'8a5a34',r=2,ink=.7)
    for y in (80,86): c(stroke([(-4,y),(60,y+.8),(130,y-.5),(182,y+.6)],2.2),'a06c3c',r=1.5,ink=.6)
    return c.img((440,150))
def day_frame(): # рамка-дощечка с окном, края рваные
    import panels as P
    return None
def marker():
    c=Cv(560,seed=31); c(curve([(50,3),(66,24),(83,42),(86,62),(74,84),(50,93),(26,84),(14,62),(17,42),(34,24)],8),'b5432f',r=10,hi=.7); c(ell(50,60,26,26),'f7ead0',ink=.7); _shoe(c,50,61,16,18,8,'d9952f'); c.shadow(.5,(0,2),2.0,'2e1c16'); return c.img(160)
def pin(): # сюжетная точка на карте
    c=Cv(400,seed=33); c(curve([(50,96),(30,62),(18,38),(30,14),(50,6),(70,14),(82,38),(70,62)],8),'b5342a',r=12,hi=.8); c(ell(50,37,13,13),'f7ead0',ink=.8); c.shadow(.4); return c.img(84)
def me_pin():
    c=Cv(400,seed=34); c(ell(50,50,42,42),'f7ead0',r=6); c(curve([(50,14),(76,74),(50,62),(24,74)],4),'3f6c94',r=9,hi=.6); c.shadow(.4); return c.img(84)
def garland():
    W=1200; c=Cv(W,300,unit=3,seed=41); w=W/3
    f=lambda x:18+34*(1-((x%100-50)/50)**2)
    pts=[(x,f(x)) for x in range(0,401,4)]; c(stroke(pts,2.2,smooth=False,cap=False),'6b4427',ink=.4,r=1)
    cols=['b5342a','e0a63a','4f7596','6f8a4f','f3e6c8']
    for i,x in enumerate(range(10,396,18)):
        y=f(x); c([(x-7,f(x-7)),(x+7,f(x+7)),(x,y+22)],cols[i%5],r=4,ink=.8,strokes=80,sa=.14)
    c.shadow(.3); return c.img((800,200))
def ribbon(): # праздничная лента для зимней коллекции (9-патч)
    c=Cv(1000,200,unit=2,seed=43); w=500
    c([(4,30),(70,30),(70,86),(4,86),(20,58)],'8f2a22',r=6); c([(496,30),(430,30),(430,86),(496,86),(480,58)],'8f2a22',r=6)
    c([(48,14),(452,14),(452,74),(48,74)],'b5342a',r=8,strokes=0,sa=.12); c(stroke([(50,20),(450,20)],1.6,smooth=False,cap=False),'f0cf86',ink=0); c(stroke([(50,68),(450,68)],1.6,smooth=False,cap=False),'f0cf86',ink=0)
    c.shadow(.35,(1,3),2); return c.img((600,120))
def banner(): # льняная лента заголовков
    c=Cv(1000,200,unit=2,seed=44)
    c([(4,30),(70,30),(70,90),(4,90),(20,60)],'94502f',r=6); c([(496,30),(430,30),(430,90),(496,90),(480,60)],'94502f',r=6)
    c([(48,12),(452,12),(452,76),(48,76)],'b9653c',r=8,strokes=0,sa=.12)
    for y in (18.5,69.5):
        for i in range(52,450,10): c(stroke([(i,y),(i+6,y)],1.8,1.8,smooth=False),'f3deae',ink=0,sh=0)
    c.shadow(.35,(1,3),2); return c.img((600,120))
def vignette():
    y,x=np.mgrid[0:180,0:320]; d=np.hypot((x-159.5)/160,(y-89.5)/90)/1.414; a=sm(.55,1.05,d); im=np.zeros((180,320,4)); im[...,:3]=hexc('2a1620'); im[...,3]=a; return Image.fromarray((im*255).astype(np.uint8),'RGBA')
def title_():
    W,H=1640,820; c=Cv(W,H,unit=1,seed=51,wob=.0); u=1
    c.dx=(pnoise(H,W,16,16,c.rng)-.5)*9+(pnoise(H,W,5,5,c.rng)-.5)*4; c.dy=(pnoise(H,W,16,16,c.rng)-.5)*9+(pnoise(H,W,5,5,c.rng)-.5)*4
    c.big=pnoise(H,W,60,60,c.rng); c.mid=pnoise(H,W,16,16,c.rng); c.fine=pnoise(H,W,2.5,2.5,c.rng)
    L=Image.new('L',(W,H),0)
    def word(t,size,cx,base,arc,rots,scale=None):
        f=ImageFont.truetype(F+'Podkova-ExtraBold.ttf',size); xs=[f.getlength(t[:i]) for i in range(len(t)+1)]; tot=xs[-1]
        for i,ch in enumerate(t):
            k=(scale or {}).get(i,1); f2=ImageFont.truetype(F+'Podkova-ExtraBold.ttf',int(size*k)); g=Image.new('L',(int(size*2.4),int(size*2.4)),0); ImageDraw.Draw(g).text((size*1.2,size*1.5),ch,font=f2,fill=255,anchor='ms')
            x=cx-tot/2+(xs[i]+xs[i+1])/2; q=(x-cx)/(tot/2); y=base+arc*q*q; g=g.rotate(-q*arc*.10*2.2+rots[i%len(rots)],resample=Image.BICUBIC,center=(size*1.2,size*1.2))
            L.paste(255,(int(x-size*1.2),int(y-size*1.5)),g)
    word('Янтарный',300,820,350,40,[-2,1,-1,2,-1,1,-2,2],{0:1.16}); word('луг',330,850,640,-14,[-3,2,-2])
    m=np.asarray(L,np.float32)/255; m=nd.map_coordinates(m,[c.yy+c.dy,c.xx+c.dx],order=1); S=m
    d=nd.distance_transform_edt(S<.5); out=sm(27,24,d); inner=sm(12,9.5,d)
    # колосья по бокам слова "луг"
    def wheat(x,y,s,fl):
        k=Sub_(c,x,y,s,fl); pts=[(0,60),(30,52),(66,40),(104,20)]; k(stroke(pts,4,2.4),'9a7a34',ink=.8,r=2)
        q=curve(pts,14,False)
        for i in range(12,len(q),4):
            X,Y=q[i]; 
            for sd in (-1,1): k(ell(X+2,Y+sd*7,11,5,-22+sd*32),['e8b84e','d99a34'][i//4%2],r=5,ink=1.,hi=.7)
        k(ell(112,15,11,5,-28),'f0c968',r=5,ink=1.)
    dark=hexc('3b2018'); C=dark
    def comp(col,a):
        c.c[:]=col*a[...,None]+c.c*(1-a)[...,None]; c.a[:]=a+c.a*(1-a)
    wheat(545,560,2.6,-1); wheat(1140,560,2.6,1)
    comp(np.broadcast_to(dark,(H,W,3)),out); comp(np.broadcast_to(hexc('fbeccb')*1.0,(H,W,3))*(1-.12*(c.mid-.5))[...,None],inner*(1-0))
    gy=np.clip((c.yy-120)/560,0,1); lo=hexc('b5532a'); mi=hexc('e09a34'); hi=hexc('f8d06a')
    yw=np.where(c.yy<400,(c.yy-130)/260,(c.yy-440)/250); yw=np.clip(yw+(c.mid-.5)*.5+(c.fine-.5)*.15,0,1)
    B=np.where((yw<.5)[...,None],hi+(mi-hi)*(yw/.5)[...,None],mi+(lo-mi)*((yw-.5)/.5)[...,None]); B=B*(1+(c.dirn(0,60,3)-.5)*.35+(c.fine-.5)*.12)[...,None]
    din=nd.distance_transform_edt(S>.5); B=B*(1-.42*sm(9,3,din))[...,None]; g=nd.gaussian_filter(S,5); sy=np.gradient(g,axis=0); B=B+(np.array([1,.95,.75])-B)*(sm(.02,.07,sy)*.55)[...,None]
    comp(np.clip(B,0,1),sm(.35,.65,S)); 
    c.a=np.clip(c.a,0,1); g=nd.gaussian_filter(nd.shift(c.a,(14,4),order=1),12)*.45; s2=hexc('2a1620'); c.c+=s2*(g*(1-c.a))[...,None]; c.a+=g*(1-c.a)
    return c.img((1000,500))
class Sub_:
    def __init__(s,c,x,y,k,f): s.c,s.x,s.y,s.k,s.f=c,x,y,k,f
    def __call__(s,shp,col,**k):
        T=lambda p:[(s.x+a*s.k*s.f,s.y+b*s.k) for a,b in p]; k['r']=k.get('r',6)*s.k; q=T(shp) if not isinstance(shp[0],list) else [T(a) for a in shp]
        o=s.c.u; ink=k.pop('ink',1); return s.c(q,col,ink=ink*2.6,**k)
def smudge():
    r=np.random.default_rng(9); W,H=520,96; n=pnoise(H,W,3,40,r)-.5; m=pnoise(H,W,9,9,r)-.5; y,x=np.mgrid[0:H,0:W].astype(float)
    dy=np.minimum(y,H-1-y)-13+n*13+m*8; dx=np.minimum(x,W-1-x)-30+n*60+m*20; a=sm(0,9,dy)*sm(0,26,dx)*(.80+n*.5); im=np.zeros((H,W,4)); im[...,:3]=hexc('2e1a16'); im[...,3]=np.clip(a,0,1); return Image.fromarray((im*255).astype(np.uint8),'RGBA')
def frame():
    import panels as P
    w,h,mx,my=520,220,110,70; P.wood('_f',w,h,mx,my,'b07a42',71,planks=1,nails=False,rad=16); im=np.asarray(Image.open(O+'/_f.png')).astype(np.float32)/255; os.remove(O+'/_f.png')
    t=P.T(w,h,mx,my,72); d=t.rect(38,14,44)+t.n(9)*7; C=im[...,:3].copy(); a=im[...,3].copy(); C=P.mix(C,hexc('2e1c16'),sm(-6,-3.5,d)); C=P.mix(C,C*.6,sm(-16,-6,d)*.7); a=a*sm(.8,-.8,d); s=np.exp(-np.maximum(d,0)/10)*.5*(d>-1); C=np.where((a<.02)[...,None],hexc('2a1620'),C); a=np.maximum(a,s)
    return Image.fromarray((np.clip(np.concatenate([C,a[...,None]],2),0,1)*255).astype(np.uint8),'RGBA')
G={k:v for k,v in list(globals().items()) if k in ('smudge frame hoop hoop_bg round_mask peg rope stitches seal key bead box box_on bar_fill day_hills marker pin me_pin garland ribbon banner vignette').split()}; G['title']=title_
if __name__=='__main__':
    from multiprocessing import Pool
    with Pool(3) as p: p.map(go,sys.argv[1:] or list(G),chunksize=1)
