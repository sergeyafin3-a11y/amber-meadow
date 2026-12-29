from village import *
def netcloth(m,f,nu,nv,r=.009,floats=True):
    for i in range(nu+1): m.tube('ClothRope',[f(i/nu,q/nv) for q in range(nv+1)],[r]*(nv+1),4)
    for q in range(nv+1): m.tube('ClothRope',[f(i/nu,q/nv) for i in range(nu+1)],[r]*(nu+1),4)
    if floats:
        for i in range(5): m.ball('RoundFloat',f((i+.5)/5,1.0),.07,7)
def hut_fish(): # рыбацкая хижина: помост на сваях, сеть и поплавки на стене, вёсла у двери
    def ex(m,W,D,h,rise,z1):
        mats(m,'WoodGrey'); m.mat('ClothRope','#c9a878'); m.mat('RoundFloat','#c65a3c'); m.mat('RoundFloatW','#efe2c2'); m.mat('PaintBoat','#5f8f8a')
        for i in range(16): x=-W-.25+(2*W+.5)*(i+.5)/16; m.beam('WoodGrey',(x,.3,z1+.05),(x+m.r.uniform(-.02,.02),.27,z1+1.75),(2*W+.5)/16*.94,.07,j=.008,nu=3,col=m.tone(.15,.05)*1.05,up=(0,1,0))
        for x in(-W-.1,-W*.35,W*.35,W+.1): m.tube('Wood',[(x,-.3,z1+1.62),(x,.95 if abs(x)<W*.5 else 2.35,z1+1.62)],[.09,.075],8,capmat='WoodDark')
        for a,b in((-W-.1,-W*.35),(W*.35,W+.1)): m.tube('ClothRope',[(a+(b-a)*t/7,.82-.16*math.sin(math.pi*t/7),z1+1.62) for t in range(8)],[.024]*8,6)
        for i in range(12): # козырёк из старых досок
            x=-W-.3+(2*W+.6)*(i+.5)/12; m.beam('Wood',(x,2.62,z1-.05),(x,2.3,z1+1.95),(2*W+.6)/12*.95,.05,j=.01,nu=2,col=m.tone(.16,.05),up=(0,1,.15))
        m.beam('Wood',(-W-.3,2.3,z1+1.62),(W+.3,2.3,z1+1.62),.1,.1)
        for i in range(8): x=-W-.1+(2*W+.2)*i/7; m.tube('ClothRope',[(x,2.24,z1+1.72),(x,2.02-.05*(i%2),z1+1.72)],[.01,.01],4); m.ball('RoundFloat' if i%2 else 'RoundFloatW',(x,1.94-.05*(i%2),z1+1.72),.085,8)
        netcloth(m,lambda u,v:(W+.07+.05*math.sin(u*9+v*4),2.35-1.5*v-.12*math.sin(u*math.pi),-1.4+2.6*u),14,8)
        for s,zz in((-1,.1),(-1,.36)): m.tube('WoodGrey',[(-W-.42,.0,zz),(-W-.08,1.9,zz)],[.03,.026],7); m.blob('PaintBoat',(-W-.05,2.1,zz),(.03,.3,.09),1,.05)
        m.push((W*.55,.34,z1+1.1),RY(.3)); m.lathe('WoodDark',[(.2,0),(.23,.3),(.22,.32)],10); m.tube('ClothRope',[(-.2,.32,0),(0,.62,0),(.2,.32,0)],[.014]*3,5)
        for i in range(4): m.blob('RoundFloatW',(-.08+.06*i,.36,.03*(-1)**i),(.05,.2,.03),1,.05,col=(.85,.95,1))
        m.pop()
    cottage('hut_fish',61,2.35,1.75,2.35,1.35,'#a7bfb6','PlankBlue',('Shingle','#7f7462','s'),'#d9c69c',doorx=.95,wins=(-1.0,),chim=(-1.4,-.5),doorc='#c06a40',horizontal=True,extra=ex)
def hut_log(): # сруб лесовика: брёвна в чашу, мох на крыше, резьба
    def ex(m,W,D,h,rise,z1):
        m.mat('RoundMoss','#7f8f4a')
        for sx in(-1,1):
            for z in(-D,D):
                for i in range(7): y=.45+i*.3; m.tube('Wood',[(sx*(W-.12),y,z),(sx*(W+.38),y+m.r.uniform(-.01,.01),z)],[.14,.135],8,capmat='WoodDark',capcol=(1.5,1.35,1.15),col=m.tone(.12)*.85); m.tube('Wood',[(sx*W,y+.15,z*.9),(sx*W,y+.15,z+(.4 if z>0 else -.4))],[.13,.13],8,capmat='WoodDark',capcol=(1.5,1.35,1.15),col=m.tone(.12)*.85)
        for i in range(16): a=m.r.uniform(-1,1); s=m.r.choice([-1,1]); u=m.r.uniform(.1,.95); m.blob('RoundMoss',(s*u*(W+.2),h+rise*(1-u)+.24,a*D),(m.r.uniform(.25,.5),.07,m.r.uniform(.25,.5)),1,.2,col=m.tone(.2,.05))
        # козырёк на резных столбах
        for sx in(-.95,.95): m.lathe
        for sx in(-.95,.95): m.push((sx,0,z1+1.05)); m.lathe('Wood',[(.12,0),(.12,.5),(.07,.6),(.13,.8),(.07,1.0),(.11,1.15),(.09,2.3)],8,lines=False); m.pop()
        for s in(-1,1): m.quad('Shingle',(0,2.95,z1-.1),(0,2.95,z1+1.35),(s*1.35,2.3,z1+1.35),(s*1.35,2.3,z1-.1),(1,1,1),nu=2,nv=2) if s<0 else m.quad('Shingle',(s*1.35,2.3,z1-.1),(s*1.35,2.3,z1+1.35),(0,2.95,z1+1.35),(0,2.95,z1-.1),(1,1,1),nu=2,nv=2)
        for s in(-1,1): m.beam('Trim',(0,2.97,z1+1.36),(s*1.4,2.28,z1+1.36),.16,.05,up=(0,0,1))
        m.ball('Wood',(0,2.95,z1+1.42),.13,8)
        # поленница под окном
        for r in range(3):
            for i in range(6-r%2): m.tube('Wood',[(-W+.35+i*.2+(r%2)*.1,.12+r*.18,z1+.2),(-W+.35+i*.2+(r%2)*.1,.12+r*.18,z1+.75)],[.095,.095],7,capmat='WoodDark',capcol=(1.7,1.5,1.25),col=m.tone(.16)*.9)
    cottage('hut_log',62,2.6,2.3,2.4,1.9,'#a0724a','PlankOchre',('Shingle','#6f7350','s'),'#6e8a5a',doorx=0,wins=(-1.65,1.65),axis='z',chim=(1.2,-1.0),doorc='#6e8a5a',horizontal=True,extra=ex)
def fish_rack():
    m=M('fish_rack',63); mats(m,'WoodGrey','Wood'); m.mat('ClothRope','#c9a878'); m.mat('RoundFish','#9fb4b8'); m.mat('RoundFishB','#c99a62')
    for sx in(-1,1):
        for s in(-1,1): m.beam('WoodGrey',(sx*1.0,-.05,s*.45),(sx*1.0,1.55,-s*.06),.08,.08,up=(1,0,0))
    for y,z in((1.45,0),(.95,.17),(.95,-.17)): m.tube('Wood',[(-1.2,y,z),(1.2,y,z)],[.035,.035],7)
    for k,(y,z) in enumerate(((1.45,0),(.95,.17))):
        for i in range(7): x=-.85+.28*i+.07*k; q='RoundFish' if (i+k)%2 else 'RoundFishB'; m.tube('ClothRope',[(x,y,z),(x,y-.1,z)],[.008,.008],4); m.blob(q,(x,y-.26,z),(.05,.17,.028),1,.05); m.tri(q,(x,y-.4,z),(x-.06,y-.5,z),(x+.06,y-.5,z)); m.tri(q,(x,y-.4,z),(x+.06,y-.5,z),(x-.06,y-.5,z))
    m.save(dist=.9)
def yarn_line(): # крашеные полотна и мотки на верёвке
    m=M('yarn_line',64); mats(m,'Wood','WoodDark'); m.mat('ClothRope','#c9a878'); C=['#c25f45','#e0a843','#5d86a0','#8a9a58','#b06a88','#f0dfba']
    for sx in(-1,1): m.tube('Wood',[(sx*2.1,-.1,0),(sx*2.1,1.95,0)],[.07,.055],8,capmat='WoodDark'); m.beam('Wood',(sx*2.1,1.8,-.3),(sx*2.1,1.8,.3),.06,.06)
    ln=lambda x:1.82-.14*(1-(x/2.1)**2)
    m.tube('ClothRope',[(-2.1+4.2*i/12,ln(-2.1+4.2*i/12),0) for i in range(13)],[.014]*13,5)
    x=-1.85
    for i,c in enumerate(C):
        k=m.mat('ClothDye%d'%i,c); w=.62 if i%2==0 else .42; L=1.15 if i%2==0 else .62; n=5
        for a in range(n):
            f=lambda u,v:(x+w*u,ln(x+w*u)-L*v,.05*math.sin(u*7+v*2+i)*v)
            for b in range(4): P=[f(a/n,b/4),f(a/n,(b+1)/4),f((a+1)/n,(b+1)/4),f((a+1)/n,b/4)]; m.quad(k,*P,lines=False); m.quad(k,*P[::-1],(.85,.85,.85),lines=False)
        x+=w+.13
    m.save(dist=.9)
def carving(): # деревянная лошадка на пне и стружка
    m=M('carving',65); mats(m,'Wood','WoodDark'); m.mat('RoundWood','#d9a366')
    m.tube('Wood',[(0,-.05,0),(0,.55,0)],[.36,.32],12,capmat='WoodDark',capcol=(1.7,1.5,1.25))
    for i in range(16): a=m.r.uniform(0,6.3); d=m.r.uniform(.4,.85); m.beam('RoundWood',(math.cos(a)*d,.03,math.sin(a)*d),(math.cos(a)*d+.1,.05,math.sin(a)*d+.05),.05,.012)
    m.save(dist=.9)
