# декорации мультика: город, комната, поезд, станция, денник
import bpy
from house import *
from village import cottage
import village
PAL['GlowWindow']='#e2933a'
FO='/root/film/art/models/env/'
def sv(m,**k): m.save(out=FO,**k)
def vq(m,mat,a,b,y0,y1,col=(1,1,1),**k): # вертикальная грань a->b, наружу d x up
    a,b=V(*a),V(*b); m.quad(mat,V(a[0],y0,a[2]),V(b[0],y0,b[2]),V(b[0],y1,b[2]),V(a[0],y1,a[2]),col,**k)
def rect(m,mat,x0,x1,z0,z1,y,col=(1,1,1),**k): m.quad(mat,(x0,y,z1),(x1,y,z1),(x1,y,z0),(x0,y,z0),col,**k)
def cyl(m,mat,a,b,r,n=14,col=(1,1,1),caps=(True,True),**k): m.tube(mat,[a,b],r if isinstance(r,list) else [r,r],n,caps=caps,col=col,**k)
# ---------- город ----------
def facade(name,seed,W,fl,wallc,trimc,shopc,awn,roof='flat',lit=.4,bay=False):
    m=M(name,seed); mats(m,'GlowWindow','MetalDark','WoodDark'); m.mat('PlasterWall',wallc); m.mat('TrimCity',trimc); m.mat('RoundDark','#46515f'); m.mat('PaintShop',shopc); m.mat('ShingleCity','#5e5a68'); m.mat('ClothAwn',awn); m.mat('Brick','#8a5a4a')
    r=m.r; H0=3.6; h=3.05; T=H0+fl*h; n=int(W/2.1); st=W/n
    # стена полосами, чтобы было видно мазки и этажи
    hol=[]
    for f in range(fl):
        for i in range(n): x=st*(i+.5); hol.append((x-.52,x+.52,H0+f*h+.75,H0+f*h+2.35))
    wall(m,'PlasterWall',(-W/2,0,0),(W/2,0,0),0,lambda u:T,1.05,hol,3,ptone=lambda u,y:m.tone(.05,.02)*(1-.10*(y<H0)))
    for sx in(-1,1):
        a,b=((W/2,0,0),(W/2,0,-6)) if sx>0 else ((-W/2,0,-6),(-W/2,0,0)); vq(m,'PlasterWall',a,b,0,T,(.86,.84,.86),nu=2,nv=5,lines=False)
    for f in range(fl):
        for i in range(n):
            x=st*(i+.5)-W/2; y=H0+f*h+1.55; on=r.random()<lit; g='GlowWindow' if on else 'RoundDark'
            window(m,(x,y,-.02),1.04,1.6,(0,0,1),trim='TrimCity',glow=g,cross=(1,1),fr=.13)
            m.box('TrimCity',(x,y+1.0,.09),(1.5,.14,.2),j=.004)
            if on and r.random()<.7: # занавески
                for sx in(-1,1): m.quad('ClothAwn',(x+sx*.36-.15,y-.78,.004),(x+sx*.36+.15,y-.78,.004),(x+sx*.36+.15,y+.78,.004),(x+sx*.36-.15,y+.78,.004),(1.5,1.35,1.1),lines=False,noao=True)
            if r.random()<.22 and f>0: # балкончик
                m.box('TrimCity',(x,y-.98,.42),(1.7,.1,.85),j=.004)
                for k in range(9): m.beam('MetalDark',(x-.8+k*.2,y-.95,.8),(x-.8+k*.2,y-.12,.8),.03,.03)
                m.beam('MetalDark',(x-.84,y-.1,.8),(x+.84,y-.1,.8),.05,.05)
                flowers(m,(x,y-.9,.62),1.4,.25,5,['#c0688f','#f6efdc'],(.12,.3),cards=5,sz=.07)
        m.box('TrimCity',(0,H0+f*h+.02,.07),(W+.05,.16,.22),j=.004,nu=4)
    m.box('TrimCity',(0,T+.05,.16),(W+.2,.34,.5),j=.006,nu=5); m.box('TrimCity',(0,T+.3,.24),(W+.34,.16,.66),j=.006,nu=5)
    for i in range(n*2): m.box('TrimCity',(-W/2+(i+.5)*W/n/2,T-.2,.14),(.16,.22,.26))
    if roof=='mansard':
        q=[(-W/2,T+.35,.2),(W/2,T+.35,.2),(-W/2+.2,T+2.5,-1.1),(W/2-.2,T+2.5,-1.1)]; shingles(m,'ShingleCity',V(*q[0]),V(*q[1]),V(*q[2]),V(*q[3]),.46,.44,.02)
        for i in range(max(1,n//2)):
            x=(i+.5)*W/max(1,n//2)-W/2; m.box('TrimCity',(x,T+1.35,-.3),(1.3,1.6,1.2),j=.004); window(m,(x,T+1.35,.33),.78,1.05,(0,0,1),trim='TrimCity',glow='GlowWindow' if r.random()<.6 else 'RoundDark',fr=.1); m.box('ShingleCity',(x,T+2.2,-.25),(1.6,.14,1.5))
        rect(m,'ShingleCity',-W/2,W/2,-6,-1.1,T+2.5,(.7,.7,.75),lines=False)
    else:
        rect(m,'ShingleCity',-W/2,W/2,-6,.1,T+.36,(.7,.7,.75),lines=False)
        for k in range(3): x=r.uniform(-W/2+1,W/2-1); m.box('Brick',(x,T+1.0,-2-k),(.9,1.6,.7),j=.01,nu=3); m.box('TrimCity',(x,T+1.85,-2-k),(1.1,.14,.9))
    # низ: витрины с навесом и дверь
    y0=.45; k=max(2,int(W/3.2)); sw=W/k
    vq(m,'PaintShop',(-W/2+.08,0,.05),(W/2-.08,0,.05),0,H0-.15,(1,1,1),nu=5,nv=2)
    for i in range(k):
        x=(i+.5)*sw-W/2
        if i==k//2:
            m.quad('WoodDark',(x-.62,.08,.09),(x+.62,.08,.09),(x+.62,2.7,.09),(x-.62,2.7,.09),(1.2,1.1,1),nu=2); m.quad('GlowWindow',(x-.4,1.0,.1),(x+.4,1.0,.1),(x+.4,2.45,.1),(x-.4,2.45,.1),lines=False,noao=True)
            for sx in(-1,1): m.beam('TrimCity',(x+sx*.72,0,.12),(x+sx*.72,2.85,.12),.16,.12,up=(0,0,1))
            m.beam('TrimCity',(x-.85,2.85,.12),(x+.85,2.85,.12),.2,.16,up=(0,0,1))
        else:
            window(m,(x,1.62,.06),sw-.9,1.95,(0,0,1),trim='TrimCity',glow='GlowWindow' if r.random()<.75 else 'RoundDark',cross=(2,0),fr=.12)
            village.awning(m,x-(sw-.6)/2,x+(sw-.6)/2,3.02,.08,1.15,.42,c=(awn,'#f1e4c6'))
    sv(m,dist=1.4,rays=10,power=.7)
def city_a(): facade('city_a',301,9.6,4,'#c9b195','#e7dcc4','#4d6a68','#b5564a','mansard',.62)
def city_b(): facade('city_b',302,8.0,5,'#a9b0b4','#dfe0d8','#7a4a3e','#4f7f79','flat',.55)
def city_c(): facade('city_c',303,11.2,3,'#b98f7c','#eadcc4','#3f4f63','#c98f4b','mansard',.6)
def city_d(): facade('city_d',304,8.6,4,'#b9b08f','#efe6cf','#5a4a63','#8a5f86','flat',.6)
def city_street(): # 40 м улицы вдоль X: тротуары, мостовая, рельсы
    m=M('city_street',305); m.mat('StoneRoad','#6a6670'); m.mat('StoneWalk','#a39a92'); m.mat('MetalRail','#9aa3ad'); m.mat('RoundWet','#8fa3c0'); r=m.r; L=20
    for i in range(20):
        for j in range(8): x=-L+i*2; z=-4+j; rect(m,'StoneRoad',x,x+2,z,z+1,.0,m.tone(.12,.04),lines=True)
    for s in(-1,1):
        for i in range(27):
            for j in range(2): x=-L+i*1.4815; z=s*(4.25+j*1.35); a,b=sorted((z,z+s*1.35)); rect(m,'StoneWalk',x,x+1.4815,a,b,.16,m.tone(.10,.03))
        for i in range(20): x=-L+i*2; m.box('StoneWalk',(x+1,.06,s*4.12),(1.97,.2,.26),j=.006,col=m.tone(.08)*1.1)
    for z in(-.72,.72): m.box('MetalRail',(0,.012,z),(2*L,.03,.09),nu=10)
    for k in range(15):
        c=(r.uniform(-L+1,L-1),.012,r.choice([-1,1])*r.uniform(1.4,3.6)); m.blob('RoundWet',c,(r.uniform(.9,2.2),.012,r.uniform(.4,.8)),2,.2,2,(1,1,1.1))
    for k in range(8):
        c=(r.uniform(-L+1,L-1),.17,r.choice([-1,1])*r.uniform(4.9,6.4)); m.blob('RoundWet',c,(r.uniform(.6,1.3),.012,r.uniform(.3,.6)),2,.2,2,(1,1,1.1))
    sv(m,dist=.5,rays=8)
def city_lamp():
    m=M('city_lamp',306); mats(m,'MetalDark','GlowWindow'); m.lathe('MetalDark',[(.2,0),(.2,.12),(.1,.3),(.07,.5),(.05,3.4),(.07,3.5),(.03,3.56)],10,(1,1,1.05)); m.lathe('GlowWindow',[(.12,3.56),(.2,3.95),(.12,4.05)],8,(1.1,1,.9)); m.lathe('MetalDark',[(.24,4.03),(.12,4.22),(.03,4.36),(0,4.4)],8)
    m.beam('MetalDark',(-.4,3.3,0),(.4,3.3,0),.05,.05); sv(m,dist=.4)
def tram():
    m=M('tram',307); mats(m,'GlowWindow','MetalDark','Trim','WoodDark'); m.mat('PaintTram','#b5483a'); m.mat('PaintCream','#ecdcb6'); m.mat('RoofTram','#6d7680'); L=4.6;W=1.15
    for s in(-1,1):
        a,b=((-L,0,W),(L,0,W)) if s>0 else ((L,0,-W),(-L,0,-W)); vq(m,'PaintTram',a,b,.45,1.35,nu=5,nv=2); vq(m,'PaintCream',a,b,1.35,2.75,nu=5,nv=2)
        for i in range(7): x=-L+.75+i*1.35; window(m,(x,1.98,s*(W+.012)),1.02,.92,(0,0,s),trim='WoodDark',cross=(0,0),fr=.05,sill=False)
        m.beam('Trim',(-L,1.36,s*(W+.03)),(L,1.36,s*(W+.03)),.09,.05,up=(0,0,1),nu=6)
        for i in(-3.1,-2.1,2.1,3.1): m.tube('MetalDark',[(i,.33,s*.78),(i,.33,s*.9)],[.33,.33],14)
        a,b=((L,0,W),(L,0,-W)) if s>0 else ((-L,0,-W),(-L,0,W)); vq(m,'PaintTram',a,b,.45,1.35,nu=2,nv=2); vq(m,'PaintCream',a,b,1.35,2.75,nu=2,nv=2)
        for z in(-.52,.52): window(m,(s*(L+.012),1.95,z),.85,.95,(s,0,0),trim='WoodDark',cross=(0,0),fr=.05,sill=False)
        m.push((s*(L+.03),.95,0),RZ(-s*math.pi/2)); m.lathe('GlowWindow',[(.16,0),(.14,.05),(0,.07)],12,(1.2,1.15,1)); m.pop(); m.box('MetalDark',(s*(L+.1),.42,0),(.24,.16,2.0))
    m.box('RoofTram',(0,2.83,0),(2*L+.35,.16,2*W+.3),nu=5); m.box('RoofTram',(0,3.02,0),(2*L-.8,.26,1.3),nu=5); m.box('MetalDark',(0,.4,0),(2*L-1,.3,1.5),col=(.7,.7,.7))
    m.tube('MetalDark',[(0,3.1,0),(-.6,3.75,0),(.1,4.35,0)],.03,5); m.beam('MetalDark',(.1,4.35,-.7),(.1,4.35,.7),.05,.05); sv(m,dist=.8)
def umbrella():
    m=M('umbrella',308); m.mat('ClothUmb','#ffffff'); mats(m,'WoodDark','MetalDark'); n=8; R=.62; top=V(0,.98,0)
    for i in range(n):
        a0,a1=2*math.pi*i/n,2*math.pi*(i+1)/n; am=(a0+a1)/2; p=lambda a,r,y:V(math.sin(a)*r,y,math.cos(a)*r)
        for (r0,y0),(r1,y1) in(((R,.68),(R*.62,.88)),((R*.62,.88),(.02,.98))):
            q=[p(a0,r0,y0),p(a1,r0,y0),p(a1,r1,y1),p(a0,r1,y1)]; c=(1,1,1) if i%2 else (.88,.88,.9); m.quad('ClothUmb',*q,c,lines=False); m.quad('ClothUmb',*q[::-1],tuple(.6*x for x in c),lines=False)
    m.tube('WoodDark',[(0,.0,0),(0,1.06,0)],.014,5); m.tube('WoodDark',[(0,0,0),(0,-.05,.01),(0,-.07,.05),(0,-.03,.075)],.018,5); sv(m,ao=False)
# ---------- комната ----------
def room():
    m=M('room',310); mats(m,'Wood','WoodDark','Trim','MetalDark','Cloth'); m.mat('PlasterPaper','#7f93a0'); m.mat('PlankFloor','#9a7452'); m.mat('PaintDoor','#6a8a80'); m.mat('PlasterCeil','#d8cdb8'); r=m.r
    X0,X1,Z0,Z1,H=-3.2,3.2,-2.3,3.4,2.9
    for i in range(16):
        z=Z0+i*(Z1-Z0)/16
        for a,b in((X0,X0+2.3+.9*(i%2)),(X0+2.3+.9*(i%2),X1)): m.quad('PlankFloor',(a,0,z+.356),(b,0,z+.356),(b,0,z),(a,0,z),m.tone(.13,.04),nu=3)
    wall(m,'PlasterPaper',(X0,0,Z0),(X1,0,Z0),0,lambda u:H,.4,[(2.25,4.15,.95,2.35)],2,ptone=lambda u,y:np.array([1,1,1])*(1.06 if int(u/.4)%2 else .97))
    wall(m,'PlasterPaper',(X0,0,Z1),(X0,0,Z0),0,lambda u:H,.4,[(2.6,3.5,0,2.1)],2,ptone=lambda u,y:np.array([1,1,1])*(1.04 if int(u/.4)%2 else .95))
    wall(m,'PlasterPaper',(X1,0,Z0),(X1,0,Z1),0,lambda u:H,.4,(),2,ptone=lambda u,y:np.array([1,1,1])*(1.04 if int(u/.4)%2 else .95))
    m.quad('PlasterCeil',(X0,H,Z0),(X1,H,Z0),(X1,H,Z1),(X0,H,Z1),lines=False)
    for a,b in(((X0,.09,Z0+.03),(X1,.09,Z0+.03)),((X0+.03,.09,Z0),(X0+.03,.09,Z1-3.5)),((X0+.03,.09,Z1-2.6),(X0+.03,.09,Z1)),((X1-.03,.09,Z0),(X1-.03,.09,Z1))): m.beam('Trim',a,b,.05,.18,nu=5)
    # окно: рама и подоконник, без стекла
    cx,cy=0.,1.65; 
    for sx in(-1,1): m.beam('Trim',(cx+sx*.99,.9,Z0+.04),(cx+sx*.99,2.42,Z0+.04),.12,.1,up=(0,0,1))
    m.beam('Trim',(-1.08,2.41,Z0+.04),(1.08,2.41,Z0+.04),.14,.12,up=(0,0,1)); m.beam('Trim',(-1.12,.92,Z0+.12),(1.12,.92,Z0+.12),.34,.06,nu=3)
    m.beam('Trim',(0,.95,Z0-.02),(0,2.35,Z0-.02),.06,.06,up=(0,0,1)); m.beam('Trim',(-.95,1.95,Z0-.02),(.95,1.95,Z0-.02),.05,.05,up=(0,0,1))
    m.mat('ClothCurt','#c98a5a'); m.tube('WoodDark',[(-1.5,2.56,Z0+.12),(1.5,2.56,Z0+.12)],.022,6)
    for sx in(-1,1):
        n=9; P=[(sx*(1.0+.42*i/(n-1)),0,Z0+.13+.045*(i%2)) for i in range(n)]
        for i in range(n-1):
            a,b=(P[i],P[i+1]) if sx>0 else (P[i+1],P[i]); m.quad('ClothCurt',(a[0],.35,a[2]),(b[0],.35,b[2]),(b[0],2.55,b[2]),(a[0],2.55,a[2]),(1,1,1) if i%2 else (.82,.8,.8),lines=False)
    # дверь на левой стене, щель для писем
    dz=Z1-3.05
    for i in range(3): m.beam('PaintDoor',(X0+.02,.02,dz-.29+i*.29),(X0+.02,2.08,dz-.29+i*.29),.285,.05,up=(1,0,0),nu=2,col=m.tone(.06))
    for sx in(-1,1): m.beam('Trim',(X0+.03,0,dz+sx*.5),(X0+.03,2.14,dz+sx*.5),.12,.1,up=(1,0,0))
    m.beam('Trim',(X0+.03,2.17,dz-.57),(X0+.03,2.17,dz+.57),.13,.12,up=(1,0,0)); m.box('MetalDark',(X0+.06,.98,dz),(.04,.12,.38),col=(2.6,2.1,1.1)); m.box('WoodDark',(X0+.083,.98,dz),(.01,.045,.3),col=(.3,.3,.3)); m.ball('MetalDark',(X0+.1,1.05,dz-.34),.035,6,(2.6,2.1,1.1))
    # вешалка
    m.beam('WoodDark',(X0+.05,1.7,1.15),(X0+.05,1.7,2.2),.1,.04,up=(1,0,0)); [m.tube('MetalDark',[(X0+.06,1.7,z),(X0+.16,1.68,z),(X0+.17,1.74,z)],.012,4) for z in(1.3,1.65,2.0)]
    # коврик у двери
    m.mat('ClothRug','#a8564a'); m.box('ClothRug',(X0+.75,.012,dz),(1.0,.02,.75)); m.box('Cloth',(X0+.75,.024,dz),(.82,.006,.57),col=(1.2,1.1,.9)); m.box('ClothRug',(X0+.75,.029,dz),(.7,.006,.45))
    # ковёр в середине
    m.lathe('ClothRug',[(1.25,0.),(1.25,.014),(1.05,.016)],28,(1,1,1)); m.lathe('Cloth',[(1.05,.015),(.8,.018)],28,(1.15,1.05,.9)); m.lathe('ClothRug',[(.8,.018),(0,.02)],28,(.9,.9,1.))
    # полка с книгами на правой стене, картина с лошадью
    for y in(1.35,1.85): m.beam('Wood',(X1-.14,y,-1.6),(X1-.14,y,.2),.26,.04,nu=3)
    m.mat('PaintBook','#ffffff')
    for y in(1.37,1.87):
        z=-1.55
        while z<.0:
            w=r.uniform(.035,.07); h=r.uniform(.2,.32)
            if r.random()<.12: z+=.16; continue
            m.box('PaintBook',(X1-.13,y+h/2,z+w/2),(.19,h,w),col=srgb(r.choice(['#a8564a','#4f7f79','#c98f4b','#5a6a8a','#d9c7a0','#7a5a7a']))); z+=w+.004
    sv(m,dist=1.0,rays=12,power=.8)
def horse_pic(): # рамка с нарисованной лошадкой
    m=M('horse_pic',311); mats(m,'Wood','Trim'); m.mat('PaintPic','#ffffff'); W,H=.44,.34
    m.box('PaintPic',(0,0,0),(W*2,H*2,.02),col=srgb('#cfe0d8')); m.quad('PaintPic',(-W,-H,.012),(W,-H,.012),(W,-.05,.012),(-W,-.02,.012),srgb('#dcb95a'),lines=False,noao=True)
    b=srgb('#8a4a30'); d=srgb('#3a2620'); q=lambda pts,c,z=.016:[m.tri('PaintPic',V(*pts[0],z),V(*pts[i],z),V(*pts[i+1],z),c) for i in range(1,len(pts)-1)]
    q([(-.2,-.02),(-.1,-.05),(.08,-.04),(.14,.04),(.1,.1),(-.12,.09),(-.2,.05)],b); q([(.08,0),(.16,.04),(.23,.2),(.18,.22),(.06,.1)],b); q([(.17,.22),(.22,.14),(.32,.1),(.33,.14),(.24,.23),(.21,.27)],b)
    for x,k in((-.17,-.03),(-.12,.02),(.07,-.02),(.11,.03)): q([(x,-.03),(x+k,-.2),(x+k+.025,-.2),(x+.045,-.03)],b)
    q([(.06,.1),(.17,.24),(.12,.24),(.02,.12)],d,.018); q([(-.2,.05),(-.27,-.1),(-.24,-.12),(-.18,.02)],d,.018)
    for sx in(-1,1): m.beam('Wood',(sx*(W+.02),-H-.04,.01),(sx*(W+.02),H+.04,.01),.06,.05,up=(0,0,1)); m.beam('Wood',(-W-.05,sx*(H+.02),.012),(W+.05,sx*(H+.02),.012),.06,.05,up=(0,0,1))
    sv(m,ao=False)
def desk():
    m=M('desk',312); mats(m,'Wood','WoodDark','MetalDark'); W=.78
    for i in range(4): m.beam('Wood',(-W,.74,-.27+i*.18),(W,.74,-.27+i*.18),.178,.045,nu=3,col=m.tone(.1))
    for sx in(-1,1):
        for z in(-.3,.3): m.beam('WoodDark',(sx*(W-.06),0,z),(sx*(W-.06),.72,z),.07,.07)
        m.beam('WoodDark',(sx*(W-.06),.62,-.3),(sx*(W-.06),.62,.3),.12,.04)
    m.beam('WoodDark',(-W+.06,.62,-.32),(W-.06,.62,-.32),.14,.04,up=(0,0,1)); sv(m,dist=.6)
def chair():
    m=M('chair',313); mats(m,'Wood','WoodDark'); m.mat('ClothPad','#5f7f99')
    m.box('Wood',(0,.44,0),(.44,.045,.42),j=.004); m.box('ClothPad',(0,.475,.0),(.4,.05,.38),j=.01)
    for sx in(-1,1): m.beam('WoodDark',(sx*.18,0,.17),(sx*.18,.43,.17),.05,.05); m.beam('WoodDark',(sx*.18,0,-.18),(sx*.19,.95,-.25),.05,.05)
    for y in(.62,.76,.9): m.beam('Wood',(-.19,y,-.2-.05*(y-.5)),(.19,y,-.2-.05*(y-.5)),.075,.03,up=(0,0,1))
    sv(m,dist=.4)
def laptop():
    m=M('laptop',314); m.mat('MetalLap','#8d949c'); m.mat('GlowScreen','#bcd8f0'); m.box('MetalLap',(0,.012,0),(.36,.02,.25)); m.mat('RoundDark','#3a3f48'); m.quad('RoundDark',(-.15,.0225,.03),(.15,.0225,.03),(.15,.0225,-.09),(-.15,.0225,-.09),nu=6,nv=3); sv(m,ao=False)
def laptop_lid():
    m=M('laptop_lid',3141); m.mat('MetalLap','#8d949c'); m.mat('GlowScreen','#a8cdf0'); m.box('MetalLap',(0,.12,-.006),(.36,.24,.012)); m.quad('GlowScreen',(-.165,.015,.002),(.165,.015,.002),(.165,.225,.002),(-.165,.225,.002),lines=False,noao=True); sv(m,ao=False)
def desk_lamp():
    m=M('desk_lamp',315); m.mat('PaintLamp','#c98f4b'); mats(m,'GlowWindow','MetalDark'); m.lathe('PaintLamp',[(.09,0),(.09,.02),(.02,.035),(.014,.34)],12); m.lathe('GlowWindow',[(.05,.33),(.055,.38),(0,.4)],8,(1.2,1.1,1)); m.lathe('PaintLamp',[(.15,.32),(.075,.5),(.0,.505)],14); m.lathe('GlowWindow',[(.07,.49),(.145,.325)],14,(1.1,1.0,.8)); sv(m,ao=False)
def mug():
    m=M('mug',316); m.mat('PaintMug','#e8ddc4'); m.mat('Soil','#5a3622'); m.lathe('PaintMug',[(.036,0),(.042,.01),(.042,.1),(.037,.1),(.036,.08)],12); m.lathe('Soil',[(.037,.08),(0,.08)],12); m.tube('PaintMug',[(.04,.08,0),(.075,.075,0),(.078,.04,0),(.042,.025,0)],.009,5); sv(m,ao=False)
def plant():
    m=M('plant',317); m.mat('PaintPot','#b5633f'); m.mat('Soil',PAL['Soil']); m.lathe('PaintPot',[(.09,0),(.13,.2),(.145,.2),(.145,.24),(.12,.24),(.12,.2)],12); m.lathe('Soil',[(.12,.2),(0,.21)],10); m.mat('FoliageLeaf','#6f9440')
    for i in range(16): a=i*2.4; t=V(math.sin(a)*(.12+.012*i),.24+.42*(1-i/20),math.cos(a)*(.12+.012*i)); m.leaf('FoliageLeaf',(0,.2,0),t,.07,m.tone(.2),bend=.4)
    sv(m,ao=False)
def bed():
    m=M('bed',318); mats(m,'Wood','WoodDark'); m.mat('ClothSheet','#e8dfcc'); m.mat('ClothPlaid','#6f7f9a'); m.box('Wood',(0,.28,0),(1.95,.16,.95),nu=3); m.box('ClothSheet',(0,.42,0),(1.9,.16,.9),j=.015); m.blob('ClothSheet',(.72,.56,0),(.42,.2,.68),2,.1); m.box('ClothPlaid',(-.28,.5,0),(1.3,.09,1.0),j=.02,nu=4)
    for sx in(-1,1): m.beam('WoodDark',(sx*.98,0,-.45),(sx*.98,.95 if sx>0 else .6,-.45),.07,.07); m.beam('WoodDark',(sx*.98,0,.45),(sx*.98,.95 if sx>0 else .6,.45),.07,.07); m.beam('Wood',(sx*.98,.75 if sx>0 else .48,-.45),(sx*.98,.75 if sx>0 else .48,.45),.22,.04,up=(1,0,0))
    sv(m,dist=.6)
def suitcase():
    m=M('suitcase',319); m.mat('PaintCase','#9a5f3c'); mats(m,'MetalDark','Trim'); m.box('PaintCase',(0,.2,0),(.56,.38,.18),j=.008,nu=2); 
    for x in(-.18,.18): m.box('Trim',(x,.2,0),(.045,.4,.2),j=.003,col=(.72,.6,.45))
    m.tube('MetalDark',[(-.07,.39,0),(-.06,.45,0),(.06,.45,0),(.07,.39,0)],.013,5); sv(m,dist=.3)
def envelope():
    m=M('envelope',320); m.mat('TrimEnv','#f3e3bd'); m.mat('PaintSeal','#b5483a'); m.box('TrimEnv',(0,0,0),(.2,.006,.13)); m.tri('TrimEnv',(-.1,.0045,-.065),(0,.0045,.015),(.1,.0045,-.065),(.9,.86,.8)); m.lathe('PaintSeal',[(.014,.004),(.012,.009),(0,.009)],8)
    m.push((.03,.006,.02),RY(.5)); m.mat('FoliageLeaf','#7d9a4a'); m.tube('PaintSeal',[(-.05,.002,0),(.04,.003,0)],.0018,4,col=srgb('#6a7a3a'))
    for i in range(7): a=i*.9; m.tri('PaintSeal',(.04,.004,0),(.04+math.cos(a)*.022,.006,math.sin(a)*.022),(.04+math.cos(a+.6)*.02,.006,math.sin(a+.6)*.02),srgb('#e9a23b'))
    m.pop(); sv(m,ao=False)
def letter():
    m=M('letter',321); m.mat('TrimPaper','#f6ead0'); m.mat('WoodDark','#6a5a78'); m.quad('TrimPaper',(-.1,-.14,0),(.1,-.14,0),(.1,.14,0),(-.1,.14,0),lines=False); m.quad('TrimPaper',(.1,-.14,-.001),(-.1,-.14,-.001),(-.1,.14,-.001),(.1,.14,-.001),(.9,.88,.84),lines=False)
    for i in range(9): w=m.r.uniform(.12,.165) if i<8 else .07; y=.1-i*.024; m.quad('WoodDark',(-.08,y,.001),(-.08+w,y,.001),(-.08+w,y+.004,.001),(-.08,y+.004,.001),lines=False,noao=True)
    sv(m,ao=False)
# ---------- поезд: едет в +X, головки рельсов на y=0 ----------
def wheel_t(name,R,sp,seed):
    m=M(name,seed); m.mat('PaintWheel','#a4432f'); mats(m,'MetalDark'); m.push((0,0,0),RY(math.pi/2)); wheel(m,R,.13,'PaintWheel',spokes=sp,n=22); m.ball('MetalDark',(.08,R*.42,0),.05,6,(2,2,2.1)); m.pop(); sv(m,ao=False)
def train_wheel(): wheel_t('train_wheel',.42,8,330)
def train_wheel_big(): wheel_t('train_wheel_big',.68,12,331)
def loco():
    m=M('loco',332); mats(m,'MetalDark','GlowWindow','WoodDark'); m.mat('PaintLoco','#3f6a5c'); m.mat('PaintRed','#a4432f'); m.mat('RoofLoco','#4a5058'); m.mat('MetalBrass','#d9a645'); m.mat('RoundDark','#2a2430'); K='PaintLoco'; n=20
    cyl(m,K,(-.6,1.75,0),(2.9,1.75,0),.72,n,nu=1) if 0 else cyl(m,K,(-.6,1.75,0),(2.9,1.75,0),.72,n)
    cyl(m,'MetalDark',(2.9,1.75,0),(3.35,1.75,0),.75,n,(1.1,1.1,1.15)); m.push((3.35,1.75,0),RZ(-math.pi/2)); m.lathe('MetalDark',[(.7,0),(.66,.05),(.2,.1),(0,.11)],n,(1.25,1.25,1.3)); m.pop()
    for x in(-.35,.55,1.45,2.35,2.88): m.tube('MetalBrass',[(x-.035,1.75,0),(x+.035,1.75,0)],[.745,.745],n,caps=(True,True))
    m.lathe('MetalDark',[(.2,2.4),(.19,2.75),(.17,3.05),(.24,3.25),(.31,3.42),(.31,3.5),(.25,3.5),(.22,3.42)],16,(1,1,1.05)) if 0 else (m.push((2.95,0,0)),m.lathe('MetalDark',[(.24,2.4),(.17,2.55),(.16,2.95),(.3,3.25),(.32,3.42),(.27,3.46),(.2,3.3)],16,(1.05,1.05,1.1)),m.lathe('MetalBrass',[(.325,3.3),(.335,3.36),(.325,3.42)],16),m.pop())
    for x,mt in((1.9,'MetalBrass'),(.95,K)): m.push((x,0,0)); m.lathe(mt,[(.3,2.38),(.27,2.55),(.25,2.72),(.14,2.86),(0,2.9)],14); m.pop()
    m.push((.25,2.45,0)); m.tube('MetalBrass',[(0,0,0),(0,.28,0)],[.05,.035],8); m.pop()
    m.push((3.42,2.5,0),RZ(-math.pi/2)); m.lathe('MetalBrass',[(.15,-.12),(.19,0),(.19,.1),(.16,.1)],14); m.lathe('GlowWindow',[(.16,.08),(0,.1)],14,(1.3,1.2,1)); m.pop(); m.beam('MetalDark',(3.3,2.2,0),(3.3,2.45,0),.08,.12)
    # рама, буфер, скотосбрасыватель
    m.box('PaintRed',(1.0,.95,0),(5.4,.16,1.7),nu=5); m.box('PaintRed',(3.75,.85,0),(.14,.34,2.0),nu=2)
    for z in(-.7,.7): m.push((3.82,.85,z),RZ(-math.pi/2)); m.lathe('MetalDark',[(.06,0),(.06,.18),(.17,.19),(.17,.23),(0,.25)],12,(1.4,1.4,1.45)); m.pop()
    for i in range(7): z=-.75+i*.25; m.beam('PaintRed',(3.8,.7,z*.95),(4.3-abs(z)*.35,.1,z*.72),.07,.06,up=(1,0,0))
    for s in(-1,1): cyl(m,'PaintRed',(2.5,.78,s*.92),(3.2,.78,s*.92),.24,14); cyl(m,'MetalBrass',(3.2,.78,s*.92),(3.26,.78,s*.92),.2,14); m.beam('MetalDark',(-.6,1.18,s*.86),(3.0,1.18,s*.86),.3,.05,nu=4); m.tube('MetalBrass',[(-.5,2.05,s*.78),(2.9,2.05,s*.78)],.025,5)
    # будка
    X0,X1=-2.3,-.6;W=1.12
    for s in(-1,1):
        a,b=((X0,0,W),(X1,0,W)) if s>0 else ((X1,0,-W),(X0,0,-W)); wall(m,K,a,b,1.0,lambda u:2.95,.6,[(.35,1.35,1.85,2.6)],2,ptone=lambda u,y:m.tone(.05)); 
        for x in(X0+.35,X0+1.35): m.beam('MetalBrass',(x,1.82,s*(W+.02)),(x,2.63,s*(W+.02)),.05,.04,up=(0,0,1))
        for y in(1.84,2.61): m.beam('MetalBrass',(X0+.33,y,s*(W+.02)),(X0+1.37,y,s*(W+.02)),.05,.04,up=(0,0,1))
        m.beam('MetalBrass',(X0,1.1,s*(W+.015)),(X1,1.1,s*(W+.015)),.05,.03,up=(0,0,1))
    vq(m,K,(X1,0,W),(X1,0,-W),1.0,2.95,nu=2,nv=2); [window(m,(X1+.012,2.45,z),.42,.46,(1,0,0),trim='MetalBrass',cross=(0,0),fr=.05,sill=False) for z in(-.78,.78)]
    vq(m,'WoodDark',(X1-.03,0,-W),(X1-.03,0,W),1.0,2.95,(.7,.6,.6),lines=False); rect(m,'WoodDark',X0,X1,-W,W,1.03)
    for i in range(6):
        a0,a1=-1.0+i/3,-1.0+(i+1)/3; y=lambda a:3.18-.24*a*a; m.quad('RoofLoco',(X0-.25,y(a1),a1*1.3),(X1+.25,y(a1),a1*1.3),(X1+.25,y(a0),a0*1.3),(X0-.25,y(a0),a0*1.3),nu=2,lines=False); m.quad('RoofLoco',(X0-.25,y(a0)-.05,a0*1.3),(X1+.25,y(a0)-.05,a0*1.3),(X1+.25,y(a1)-.05,a1*1.3),(X0-.25,y(a1)-.05,a1*1.3),(.5,.5,.5),lines=False)
    # тендер
    m.box(K,(-3.75,1.55,0),(2.3,1.15,2.1),nu=3); m.box('PaintRed',(-3.75,.93,0),(2.5,.14,2.0),nu=3); m.box('MetalBrass',(-3.75,2.13,0),(2.36,.06,2.16),nu=3)
    for k in range(40): m.blob('RoundDark',(m.r.uniform(-4.7,-2.85),2.15+m.r.uniform(0,.22),m.r.uniform(-.8,.8)),(.34,.26,.32),0,.2,flat=.6,col=m.tone(.2))
    sv(m,dist=.9,rays=12,power=.7)
def coach():
    m=M('coach',333); mats(m,'Wood','WoodDark','MetalDark','Trim'); m.mat('PaintCoach','#a85a3c'); m.mat('PaintCream','#ecdcb6'); m.mat('RoofCoach','#6b6f78'); m.mat('MetalBrass','#d9a645'); m.mat('ClothSeat','#5f7f6f'); L=4.4;W=1.25;n=6
    hol=[(.5+i*1.35,.5+i*1.35+1.0,1.95,2.85) for i in range(n)]
    for s in(-1,1):
        a,b=((-L,0,W),(L,0,W)) if s>0 else ((L,0,-W),(-L,0,-W)); vq(m,'PaintCoach',a,b,1.0,1.9,nu=6,nv=2); wall(m,'PaintCream',a,b,1.9,lambda u:3.05,.5,[(h[0]+.0,h[1]+.0,h[2],h[3]) for h in (hol if s>0 else [(8.8-h[1],8.8-h[0],h[2],h[3]) for h in hol])],2,ptone=lambda u,y:m.tone(.04,.02))
        a2,b2=((L,0,W-.05),(-L,0,W-.05)) if s>0 else ((-L,0,-W+.05),(L,0,-W+.05)); wall(m,'Wood',a2,b2,1.0,lambda u:3.05,.5,[(8.8-h[1],8.8-h[0],h[2],h[3]) for h in hol] if s>0 else hol,2,ptone=lambda u,y:m.tone(.08))
        for h in hol:
            x0,x1=h[0]-L,h[1]-L
            for x in(x0,x1): m.beam('MetalBrass',(x,1.93,s*(W+.015)),(x,2.87,s*(W+.015)),.055,.05,up=(0,0,1))
            for y in(1.95,2.85): m.beam('MetalBrass',(x0-.02,y,s*(W+.015)),(x1+.02,y,s*(W+.015)),.055,.05,up=(0,0,1))
        for y in(1.12,1.88): m.beam('MetalBrass',(-L,y,s*(W+.02)),(L,y,s*(W+.02)),.045,.04,up=(0,0,1),nu=8)
        a,b=((L,0,W),(L,0,-W)) if s>0 else ((-L,0,-W),(-L,0,W)); vq(m,'PaintCoach',a,b,1.0,3.05,nu=2,nv=2)
    rect(m,'WoodDark',-L,L,-W,W,1.05,nu=6); m.box('MetalDark',(0,.88,0),(2*L+.1,.22,2.0),nu=5,col=(.8,.8,.8))
    for i in range(8):
        a0,a1=-1+i/4,-1+(i+1)/4; y=lambda a:3.42-.38*a*a; m.quad('RoofCoach',(-L-.2,y(a1),a1*1.42),(L+.2,y(a1),a1*1.42),(L+.2,y(a0),a0*1.42),(-L-.2,y(a0),a0*1.42),nu=4,lines=False); m.quad('RoofCoach',(-L-.2,y(a0)-.06,a0*1.42),(L+.2,y(a0)-.06,a0*1.42),(L+.2,y(a1)-.06,a1*1.42),(-L-.2,y(a1)-.06,a1*1.42),(.6,.55,.5),lines=False)
    for i in range(3): m.lathe('RoofCoach',[(.0,0)],3) if 0 else m.box('RoofCoach',(-2.8+i*2.8,3.46,0),(.5,.16,.4))
    for s in(-1,1): m.beam('MetalDark',(s*(L+.02),1.0,0),(s*(L+.36),1.0,0),.14,.14)
    for i in range(n+1): # спинки лавок
        x=-L+.33+i*1.35
        if x<L-.1: m.box('ClothSeat',(x,1.75,.55),(.1,1.0,1.2)); m.box('ClothSeat',(x+(.28 if i<n else -.28),1.45,.55),(.5,.12,1.2))
    sv(m,dist=.9,rays=10,power=.7)
def compartment(): # купе изнутри: окно в -Z, пол y=0
    m=M('compartment',334); mats(m,'Wood','WoodDark','Trim','MetalDark'); m.mat('PaintWall','#c9a272'); m.mat('ClothSeat','#4f7f72'); m.mat('ClothCurt','#c8574a'); m.mat('PlasterCeil','#e6d9bd'); m.mat('MetalBrass','#d9a645'); X=1.35;Z=-.95;H=2.25
    wall(m,'PaintWall',(-X,0,Z),(X,0,Z),0,lambda u:H,.27,[(.6,2.1,.88,1.78)],2,ptone=lambda u,y:m.tone(.07,.03))
    vq(m,'PaintWall',(-X,0,1.6),(-X,0,Z),0,H,nu=4,nv=3); vq(m,'PaintWall',(X,0,Z),(X,0,1.6),0,H,nu=4,nv=3); rect(m,'WoodDark',-X,X,Z,1.6,0,nu=4); m.quad('PlasterCeil',(-X,H,Z),(X,H,Z),(X,H,1.6),(-X,H,1.6),lines=False)
    for sx in(-1,1):
        m.beam('Wood',(sx*.79,.84,Z+.02),(sx*.79,1.84,Z+.02),.09,.08,up=(0,0,1)); m.box('ClothSeat',(sx*1.02,.43,.1),(.62,.16,1.9),j=.012); m.box('WoodDark',(sx*1.0,.18,.1),(.55,.36,1.85)); m.box('ClothSeat',(sx*1.27,.95,.1),(.13,.95,1.9),j=.012)
        for k in range(4): m.box('MetalBrass',(sx*1.2,1.2,-.65+k*.5),(.02,.035,.035))
        n=6; P=[(sx*(.6+.24*i/(n-1)),Z+.07+.035*(i%2)) for i in range(n)]
        for i in range(n-1): a,b=(P[i],P[i+1]) if sx>0 else (P[i+1],P[i]); m.quad('ClothCurt',(a[0],.9,a[1]),(b[0],.9,b[1]),(b[0],1.82,b[1]),(a[0],1.82,a[1]),(1,1,1) if i%2 else (.8,.78,.78),lines=False)
        m.beam('Wood',(sx*1.1,1.92,Z),(sx*1.1,1.92,1.6),.42,.04,nu=4)
    m.beam('Wood',(-.84,1.83,Z+.02),(.84,1.83,Z+.02),.1,.08,up=(0,0,1)); m.beam('Wood',(-.86,.85,Z+.06),(.86,.85,Z+.06),.17,.05,nu=2); m.tube('MetalBrass',[(-.9,1.86,Z+.09),(.9,1.86,Z+.09)],.014,6)
    m.box('Wood',(0,.72,Z+.3),(.5,.035,.5),j=.004,nu=2); m.beam('WoodDark',(0,.0,Z+.2),(0,.7,Z+.2),.06,.06); sv(m,dist=.7,rays=12,power=.75)
def track(): # 6 м пути вдоль X, верх рельса y=0
    m=M('track',335); mats(m,'WoodDark'); m.mat('MetalRail','#8d8f96'); m.mat('StoneBal','#a3927c'); m.mat('SoilBed','#a08a6c'); r=m.r
    m.quad('SoilBed',(-3,-.16,1.25),(3,-.16,1.25),(3,-.16,-1.25),(-3,-.16,-1.25),nu=3,lines=False)
    for s in(-1,1): q=[(-3,-.6,s*2.1),(3,-.6,s*2.1),(3,-.16,s*1.25),(-3,-.16,s*1.25)]; m.quad('SoilBed',*(q if s>0 else q[::-1]),(.9,.9,.9),nu=3,lines=False)
    for i in range(10): m.box('WoodDark',(-2.7+i*.6,-.14,0),(.24,.13,2.1),j=.012,col=m.tone(.14))
    for z in(-.72,.72): m.box('MetalRail',(0,-.035,z),(6.0,.07,.07),nu=6); m.box('MetalRail',(0,-.075,z),(6.0,.02,.15),col=(.7,.6,.55))
    for k in range(70): s=r.choice([-1,1]); d=r.uniform(.95,1.9); m.blob('StoneBal',(r.uniform(-3,3),-.14-max(0,d-1.25)*.5,s*d),(r.uniform(.08,.2),.09,r.uniform(.08,.18)),0,.25,flat=.6,col=m.tone(.2,.05))
    sv(m,dist=.4,rays=8)
# ---------- станция ----------
def platform(): # 24x4.4 м, настил y=.55, край к путям -Z... лицом +Z
    m=M('platform',340); mats(m,'WoodGrey','Wood','Stone'); L=12
    for i in range(60): x=-L+i*.4; m.quad('WoodGrey',(x+.4,.55,2.2),(x+.4,.55,-2.2),(x,.55,-2.2),(x,.55,2.2),m.tone(.13,.04),nu=4)
    for z,s in((2.2,1),(-2.2,-1)):
        m.beam('Wood',(-L,.5,z+s*.04),(L,.5,z+s*.04),.09,.16,nu=10)
        for i in range(24): m.blob('Stone',(-L+.5+i,.2,z-.05*s),(1.05,.5,.4),1,.12,col=m.tone(.14,.05),flat=.5)
    for sx in(-1,1):
        for i in range(5): m.blob('Stone',(sx*(L-.05),.2,-1.9+i*.95),(.4,.5,1.0),1,.12,col=m.tone(.14,.05),flat=.5)
        for i in range(2): m.box('Wood',(sx*(L+.3+.4*i),.38-.2*i,0),(.42,.08,1.8),nu=2)
    sv(m,dist=.8,rays=10)
def station():
    def ex(m,W,D,h,rise,z1):
        mats(m,'MetalDark')
        for x in(-3.0,0,3.0): m.beam('Wood',(x,-.05,z1+2.2),(x,2.55,z1+2.2),.15,.15,nu=3); m.beam('Wood',(x,1.9,z1+2.2),(x+.5,2.5,z1+2.2),.09,.08,up=(0,0,1)); m.beam('Wood',(x,1.9,z1+2.2),(x-.5,2.5,z1+2.2),.09,.08,up=(0,0,1))
        m.beam('Wood',(-3.4,2.58,z1+2.2),(3.4,2.58,z1+2.2),.16,.16,nu=5); shingles(m,'ShingleRed',V(-3.6,2.5,z1+2.6),V(3.6,2.5,z1+2.6),V(-3.6,3.05,z1+.0),V(3.6,3.05,z1+.0),.46,.44,.02); m.quad('WoodDark',(-3.55,2.96,z1),(3.55,2.96,z1),(3.55,2.44,z1+2.55),(-3.55,2.44,z1+2.55),(.75,.7,.68),lines=False)
        m.mat('PaintClock','#f4ead2'); m.push((0,h+.75,z1+.05) if 0 else (0,3.62,z1+.32),RX(math.pi/2)); m.lathe('MetalDark',[(.4,-.1),(.4,.05),(.34,.06)],20); m.lathe('PaintClock',[(.34,.055),(0,.06)],20); m.pop()
        for a,l,w in((.6,.2,.035),(2.9,.29,.022)): m.beam('MetalDark',(0,3.62,z1+.39),(math.sin(a)*l,3.62+math.cos(a)*l,z1+.39),w,.015,up=(0,0,1),col=(.5,.5,.5))
    import kit; o=M.save; M.save=lambda s,out=None,**k:o(s,out=FO,**k)
    try: cottage('station',341,3.4,2.3,2.9,1.7,'#e2cfa4','PlankCream',('ShingleRed','#a85a3c','s'),'#4f7f79',doorx=0,wins=(-2.1,2.1),doorc='#4f7f79',chim=(-2.1,-.7),extra=ex)
    finally: M.save=o
def sign_board():
    m=M('sign_board',342); mats(m,'Wood','Trim','WoodDark'); W=1.7
    for sx in(-1,1): m.beam('WoodDark',(sx*W*.88,-.05,0),(sx*W*.88,2.5,0),.13,.13,nu=3); m.lathe('WoodDark',[(0,0)],3) if 0 else None
    m.box('Trim',(0,2.05,.07),(2*W,.62,.06),j=.006,nu=3); 
    for y in(1.72,2.38): m.beam('Wood',(-W-.04,y,.11),(W+.04,y,.11),.07,.05,up=(0,0,1),nu=3)
    for sx in(-1,1): m.beam('Wood',(sx*(W+.01),1.69,.11),(sx*(W+.01),2.41,.11),.07,.05,up=(0,0,1))
    sv(m,dist=.4)
# ---------- денник ----------
def stall_in(): # пустой денник: солома, перегородки, гвоздь на столбе; вход с +Z
    m=M('stall_in',350); mats(m,'WoodGrey','Wood','WoodDark','Hay','MetalDark','Trim'); m.mat('PlankBarn','#b07a4e'); X=2.0;Z=-2.0;H=3.0;r=m.r
    wall(m,'PlankBarn',(-4.6,0,Z),(4.6,0,Z),0,lambda u:H,.27,[(4.1,5.1,1.55,2.35)],2,ptone=lambda u,y:m.tone(.14,.04))
    for sx in(-1,1):
        m.beam('Trim',(sx*.55,1.5,Z+.03),(sx*.55,2.4,Z+.03),.1,.08,up=(0,0,1))
        for k in range(6): y=.14+k*.235; m.beam('WoodGrey',(sx*X,y,Z),(sx*X,y,1.6),.225,.06,up=(1,0,0),nu=4,col=m.tone(.12),j=.006)
        m.beam('Wood',(sx*X,0,1.65),(sx*X,H,1.65),.2,.2,nu=4,j=.008); m.beam('Wood',(sx*X,1.52,Z),(sx*X,1.52,1.6),.12,.1,nu=4)
        a,b=((-4.6,0,3.2),(-4.6,0,Z)) if sx<0 else ((4.6,0,Z),(4.6,0,3.2)); wall(m,'PlankBarn',a,b,0,lambda u:H,.3,(),2,ptone=lambda u,y:m.tone(.14,.04)*.9)
    for y in(1.52,2.38): m.beam('Trim',(-.62,y,Z+.03),(.62,y,Z+.03),.1,.08,up=(0,0,1))
    m.beam('Trim',(0,1.5,Z),(0,2.4,Z),.05,.05,up=(0,0,1)); m.beam('Wood',(-4.6,H-.1,1.65),(4.6,H-.1,1.65),.24,.22,nu=6,j=.008); [m.beam('Wood',(x,H,-2),(x,H,3.4),.18,.2,nu=4) for x in(-4,-2,0,2,4)]
    m.quad('WoodDark',(-4.6,H+.12,Z),(4.6,H+.12,Z),(4.6,H+.12,3.4),(-4.6,H+.12,3.4),(.8,.75,.72),lines=False)
    for i in range(24): x=-4.6+i*.3835; m.quad('WoodGrey',(x+.3835,0,3.4),(x+.3835,0,Z),(x,0,Z),(x,0,3.4),m.tone(.14,.04)*.9,nu=4)
    m.blob('Hay',(0,.02,-.3),(3.7,.16,3.1),3,.12,2,(1,1,1),flat=.3); [strawtuft(m,(r.uniform(-1.8,1.8),.06,r.uniform(-1.8,1.3)),r.uniform(.2,.4),4) for _ in range(16)]
    m.tube('MetalDark',[(X-.11,1.72,1.66),(X-.2,1.74,1.66)],.012,5) if 0 else m.tube('MetalDark',[(-X,1.85,1.75),(-X,1.88,1.86)],.014,5)
    m.box('Wood',(1.45,.42,-1.65),(.8,.4,.45),nu=2,j=.01); m.blob('Hay',(1.45,.66,-1.65),(.75,.3,.42),1,.2) # кормушка
    sv(m,dist=1.2,rays=12,power=.8)
def halter(): # недоуздок на гвозде: петли из верёвки
    m=M('halter',351); mats(m,'Rope','MetalDark'); m.mat('Accent','#b5483a'); o=lambda cx,cy,rx,ry,z,t=0:[(cx+math.sin(a+t)*rx,cy+math.cos(a+t)*ry,z+.02*math.sin(2*a)) for a in np.linspace(0,2*math.pi,18)]
    m.tube('Rope',o(0,-.24,.15,.26,.03),.014,6,caps=(False,False)); m.tube('Rope',o(.02,-.42,.12,.13,.05),.014,6,caps=(False,False)); m.tube('Rope',[(-.12,-.34,.05),(-.05,-.55,.06),(-.02,-.8,.05),(.03,-1.02,.06)],.013,6); m.ball('Accent',(.03,-1.05,.06),.035,6,srgb('#b5483a')*1.6); m.ball('MetalDark',(-.13,-.36,.05),.025,6,(2.4,2.,1.1)); sv(m,ao=False)
def broom():
    m=M('broom',352); mats(m,'Wood','Hay','Rope'); m.tube('Wood',[(0,.45,0),(0,1.55,0)],.017,6); 
    for i in range(26): a=i*2.4; d=.012*math.sqrt(i); m.tube('Hay',[(math.cos(a)*d*.5,.55,math.sin(a)*d*.35),(math.cos(a)*d*2.2,.0,math.sin(a)*d*1.1)],.009,3,col=m.tone(.2))
    m.tube('Rope',[(0,.44,0),(0,.5,0)],.04,8); sv(m,ao=False)
ALL='city_a city_b city_c city_d city_street city_lamp tram umbrella room horse_pic desk chair laptop laptop_lid desk_lamp mug plant bed suitcase envelope letter train_wheel train_wheel_big loco coach compartment track platform station sign_board stall_in halter broom'.split()
if __name__=='__main__':
    import sys,time,traceback
    for n in (sys.argv[1:] or ALL):
        t=time.time()
        try: globals()[n](); print('ok',n,round(time.time()-t,1),flush=True)
        except Exception as e: print('!!',n,repr(e)[:200]); traceback.print_exc(limit=-3)
