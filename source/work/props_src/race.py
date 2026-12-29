from village import *
def pole(m,a,b,r,cols,n=7,seg=8):
    a,b=np.asarray(a,float),np.asarray(b,float)
    for i in range(seg): m.tube('PaintPole',[a+(b-a)*i/seg,a+(b-a)*(i+1)/seg],r,n,caps=(i==0,i==seg-1),col=srgb(cols[i%len(cols)])*m.r.uniform(.94,1.05))
def hurdle():
    m=M('hurdle',120); mats(m,'Wood','Hay','Rope'); m.mat('PaintPole','#ffffff'); X=4.3
    for i in range(8):
        x=-X+.6+i*(2*X-1.2)/7; m.push((x,.225,m.r.uniform(-.03,.03)),RY(m.r.uniform(-.05,.05))); m.box('Hay',(0,0,0),(1.03,.45,.46),j=.025,col=m.tone(.07),nu=2)
        for q in(-.25,.25): m.box('Rope',(q,.003,0),(.03,.465,.48),j=.005,col=(.75,.6,.5))
        m.pop(); straws(m,(x,.42,.1),(0,1,.4),5,.14,sp=.3); strawtuft(m,(x,.02,.3),.4,1)
    pole(m,(-X+.1,.68,0),(X-.1,.69,0),.055,['#ead9b4','#c25b3f'],seg=9); pole(m,(-X+.1,.55,.05),(X-.1,.54,.05),.05,['#c25b3f','#ead9b4'],seg=9)
    for sx in(-1,1):
        m.beam('Wood',(sx*X,-.05,0),(sx*X,1.15,0),.16,.16,nu=2,j=.008); m.box('Wood',(sx*X,.04,0),(.16,.08,.8),j=.006); m.beam('Wood',(sx*X,.05,.36),(sx*X,.6,.05),.08,.07); m.beam('Wood',(sx*X,.05,-.36),(sx*X,.6,-.05),.08,.07); m.ball('PaintPole',(sx*X,1.22,0),.1,8,srgb('#c25b3f'))
        flowers(m,(sx*(X-.05),0,.35),.7,.4,8,['#f6efdc','#e9a23b','#d8604a'],(.15,.35),cards=6,sz=.07)
    m.save(dist=.6)
FL=['#c8574a','#f1e4c6','#e0a13c','#6f98a0','#7a8f5c']
def pennant(m,a,b,h,col,lift=0):
    a,b=np.asarray(a,float),np.asarray(b,float); c=(a+b)/2-V(0,h,0)+V(0,0,lift); m.mat('FoliageFlag','#ffffff'); col=srgb(col); n=nz(np.cross(b-a,c-a))*-1; n=n if n[2]>0 else -n
    m.add('FoliageFlag',[a,b,c,(a+b)/2],[nz(n+V(0,.35,0))]*4,np.hstack([np.array([col,col,col*.9,col*1.08]),[[0],[0],[1.3],[.1]]]),[(.5,.5)]*4,(1,0),[(0,3,2),(3,1,2)],True)
def garland(m,a,b,sag,n,h=.32):
    a,b=np.asarray(a,float),np.asarray(b,float); f=lambda t:a+(b-a)*t-V(0,sag*4*t*(1-t),0); m.tube('Rope',[f(t) for t in np.linspace(0,1,9)],.013,4,caps=(False,False))
    for i in range(n): pennant(m,f((i+.14)/n),f((i+.86)/n),h*m.r.uniform(.92,1.08),FL[i%len(FL)],m.r.uniform(-.03,.08))
def flags():
    m=M('flags',121); mats(m,'Wood','Rope'); m.mat('PaintPole','#ffffff')
    for sx in(-1,1): m.beam('Wood',(sx*3,-.05,0),(sx*3,3.0,0),.1,.1,nu=3,j=.006); m.ball('PaintPole',(sx*3,3.07,0),.09,8,srgb('#e0a13c'))
    garland(m,(-3,2.9,0),(3,2.9,0),.5,14); m.save(dist=.5)
def barrier():
    m=M('barrier',122); mats(m,'Trim','WoodGrey'); m.beam('Trim',(-1,-.05,0),(-1,1.02,0),.13,.13,nu=2,j=.006); m.beam('Trim',(-1.02,.95,.06),(1.02,.95,.06),.17,.06,up=(0,0,1),nu=3,j=.006); m.beam('Trim',(-1.02,.55,.06),(1.02,.55,.06),.13,.05,up=(0,0,1),nu=3,j=.006); m.box('Trim',(-1,1.04,.0),(.18,.05,.2),j=.004); m.beam('Trim',(-1,.05,-.45),(-1,.75,-.05),.08,.07); m.save(dist=.5)
LET={'С':[((1,1),(0,1)),((0,1),(0,0)),((0,0),(1,0))],'Т':[((0,1),(1,1)),((.5,1),(.5,0))],'А':[((0,0),(.5,1)),((.5,1),(1,0)),((.22,.4),(.78,.4))],'Р':[((0,0),(0,1)),((0,1),(.9,.95)),((.9,.95),(.9,.5)),((.9,.5),(0,.45))]}
def text(m,mat,s,c,h,z,w=.62,col=(1,1,1)):
    n=len(s); W=n*h*w*1.45; x=c[0]-W/2+h*w*.22
    for ch in s:
        for a,b in LET[ch]: m.beam(mat,(x+a[0]*h*w,c[1]+a[1]*h-h/2,z),(x+b[0]*h*w,c[1]+b[1]*h-h/2,z),h*.17,.05,up=(0,0,1),col=col)
        x+=h*w*1.45
def race_arch():
    m=M('race_arch',123); mats(m,'Wood','Trim','Rope','WoodDark'); m.mat('PaintPole','#ffffff'); m.mat('PaintBanner','#b5503c'); X=5.05; H=4.4
    for sx in(-1,1):
        for z in(-.35,.35): m.beam('Wood',(sx*X,-.1,z),(sx*(X-.02),H+.3,z),.2,.2,nu=4,j=.01)
        for i in range(4): a=.3+i*1.0; m.beam('Wood',(sx*X,a,-.35 if i%2 else .35),(sx*X,a+.95,.35 if i%2 else -.35),.1,.08,up=(1,0,0)); m.beam('Wood',(sx*X,a,-.4),(sx*X,a,.4),.11,.1)
        m.box('Hay' if m.mat('Hay',PAL['Hay']) else '',(sx*(X+.0),.23,.72),(1.0,.46,.5),j=.03,col=(1,1,1),nu=2); m.box('Hay',(sx*(X+.05),.23,-.72),(1.0,.46,.5),j=.03,col=(.95,.95,.95),nu=2); m.box('Hay',(sx*(X+.1),.68,.7),(.9,.42,.46),j=.03,col=(1.05,1.05,1.05),nu=2); flowers(m,(sx*(X+.05),0,1.15),1.2,.4,12,['#f6efdc','#e9a23b','#d8604a'],(.15,.4),cards=9,sz=.075)
        m.beam('Wood',(sx*X,H+.3,0),(sx*X,H+1.25,0),.06,.06); f=V(sx*X,H+1.2,0); pennant(m,f,f-V(0,.5,0),0,'#e0a13c') if 0 else None; m.mat('FoliageFlag','#ffffff'); c=srgb('#e0a13c'); m.add('FoliageFlag',[f,f-V(0,.42,0),f+V(.75,-.2,0),f+V(.35,-.03,.03),f+V(.35,-.38,.03)],[(0,.5,1)]*5,np.hstack([np.array([c,c*.9,c*1.05,c,c*.92]),[[0],[0],[1.6],[.6],[.6]]]),[(.5,.5)]*5,(1,0),[(0,1,4),(0,4,3),(3,4,2)],True)
    m.beam('Wood',(-X-.3,H+.25,0),(X+.3,H+.25,0),.22,.9,up=(0,1,0) if 0 else (0,0,1),nu=8,j=.01); m.beam('Wood',(-X-.2,3.25,.36),(X+.2,3.25,.36),.15,.12,up=(0,0,1),nu=8)
    # щит с надписью и шашечками
    for k in range(3): m.beam('PaintBanner',(-X+.1,3.5+k*.3,.44),(X-.1,3.5+k*.3,.44),.295,.05,up=(0,0,1),nu=8,col=m.tone(.06),j=.004)
    text(m,'Trim','СТАРТ',(0,3.8),.62,.5,col=(1.08,1.08,1.05)); m.mat('Trim',PAL['Trim'])
    for sx in(-1,1):
        for i in range(8):
            for j in range(3): x=sx*(2.55+i*.28); m.quad('WoodDark' if (i+j)%2 else 'Trim',(x-.14,3.38+j*.28,.475),(x+.14,3.38+j*.28,.475),(x+.14,3.66+j*.28,.475),(x-.14,3.66+j*.28,.475),(.62,.62,.66) if (i+j)%2 else (1.05,1.05,1.05))
    garland(m,(-X+.1,3.2,.42),(0,3.2,.42),.3,11,.3); garland(m,(0,3.2,.42),(X-.1,3.2,.42),.3,11,.3); m.save(dist=.9,rays=16,power=.55)
def grandstand():
    m=M('grandstand',124); mats(m,'WoodGrey','Wood','WoodDark','Trim','Rope'); m.mat('PaintPole','#ffffff'); m.mat('PlankOchre','#c98f4b'); X=5.; 
    for k in range(4): # ярусы: перед +Z ниже
        z=1.05-k*.68; y=.38+k*.42
        for q in range(2): m.beam('WoodGrey',(-X,y-.03,z+.25-q*.32),(X,y-.03,z+.25-q*.32),.31,.06,nu=8,col=m.tone(.1),j=.006)
        m.quad('WoodDark',(-X,y-.42,z+.41),(X,y-.42,z+.41),(X,y-.06,z+.41),(-X,y-.06,z+.41),(.85,.85,.85),nu=8,lines=False)
        m.beam('PlankOchre',(-X+.05,y+.38,z-.02),(X-.05,y+.38,z-.02),.34,.07,nu=8,col=m.tone(.08)*1.05,j=.006)
        for i in range(6): m.box('WoodDark',(-X+.4+i*(2*X-.8)/5,y+.17,z-.02),(.09,.36,.26))
    for sx in(-1,1):
        for k in range(5): y1=.55+k*.42; m.beam('PlankOchre',(sx*(X+.03),.0,1.35-k*.6),(sx*(X+.03),min(y1+.35,2.4),1.35-k*.6),.58,.06,up=(sx,0,0),nu=2,col=m.tone(.12))
    wall(m,'PlankOchre',(X,0,-1.5),(-X,0,-1.5),0,lambda u:2.7,.34,(),2); wall(m,'PlankOchre',(-X,1.4,-1.46),(X,1.4,-1.46),1.0,lambda u:2.65-1.4 if 0 else 2.65,.34,(),1)
    for x in(-X,-X/3,X/3,X): m.beam('Trim',(x,0,-1.45),(x,3.95,-1.45),.15,.15,nu=3,j=.006); m.beam('Trim',(x,3.9,-1.5),(x,3.45,.15),.1,.1); m.beam('Trim',(x,3.0,-1.4),(x,3.6,-.35),.08,.08)
    awning(m,-X-.25,X+.25,4.05,-1.75,1.95,.5,n=26)
    for sx in(-1,0,1): f=V(sx*X,4.85,-1.5); m.beam('Wood',(sx*X,3.9,-1.5),f+V(0,.05,0),.06,.06); m.mat('FoliageFlag','#ffffff'); c=srgb(FL[(sx+1)*2]); m.add('FoliageFlag',[f,f-V(0,.42,0),f+V(.75,-.2,0),f+V(.35,-.03,.03),f+V(.35,-.38,.03)],[(0,.5,1)]*5,np.hstack([np.array([c,c*.9,c*1.05,c,c*.92]),[[0],[0],[1.6],[.6],[.6]]]),[(.5,.5)]*5,(1,0),[(0,1,4),(0,4,3),(3,4,2)],True)
    m.beam('Trim',(-X,.95,1.5),(X,.95,1.5),.12,.07,nu=8); [m.beam('Trim',(-X+i*2*X/8,0,1.5),(-X+i*2*X/8,.95,1.5),.1,.09,nu=2) for i in range(9)]; garland(m,(-X,.9,1.56),(0,.9,1.56),.12,14,.24); garland(m,(0,.9,1.56),(X,.9,1.56),.12,14,.24); m.save(dist=1,rays=14,power=.6)
def cup():
    m=M('cup',125); m.mat('MetalGold','#e3a93c'); mats(m,'WoodDark','Trim'); m.box('WoodDark',(0,.05,0),(.26,.1,.26),j=.002,col=(1.1,1,1),taper=(.92,.92)); m.box('MetalGold',(0,.05,.125),(.14,.05,.012),RX(-.08),col=(1.15,1.15,1.1)); m.push((0,.1,0))
    m.lathe('MetalGold',[(.1,0),(.1,.02),(.045,.05),(.028,.1),(.04,.13),(.03,.15),(.09,.2),(.135,.28),(.15,.38),(.16,.41),(.145,.41),(.12,.3)],18,cols=[(.8,.75,.7),(1.1,1.1,1),(.85,.8,.75),(1.05,1,.95),(1.25,1.25,1.15),(.85,.8,.75),(.95,.9,.85),(1.05,1.05,1),(1.2,1.2,1.1),(1.35,1.35,1.2),(1.0,.9,.75),(.55,.45,.4)]); disc(m,'MetalGold',.12,.3,18,col=(.5,.42,.36),k=0)
    for sx in(-1,1): m.tube('MetalGold',[(sx*.14,.37,0),(sx*.22,.39,0),(sx*.245,.32,0),(sx*.19,.25,0),(sx*.11,.23,0)],.014,6,caps=(False,False),col=(1.2,1.2,1.1))
    # подкова на чаше
    m.tube('MetalGold',[(math.sin(a)*.045,.31-math.cos(a)*.05,.143) for a in np.linspace(-2.4,2.4,8)],.011,5,col=(1.5,1.5,1.4)); m.pop(); m.save(dist=.15,ground=False)
