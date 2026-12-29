from house import *
from crops import pumpkingeo
def base(m,W,z0,z1,h=.5,n=(9,6)):
    for a,b,k in[((-W,0,z1),(W,0,z1),n[0]),((W,0,z1),(W,0,z0),n[1]),((-W,0,z0),(-W,0,z1),n[1])]:
        a,b=V(*a),V(*b); s=np.linalg.norm(b-a)/k
        for i in range(k): p=a+(b-a)*(i+.5)/k; al=abs(b[0]-a[0])>1; m.blob('Stone',p+V(0,h*.32,0),(s*1.1 if al else .3,h,.3 if al else s*1.1),1,.14,col=m.tone(.15,.05),flat=.5)
def cottage(name,seed,W,D,h,rise,wallc,wmat,roof,shut,doorx=0.,wins=(-1.5,1.5),axis='x',horizontal=False,dormer=False,chim=(-1.4,-.4),half=False,extra=None,door='PaintDoor',doorc='#4f7f79',glassdoor=False,shopw=None):
    # дом с двускатной крышей; axis='x' конёк вдоль X (скат к зрителю), 'z' фронтон к зрителю
    m=M(name,seed); mats(m,'Trim','Wood','WoodDark','Stone','GlowWindow','MetalDark'); m.mat(wmat,wallc); m.mat('PaintShutter',shut); m.mat(door,doorc); m.mat('Brick','#a65f45'); rm,rc,rk=roof; m.mat(rm,rc)
    z0,z1=-D,D; y0=.32; ry=h+rise; base(m,W,z0,z1)
    def tn(u,y): return m.tone(.09,.03)*(.9 if y<.7 else 1)*(.88 if m.r.random()<.1 else 1)
    dr=(W+doorx-.52,W+doorx+.52,y0,2.35); holes=[dr]+[(W+x-.5,W+x+.5,1.05,2.1) for x in wins]
    if shopw: holes=[dr]+[(W+shopw[0]-shopw[1]/2,W+shopw[0]+shopw[1]/2,.95,2.2)]+[(W+x-.5,W+x+.5,1.05,2.1) for x in wins]
    side=lambda u:h+rise*(1-abs(u-D)/D); front=lambda u:h+rise*(1-abs(u-W)/W); flat=lambda u:h
    H=dict(horizontal=horizontal,H=h,ptone=tn) 
    if axis=='x':
        wall(m,wmat,(-W,0,z1),(W,0,z1),y0,flat,.26,holes,2,**H); wall(m,wmat,(W,0,z0),(-W,0,z0),y0,flat,.3,(),2,**H)
        for a,b in(((W,0,z1),(W,0,z0)),((-W,0,z0),(-W,0,z1))): wall(m,wmat,a,b,y0,side,.28,(),2,br=[D],ptone=tn)
    else:
        wall(m,wmat,(-W,0,z1),(W,0,z1),y0,front,.28,holes,2,br=[W],ptone=tn); wall(m,wmat,(W,0,z0),(-W,0,z0),y0,front,.32,(),2,br=[W],ptone=tn)
        for a,b in(((W,0,z1),(W,0,z0)),((-W,0,z0),(-W,0,z1))): wall(m,wmat,a,b,y0,flat,.26,(),2,**H)
    for sx in(-1,1):
        for z in(z0,z1): m.beam('Trim',(sx*W,y0-.05,z),(sx*W,h,z),.18,.18,up=(0,0,1),nu=2,j=.006)
        window(m,(sx*(W+.02),1.6,0),.8,.95,(sx,0,0),cross=(1,1),shutters='PaintShutter')
    for x in wins: window(m,(x,1.58,z1+.02),.92,.98,(0,0,1),cross=(1,1),shutters='PaintShutter'); m.box('Wood',(x,.92,z1+.19),(1.05,.18,.22),j=.008); flowers(m,(x,1.0,z1+.19),.95,.2,9,m.r.choice([['#d8604a','#f6efdc'],['#e9a23b','#f6efdc'],['#c0688f','#f6efdc']]),(.06,.18),cards=6,sz=.06)
    if half: # фахверк
        for x in half: m.beam('WoodDark',(x,y0,z1+.03),(x,h if axis=='x' else front(x+W)-.1,z1+.03),.14,.08,up=(0,0,1),nu=3,j=.006,col=(1.1,1.05,1))
        m.beam('WoodDark',(-W,h-.05,z1+.04),(W,h-.05,z1+.04),.16,.09,up=(0,0,1),nu=4,j=.006,col=(1.1,1.05,1))
    # дверь
    c=V(doorx,y0,z1)
    for i in range(4): m.beam(door,c+V(-.37+i*.247,.03,.03),c+V(-.37+i*.247,1.94,.03),.24,.05,up=(0,0,1),j=.004,nu=2,col=m.tone(.1))
    m.quad('GlowWindow',c+V(-.25,1.15,.062),c+V(.25,1.15,.062),c+V(.25,1.7,.062),c+V(-.25,1.7,.062),(1,1,1),lines=False,noao=True); m.beam(door,c+V(0,1.15,.07),c+V(0,1.7,.07),.04,.03,up=(0,0,1))
    for y in(1.1,1.75,.3): m.beam(door,c+V(-.46,y,.065),c+V(.46,y,.065),.09,.03,up=(0,0,1),col=(.82,.82,.82))
    for sx in(-1,1): m.beam('Trim',c+V(sx*.57,0,.05),c+V(sx*.57,2.0,.05),.13,.1,up=(0,0,1),nu=2)
    m.beam('Trim',c+V(-.68,2.05,.06),c+V(.68,2.05,.06),.16,.13,up=(0,0,1))
    for i in range(2): m.box('Stone',c+V(0,-.1-.16*i,.28+.26*i),(1.35+.15*i,.16,.55),j=.02,col=m.tone(.08)*1.08)
    # крыша
    def slope(e0,e1,r0,r1):
        if rk=='metal': metalroof(m,rm,e0,e1,r0,r1,.44,.06)
        else: shingles(m,rm,e0,e1,r0,r1,.46,.44,.06)
    ov=.35; k=rise/(D if axis=='x' else W); e=(D if axis=='x' else W)+ov; ey=h-ov*k+.1; T=.38; L=(W if axis=='x' else D)+T; ty=ry+.12
    P=(lambda a,y,s:V(s,y,a)) if axis=='x' else (lambda a,y,s:V(a,y,-s))
    slope(P(e,ey,-L),P(e,ey,L),P(0,ty,-L),P(0,ty,L)); slope(P(-e,ey,L),P(-e,ey,-L),P(0,ty,L),P(0,ty,-L))
    for sl in(-L,L):
        for sa in(-1,1): m.beam('Trim',P(sa*e,ey-.1,sl),P(0,ty-.1,sl),.17,.06,up=P(0,0,1)-P(0,0,0),nu=2)
    for sa in(-1,1): q=[P(sa*e,ey-.04,-L),P(sa*e,ey-.04,L),P(0,ty-.04,L),P(0,ty-.04,-L)]; m.quad('WoodDark',*(q[::-1] if sa>0 else q),(.7,.7,.7),lines=False); m.beam('Trim',P(sa*e,ey-.06,-L),P(sa*e,ey-.06,L),.1,.05,up=P(1,0,0)-P(0,0,0),nu=4)
    for i in range(7):
        a=-L+2*L*i/7;b=-L+2*L*(i+1)/7; s=lambda x:-.06*math.sin(math.pi*(x+L)/2/L)
        for sz in(-1,1): m.beam(rm,P(sz*.1,ty+.02+s(a),a),P(sz*.1,ty+.02+s(b),b+.02),.24,.04,up=P(sz*k,1,0)-P(0,0,0),col=m.tone(.06)*1.12)
    if axis=='z': window(m,(0,h+rise*.38,z1+.03),.62,.66,(0,0,1),cross=(1,1))
    if chim:
        m.push((chim[0],0,chim[1])); yb=h+.2; n=int((ry+.75-yb)/.19)
        for r in range(n):
            y=yb+r*.19
            for q in range(4): m.push((0,y,0),RY(q*math.pi/2)); m.box('Brick',(-.1+.03*(r%2),0,.24),(.3,.175,.12),j=.008,col=m.tone(.16,.04)); m.box('Brick',(.17+.03*(r%2),0,.24),(.2,.175,.12),j=.008,col=m.tone(.16,.04)); m.pop()
        m.box('Stone',(0,yb+n*.19,0),(.76,.12,.76),j=.012); m.box('WoodDark',(0,yb+n*.19+.063,0),(.36,.01,.36),col=(.3,.3,.3)); m.pop()
    flowers(m,(-W*.62,0,z1+.32),W*.65,.4,8,['#f6efdc','#e9a23b','#c0688f'],(.15,.36),cards=9,sz=.07); flowers(m,(W*.72,0,z1+.32),W*.5,.4,7,['#f6efdc','#8d86c2','#d8604a'],(.15,.36),cards=7,sz=.07)
    if extra: extra(m,W,D,h,rise,z1)
    m.save(dist=1.4,rays=16,power=.52)
def awning(m,x0,x1,y,z,d=1.0,dr=.38,c=('#c8574a','#f1e4c6'),n=None):
    A,B=m.mat('ClothStripeA',c[0]),m.mat('ClothStripeB',c[1]); n=n or round((x1-x0)/.3); w=(x1-x0)/n
    for i in range(n):
        a,b=x0+i*w,x0+(i+1)*w; mt=(A,B)[i%2]; m.quad(mt,(b,y-dr,z+d),(b,y,z),(a,y,z),(a,y-dr,z+d),(1.05,1.05,1.05),nu=2); m.quad(mt,(a,y-dr,z+d),(b,y-dr,z+d),(b,y-.02,z+.01),(a,y-.02,z+.01),(.6,.6,.62),lines=False) if 0 else None
        P=[(a,y-dr,z+d),(a+w*.05,y-dr-.12,z+d+.01),(a+w*.5,y-dr-.2,z+d+.015),(b-w*.05,y-dr-.12,z+d+.01),(b,y-dr,z+d)]; m.add(mt,P,[(0,.2,1)]*5,(.92,.92,.92),[(0,0)]*5,(0,0),[(0,1,2),(0,2,3),(0,3,4)]); m.quad(mt,(a,y-dr-.01,z+d),(a,y-.01,z),(b,y-.01,z),(b,y-dr-.01,z+d),(.6,.58,.6),lines=False)
def loaf(m,c,kind=0,yaw=0):
    m.mat('RoundBread','#c98a43'); m.push(c,RY(yaw)); 
    if kind==0: m.ball('RoundBread',(0,.05,0),.1,8,sq=.7,top=1.3)
    else: m.tube('RoundBread',[(-.2,.05,0),(-.12,.06,0),(.12,.06,0),(.2,.05,0)],[.02,.055,.055,.02],7,col=m.tone(.1))
    m.pop()
def bakery():
    def ex(m,W,D,h,rise,z1):
        # витрина с хлебом, полосатый навес, вывеска-крендель
        x=-1.35; m.beam('Wood',(x-1.15,.92,z1+.32),(x+1.15,.92,z1+.32),.62,.07,col=(1.15,1.1,1.05),nu=3); window(m,(x,1.6,z1+.02),2.0,1.15,(0,0,1),cross=(3,1)); 
        for i in range(9): loaf(m,(x-.95+i*.235,.955,z1+.35+.09*(i%2)),1 if i%3==1 else 0,m.r.uniform(-.4,.4))
        for sx in(-1,1): m.beam('Wood',(x+sx*1.05,.3,z1+.05),(x+sx*1.05,.88,z1+.5),.08,.08)
        awning(m,x-1.3,x+1.3,2.55,z1+.03,1.05); 
        for sx in(-1,1): m.beam('MetalDark',(x+sx*1.28,2.0,z1),(x+sx*1.28,2.16,z1+1.02),.03,.03)
        # крендель на кронштейне
        m.beam('MetalDark',(1.75,2.75,z1),(1.75,2.75,z1+1.0),.05,.05); m.mat('RoundBread','#c98a43'); m.push((1.75,2.3,z1+.72),RY(.0)); 
        for sx in(-.18,.18): m.tube('MetalDark',[(sx,.28,0),(sx,.45,0)],.012,4,caps=(False,False))
        pts=[(math.sin(t)*.33*(1+.0*t),-.02+math.cos(t)*.0+(.28*abs(math.sin(t*1.0)) if 0 else 0),0) for t in np.linspace(0,1,2)]
        g=[]; 
        for t in np.linspace(-.35,1.35,19): a=math.pi*2*t; g.append((.34*math.sin(math.pi*2*(t-.5)*.92)*(1 if 0<=t<=1 else .75),-.24*math.cos(math.pi*2*(t-.5)*.92)*-1*(1),.05*math.cos(t*9)))
        m.tube('RoundBread',[(-.1,-.22,.05),(.06,.02,.06),(.26,.2,.0),(.36,.02,0),(.26,-.18,0),(0,-.26,0),(-.26,-.18,0),(-.36,.02,0),(-.26,.2,0),(-.06,.02,-.02),(.1,-.22,-.02)],[.045]*2+[.06]*7+[.045]*2,7,col=(1.1,1.05,1)); m.pop()
        m.push((-W+.5,0,z1+1.15),RY(.4)); 
        for sx in(-1,1): m.beam('Wood',(sx*.3,0,.12),(sx*.27,.95,0),.05,.05,up=(0,0,1)); m.beam('Wood',(sx*.3,0,-.16),(sx*.27,.95,0),.05,.05,up=(0,0,1))
        m.mat('PaintBoard','#4d5a52'); m.push((0,.55,.07),RX(-.13)); m.box('PaintBoard',(0,0,0),(.52,.62,.03),col=(1,1,1)); [m.box('Trim',(-.05+.03*(i%2),.17-i*.12,.02),(.32-.05*(i%2),.025,.01),col=(1.1,1.1,1.1)) for i in range(4)]; m.pop(); m.pop()
        for i,(x,z) in enumerate(((2.3,z1+.55),(2.75,z1+.75))): m.push((x,0,z)); m.mat('ClothSack','#d8c296'); m.lathe('ClothSack',[(.2,0),(.26,.12),(.24,.34),(.13,.46),(.17,.54)],9,cols=[(.8,.8,.8),(1,1,1),(1,1,1),(.85,.85,.85),(1.1,1.1,1.1)]); m.pop()
    cottage('bakery',44,3.1,2.05,2.8,1.75,'#edd7a8','PlankCream',('ShingleRed','#b5623f','s'),'#6d8b5a',doorx=1.05,wins=(),shopw=(-1.35,2.0),chim=(1.5,-.6),extra=ex,doorc='#6d8b5a',horizontal=True)
def cottage_a(): cottage('cottage_a',45,2.7,2.1,2.6,1.75,'#e8d9b8','PlasterWall',('ShingleRed','#b06a45','s'),'#7a8f5c',doorx=0,wins=(-1.6,1.6),half=(-2.0+-.0,-.9,.9,2.05),doorc='#8a5a3c',chim=(-1.5,-.5))
def cottage_b():
    def ex(m,W,D,h,rise,z1):
        m.beam('Wood',(1.3,.42,z1+.35),(2.4,.42,z1+.35),.32,.05,nu=2); [m.box('WoodDark',(x,.2,z1+.35),(.07,.4,.26)) for x in(1.45,2.25)]
    cottage('cottage_b',46,2.4,2.5,2.5,2.1,'#8fa3a8','PlankBlue',('Shingle','#93705a','s'),'#e6d6b0',doorx=0,wins=(-1.45,1.45),axis='z',chim=(1.3,-1.0),doorc='#b5563c',extra=ex)
def cottage_c(): cottage('cottage_c',47,2.9,2.0,2.5,1.6,'#c99a5c','PlankOchre',('RoofGreen','#6f8a72','metal'),'#ead9b4',doorx=-1.6,wins=(.1,1.8),chim=(1.6,-.5),doorc='#4f7f79',horizontal=True)
def stable_yard():
    # кузница: слева открытый навес с горном, справа конюшня с половинчатыми дверями
    m=M('stable_yard',48); mats(m,'WoodGrey','Wood','WoodDark','Trim','Stone','MetalDark','GlowWindow','Hay','Shingle'); m.mat('PlankOchre','#b98450'); m.mat('PaintDoor','#4f7f79'); m.mat('GlowFire','#ff9a3c'); m.mat('Brick','#a65f45')
    x0,xm,x1=-3.8,-.4,3.8; z0,z1=-2.1,1.5; h=2.7; ry=4.2; zc=(z0+z1)/2; D=(z1-z0)/2; y0=.2; tn=lambda u,y:m.tone(.13,.04)*(.86 if m.r.random()<.12 else 1)
    W=x1-xm; ds=[(.45,1.65),(2.4,3.6)]; hol=[(a,b,.1,2.35) for a,b in ds]; wall(m,'PlankOchre',(xm,0,z1),(x1,0,z1),y0,lambda u:h,.28,hol,2,ptone=tn); wall(m,'PlankOchre',(x1,0,z0),(x0,0,z0),y0,lambda u:h,.32,(),2,ptone=tn)
    sd=lambda u:h+(ry-h)*(1-abs(u-D)/D); wall(m,'PlankOchre',(x1,0,z1),(x1,0,z0),y0,sd,.28,(),2,br=[D],ptone=tn); wall(m,'PlankOchre',(xm,0,z0),(xm,0,z1),y0,sd,.28,(),2,br=[D],ptone=tn); window(m,(x1+.02,1.6,zc),.8,.8,(1,0,0))
    wall(m,'PlankOchre',(x0,0,z0),(x0,0,z1),h-.02,sd,.28,(),1,br=[D],ptone=tn)
    for i in range(6): a=xm+(x1-xm)*(i+.5)/6; m.blob('Stone',(a,.08,z1),(.75,.34,.3),1,.14,col=m.tone(.15),flat=.5) if not any(xm+q[0]-.1<a<xm+q[1]+.1 for q in ds) else None
    for a,b in ds:
        xa,xb=xm+a,xm+b; m.quad('WoodDark',(xa,.05,z1-.5),(xb,.05,z1-.5),(xb,2.35,z1-.5),(xa,2.35,z1-.5),(.42,.4,.42),lines=False,noao=True)
        for i in range(4): m.beam('PaintDoor',(xa+.15+i*.3,.08,z1+.03),(xa+.15+i*.3,1.22,z1+.03),.285,.06,up=(0,0,1),j=.005,col=m.tone(.1))
        for y in(.25,1.1): m.beam('Trim',(xa+.02,y,z1+.08),(xb-.02,y,z1+.08),.12,.04,up=(0,0,1))
        m.beam('Trim',(xa+.08,.3,z1+.08),(xb-.08,1.05,z1+.08),.1,.035,up=(0,0,1))
        for sx,x in((-1,xa),(1,xb)): m.beam('Trim',(x+sx*.05,.05,z1+.05),(x+sx*.05,2.4,z1+.05),.13,.1,up=(0,0,1),nu=2)
        m.beam('Trim',(xa-.15,2.43,z1+.05),(xb+.15,2.43,z1+.05),.15,.12,up=(0,0,1)); m.blob('Hay',((xa+xb)/2,1.0,z1-.35),(1.0,.8,.4),1,.2,2,(.95,.9,.85))
        pts=[((xa+xb)/2+math.sin(q)*.12,2.62-math.cos(q)*.13,z1+.06) for q in np.linspace(-2.5,2.5,8)]; m.tube('MetalDark',pts,.028,5,col=(1.5,1.4,1.25))
    # навес кузницы
    for x in(x0+.05,-2.2): m.beam('Wood',(x,-.05,z1+.85),(x,2.35,z1+.85),.18,.18,up=(0,0,1),nu=3,j=.008); m.beam('Wood',(x,1.8,z1+.85),(x+.5,2.3,z1+.85),.1,.09,up=(0,0,1))
    m.beam('Wood',(x0,-.05,z0),(x0,h,z0),.18,.18,nu=2); m.beam('Wood',(x0-.15,2.4,z1+.85),(xm,2.4,z1+.85),.17,.16,up=(0,0,1),nu=3)
    m.quad('Stone',(x0,.04,z1+.9),(xm,.04,z1+.9),(xm,.04,z0),(x0,.04,z0),(.75,.72,.7),nu=4,nv=4,lines=False)
    for r in range(4):
        for i in range(4): m.box('Brick',(-3.2+i*.36+.09*(r%2),.15+r*.21,-.55),(.34,.19,.95),j=.012,col=m.tone(.16,.05))
    m.blob('WoodDark',(-2.62,1.0,-.45),(1.1,.22,.75),1,.2,2,(.5,.45,.45)); [m.blob('GlowFire',(-2.62+m.r.uniform(-.3,.3),1.08,-.4+m.r.uniform(-.18,.18)),(.2,.14,.18),0,.1,col=(1,m.r.uniform(.6,1),.8)) for _ in range(7)]
    m.beam('Brick',(-2.62,1.0,-1.35),(-2.62,4.9,-1.35),.6,.6,nu=4,j=.01); m.box('Stone',(-2.62,4.95,-1.35),(.78,.12,.78),j=.01); m.box('WoodDark',(-2.62,5.02,-1.35),(.36,.01,.36),col=(.3,.3,.3))
    # наковальня и верстак
    m.tube('Wood',[(-1.5,0,1.75),(-1.5,.5,1.75)],[.24,.21],9,col=(1,1,1)); m.box('MetalDark',(-1.5,.56,1.75),(.24,.12,.2),col=(1.5,1.5,1.6)); m.box('MetalDark',(-1.5,.7,1.75),(.5,.16,.2),j=.004,col=(1.8,1.8,1.95)); m.tube('MetalDark',[(-1.27,.71,1.75),(-1.02,.74,1.75)],[.085,.015],7,col=(1.8,1.8,1.95)); m.beam('Wood',(-1.6,.83,1.7),(-1.25,.8,1.82),.03,.03); m.box('MetalDark',(-1.62,.84,1.69),(.08,.09,.17),col=(1.3,1.3,1.4))
    # крыша: конюшня + навес до столбов
    ex0,ex1=x0-.35,x1+.4; shingles(m,'Shingle',(xm-.05,h-.18,z1+.38),(ex1,h-.18,z1+.38),(xm-.05,ry+.12,zc),(ex1,ry+.12,zc),.46,.44,.04); shingles(m,'Shingle',(ex0,2.42,z1+1.25),(xm-.05,2.42,z1+1.25),(ex0,ry+.12,zc),(xm-.05,ry+.12,zc),.46,.44,.05); shingles(m,'Shingle',(ex1,h-.18,z0-.35),(ex0,h-.18,z0-.35),(ex1,ry+.12,zc),(ex0,ry+.12,zc),.48,.46,.07)
    m.quad('WoodDark',(ex0,ry+.05,zc),(xm,ry+.05,zc),(xm,2.36,z1+1.2),(ex0,2.36,z1+1.2),(.75,.72,.72),lines=False)
    for a,b in(((ex1,h-.25,z1+.4),(ex1,ry+.02,zc)),((ex1,h-.25,z0-.36),(ex1,ry+.02,zc)),((ex0,2.33,z1+1.26),(ex0,ry+.02,zc)),((ex0,h-.25,z0-.36),(ex0,ry+.02,zc)),((xm-.05,2.33,z1+1.26),(xm-.05,h-.1,z1+.35))): m.beam('Trim',a,b,.17,.06,up=(1,0,0),nu=2)
    for sz in(-1,1): m.beam('Shingle',(ex0,ry+.14,zc+sz*.1),(ex1,ry+.14,zc+sz*.1),.24,.04,up=(0,1,sz*.8),nu=8,col=(1.12,1.1,1.05))
    strawtuft(m,(.8,.03,z1+.5),.4,4); strawtuft(m,(2.7,.03,z1+.6),.35,3); lantern(m,(-.55,1.95,z1+.95),1.5)
    # колесо у стены
    m.push((1.62,.5,z1+.22),RY(math.pi/2)@RX(0)@RZ(.16)); wheel(m,.5,.09,'Wood',spokes=8,n=16); m.pop(); m.save(dist=1.5,rays=16,power=.65)
def windmill():
    m=M('windmill',49); mats(m,'Stone','WoodGrey','Wood','WoodDark','Trim','GlowWindow','MetalDark'); m.mat('PlasterWall','#e8dcc0'); m.mat('ShingleRed','#a85a3c'); m.mat('PaintDoor','#4f7f79'); m.mat('ClothSail','#efe3c8'); n=8
    R=lambda y:2.35-1.0*y/6.4; ph=math.pi/8
    for r in range(3):
        for i in range(16): a=2*math.pi*(i+.5*(r%2))/16; rr=R(r*.36)+.05; m.push((math.sin(a)*rr,.18+r*.36,math.cos(a)*rr),RY(a)); m.blob('Stone',(0,0,0),(1.0,.44,.34),1,.14,col=m.tone(.15,.05),flat=.5); m.pop()
    ys=[1.0,2.4,3.8,5.2,6.4]
    for j in range(4):
        for i in range(n):
            a0,a1=ph+2*math.pi*i/n,ph+2*math.pi*(i+1)/n; p=lambda a,y:V(math.sin(a)*R(y),y,math.cos(a)*R(y)); m.quad('PlasterWall',p(a0,ys[j]),p(a1,ys[j]),p(a1,ys[j+1]),p(a0,ys[j+1]),m.tone(.05),nu=2,lines=False)
    for i in range(n): a=ph+2*math.pi*i/n; p=lambda y:V(math.sin(a)*(R(y)+.03),y,math.cos(a)*(R(y)+.03)); m.beam('WoodDark',p(.95),p(6.45),.16,.12,up=(math.sin(a),0,math.cos(a)),nu=4,col=(1.15,1.1,1.05))
    for y in(3.75,6.4): strip(m,'WoodDark',circ(R(y)+.1,y-.1,n,ph=ph),circ(R(y)+.1,y+.1,n,ph=ph),(1.15,1.1,1.05),smooth=False)
    # балкон
    for i in range(16): a0,a1=2*math.pi*i/16,2*math.pi*(i+1)/16; r0,r1=R(2.6)-.05,R(2.6)+.62; q=lambda a,r,y:V(math.sin(a)*r,y,math.cos(a)*r); m.quad('WoodGrey',q(a1,r1,2.6),q(a1,r0,2.6),q(a0,r0,2.6),q(a0,r1,2.6),m.tone(.13)); m.quad('WoodGrey',q(a0,r1,2.5),q(a1,r1,2.5),q(a1,r1,2.6),q(a0,r1,2.6),(.8,.8,.8)); m.quad('WoodDark',q(a0,r1,2.5),q(a0,r0,2.5),q(a1,r0,2.5),q(a1,r1,2.5),(.6,.6,.6),lines=False); m.beam('WoodGrey',q(a0,r1-.05,2.6),q(a0,r1-.05,3.3),.07,.07); m.beam('WoodGrey',q(a0,r1-.05,3.3),q(a1,r1-.05,3.3),.08,.06); m.beam('WoodGrey',q(a0,r1-.05,2.95),q(a1,r1-.05,2.95),.05,.05)
    for i in range(8): a=2*math.pi*i/8+.2; q=lambda r,y:V(math.sin(a)*r,y,math.cos(a)*r); m.beam('WoodDark',q(R(1.8),1.8),q(R(2.6)+.5,2.5),.1,.1)
    # дверь, окна
    z=R(.8)*math.cos(ph)+.12; 
    for i in range(4): m.beam('PaintDoor',(-.38+i*.25,.12,z+.12),(-.38+i*.25,2.0,z-.08),.245,.06,up=(0,0,1),j=.004,nu=2,col=m.tone(.1))
    for sx in(-1,1): m.beam('Trim',(sx*.58,.0,z+.16),(sx*.58,2.05,z-.06),.14,.12,up=(0,0,1))
    m.beam('Trim',(-.68,2.12,z-.04),(.68,2.12,z-.04),.16,.14,up=(0,0,1)); m.box('Stone',(0,.07,z+.45),(1.5,.16,.6),j=.02,col=(1.05,1.05,1.05))
    window(m,(0,4.6,R(4.6)*math.cos(ph)+.03),.6,.8,(0,0,1)); window(m,(R(4.6)*math.cos(ph)+.03,4.6,0),.6,.8,(1,0,0)); window(m,(-R(4.6)*math.cos(ph)-.03,4.6,0),.6,.8,(-1,0,0))
    # шапка
    rows=7
    for r in range(rows):
        y0,y1=6.35+r*.33,6.35+(r+1)*.33+.0; pr=lambda y:1.72*math.sqrt(max(0,1-((y-6.35)/2.42)**1.7))+.02; r0,r1=pr(y0)+.05,pr(y1); k=max(6,round(2*math.pi*r0/.42))
        for i in range(k): a0,a1=2*math.pi*(i+.5*(r%2))/k,2*math.pi*(i+1+.5*(r%2))/k; q=lambda a,rr,y:V(math.sin(a)*rr,y,math.cos(a)*rr); m.quad('ShingleRed',q(a1,r0,y0-.02),q(a1,r1,y1),q(a0,r1,y1),q(a0,r0,y0-.02),m.tone(.17,.05))
    disc(m,'ShingleRed',.75,8.6,10,col=(1.05,1,1),k=0); m.lathe('ShingleRed',[(.8,8.55),(.45,8.78),(0,8.86)],10,(1.1,1.05,1)); m.ball('MetalDark',(0,8.95,0),.14,8,(1.5,1.4,1.2))
    # крылья (отдельный узел Sails крутится в save_nodes)
    b=dict(m.g); m.g={}; 
    m.tube('Wood',[(0,0,-.9),(0,0,.3)],.13,8); m.ball('MetalDark',(0,0,.32),.2,8,(1.4,1.3,1.2))
    for i in range(4):
        m.push(R=RZ(i*math.pi/2)); m.beam('Wood',(0,0,.1),(0,3.9,.1),.13,.1,up=(0,0,1),nu=3)
        for k in range(8): m.beam('WoodGrey',(-.1,.75+k*.43,.12),(.92,.75+k*.43,.02),.05,.04,up=(0,0,1))
        m.beam('WoodGrey',(.9,.7,.02),(.9,3.85,.02),.05,.05,up=(0,0,1)); m.beam('WoodGrey',(.45,.7,.07),(.45,3.85,.07),.04,.04,up=(0,0,1))
        for k in range(7):
            q=[(.05,.77+k*.43,.09),(.9,.77+k*.43,-.0),(.9,.77+(k+1)*.43,-.0),(.05,.77+(k+1)*.43,.09)]; m.quad('ClothSail',*q,m.tone(.05)*(1.05-.02*k),lines=False,noao=True); m.quad('ClothSail',*[V(*p)-V(0,0,.01) for p in q[::-1]],(.85,.85,.88),lines=False,noao=True)
        m.pop()
    m.parts=[('Sails',m.g,(0,6.55,1.95))]; m.g=b; m.spin=('Sails',14.0); m.save(dist=1.2,rays=16,power=.5)
def stall():
    m=M('stall',50); mats(m,'Wood','WoodGrey','Trim','WoodDark'); X,Z=1.35,.85; y=2.3
    for sx in(-1,1): m.beam('Wood',(sx*X,-.05,Z),(sx*X,y,Z),.11,.11,nu=2,j=.006); m.beam('Wood',(sx*X,-.05,-Z),(sx*X,y+.35,-Z),.11,.11,nu=2,j=.006); m.beam('Wood',(sx*X,y,Z),(sx*X,y+.35,-Z),.09,.09)
    for k in range(3): m.beam('WoodGrey',(-X-.1,.92,.3+k*.24),(X+.1,.92,.3+k*.24),.23,.06,nu=3,j=.006,col=m.tone(.12))
    for i in range(10): x=-X+(2*X)*(i+.5)/10; m.beam('WoodGrey',(x,.05,.92),(x,.88,.92),.26,.05,up=(0,0,1),j=.006,col=m.tone(.15))
    awning(m,-X-.25,X+.25,y+.62,-Z-.2,2.35,.42,c=('#5f8f8a','#f1e4c6')); 
    m.mat('RoundApple','#c0452f'); m.mat('RoundPumpkin','#e0802f'); m.mat('WoodStem','#7d8a45'); m.mat('FoliageLeaf','#6d8a3f')
    for x,k in((-.95,0),(-.3,1),(.35,2)):
        m.push((x,.95,.52),RX(.2)); m.box('Wood',(0,.05,0),(.56,.12,.46),j=.006); 
        for i in range(12):
            p=((i%4-1.5)*.125,.15+m.r.uniform(-.01,.02),(i//4-1)*.13)
            if k==0: m.ball('RoundApple',p,.065,7,m.tone(.15))
            if k==1: loaf(m,(p[0],p[1]-.03,p[2]),0) if i%2 else None
            if k==2: m.ball('RoundPumpkin',p,.065,6,m.tone(.1)*V(1.1,1.3,1))
        m.pop()
    pumpkingeo(m,(1.0,1.06,.5),.17); pumpkingeo(m,(1.85,.22,.75),.3); pumpkingeo(m,(1.75,.15,1.2),.2,(1.05,1.1,1)); flowers(m,(-1.75,0,.9),.5,.5,10,['#d8604a','#f6efdc','#e9a23b'],(.2,.45),cards=7,sz=.07); m.save(dist=.9)
def bridge():
    m=M('bridge',151); mats(m,'WoodGrey','Wood','WoodDark','Stone'); L=16.; W=4.4; Y=lambda z:.5*(1-(2*z/L)**2)**1.0+.03; n=46
    for i in range(n): z=-L/2+L*(i+.5)/n; m.beam('WoodGrey',(-W/2-m.r.uniform(0,.12),Y(z)-.04,z),(W/2+m.r.uniform(0,.12),Y(z)-.04+m.r.uniform(-.012,.012),z+m.r.uniform(-.02,.02)),L/n*.97,.09,j=.008,nu=3,col=m.tone(.15,.04)*1.05,skip='-y')
    k=8
    for sx in(-1,1):
        for i in range(k): a=-L/2+L*i/k;b=-L/2+L*(i+1)/k; x=sx*(W/2-.05); m.beam('Wood',(x,Y(a)-.24,a),(x,Y(b)-.24,b),.3,.26,up=(sx,0,0),nu=2); m.beam('Wood',(x,Y(a)+1.0,a),(x,Y(b)+1.0,b),.13,.11,up=(0,1,0),nu=2,j=.004); m.beam('Wood',(x,Y(a)+.55,a),(x,Y(b)+.55,b),.11,.07,up=(sx,0,0),nu=2,j=.004)
        for i in range(k+1): z=-L/2+L*i/k; x=sx*(W/2-.05); m.beam('Wood',(x,Y(z)-(1.9 if 1<i<k-1 else .5),z),(x,Y(z)+1.12,z),.17,.17,nu=3,j=.008); m.beam('Wood',(x+sx*.05,Y(z)+.1,z),(x+sx*.05,Y(z)+.9,z+.55),.07,.06) if 0 else None
    for z in(-3.2,3.2):
        for sx in(-1,1):
            for q in range(5): a=q*1.25; m.blob('Stone',(sx*1.6+math.cos(a)*.5,-1.2,z+math.sin(a)*.5),(.9,.9,.8),1,.16,col=m.tone(.15),flat=.5)
        m.beam('WoodDark',(-W/2,-.0,z),(W/2,-.0,z),.28,.28)
    m.save(dist=.9,ground=False)
