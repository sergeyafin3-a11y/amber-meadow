# Уют и праздник: поленница, колесо, корзины, стог с вилами, пикник, бидоны, зрители, шатёр, стрелка поворота, шашечки финиша
from village import *
def srgb(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16)/255 for i in(0,2,4)])*.94 # в Compatibility цвет вершин читается как sRGB
W='PaintAny'
def new(n,s): m=M(n,s); mats(m,'Wood','WoodGrey','WoodDark','MetalDark','Rope','Hay'); m.mat(W,'#ffffff'); m.mat('RoundAny','#ffffff'); m.mat('ClothAny','#ffffff'); return m
def fw(m,x,y,z,r,L,c=None):
    c=m.tone(.16,.05) if c is None else c
    m.tube('BarkTree',[(x,y,z-L/2),(x+m.r.uniform(-.02,.02),y,z+L/2+m.r.uniform(-.04,.06))],r,7,capmat='WoodCut',capcol=(1,1,1),col=c,ring=1)
def firewood():
    m=new('firewood',201); m.mat('BarkTree','#7a5a42'); m.mat('WoodCut','#dcb67c')
    for r_ in range(4):
        n=8-r_%2
        for i in range(n): fw(m,-1.05+i*.27+(r_%2)*.135+m.r.uniform(-.015,.015),.15+r_*.232,m.r.uniform(-.03,.03),.128*m.r.uniform(.88,1.05),.62)
    for sx in(-1,1):
        for z in(-.2,.2): m.beam('WoodGrey',(sx*1.3,-.05,z),(sx*1.34,1.25,z),.08,.08,j=.006)
    for k in range(3): m.beam('WoodGrey',(-1.45,1.33-.09*k,-.32+k*.3),(1.45,1.34-.09*k,-.32+k*.3),.31,.04,nu=3,j=.008,col=m.tone(.14))
    m.push((2.2,0,.45)); m.tube('BarkTree',[(0,-.05,0),(0,.42,0)],[.31,.27],9,capmat='WoodCut',capcol=(1,1,1))
    m.beam('Wood',(.02,.44,.02),(-.42,1.02,.12),.045,.05); m.box('MetalDark',(.0,.47,.02),(.2,.13,.035),RZ(-.9),col=(1.5,1.5,1.55)); m.pop()
    for x,z,a in[(1.75,.95,.4),(2.75,.85,1.9),(2.4,1.15,1.1),(2.75,.1,2.6)]: q=V(math.cos(a),0,math.sin(a))*.2; m.tube('WoodCut',[V(x,.07,z)-q,V(x,.07,z)+q],.075,5,col=m.tone(.1))
    strawtuft(m,(-1.5,.02,.3),.35,3); m.save(dist=.6,rays=14)
def old_wheel():
    m=new('old_wheel',202); m.push((0,.62,0),RX(-.28)); R=.62
    for i in range(12):
        a,b=i*math.pi/6,(i+1)*math.pi/6; m.beam('Wood',(math.cos(a)*R,math.sin(a)*R,0),(math.cos(b)*R,math.sin(b)*R,0),.1,.09,up=(0,0,1),col=m.tone(.12))
    for i in range(8): a=i*math.pi/4+.2; m.beam('WoodGrey',(0,0,0),(math.cos(a)*R,math.sin(a)*R,0),.055,.05,up=(0,0,1))
    m.tube('WoodDark',[(0,0,-.12),(0,0,.14)],.12,8); m.pop()
    flowers(m,(0,0,.28),1.5,.5,14,['#f6efdc','#e9a23b','#d8604a','#7c86c8'],(.15,.42),cards=9,sz=.08); m.save(dist=.5,rays=12)
def basket(m,x,z,r,h,fill,y=0):
    m.push((x,y,z)); m.lathe('Wood',[(r*.72,0),(r*.95,h*.5),(r,h),(r*1.06,h),(r*1.06,h*.93)],8,col=np.array([1.15,.95,.72]),ribs=(10,.05,.35)); m.lathe('WoodDark',[(r*.94,h*.8),(.001,h*.82)],10,col=(.7,.7,.7))
    for i in range(8 if fill else 0): a=i*2.4; q=r*.62*math.sqrt((i+.3)/9); m.ball('RoundAny',(math.cos(a)*q,h*.98+.05*(1-i/9),math.sin(a)*q),r*.26,5,srgb(fill[i%len(fill)]))
    A=np.linspace(0,math.pi,7); m.tube('Rope',[(math.cos(t)*r,h+math.sin(t)*r*1.05,0) for t in A],.022,4,caps=(False,False),col=(.85,.7,.5)); m.pop()
def baskets():
    m=new('baskets',203); rd=['#c8412f','#d65a3a','#c8412f','#d99a3a']; gr=['#a9b04a','#c4b64c']
    basket(m,-.36,0,.33,.32,rd); basket(m,.38,.12,.29,.28,gr); basket(m,.05,.58,.24,.22,['#e08a3a','#d8743a'])
    for x,z in[(.8,.45),(-.55,.5),(.62,.72)]: m.ball('RoundAny',(x,.07,z),.075,6,srgb('#c8412f'))
    m.save(dist=.5,rays=12)
def hay_fork():
    m=new('hay_fork',204); m.blob('Hay',(0,.3,0),(2.1,1.7,1.8),2,.2,2.,(.95,.92,.84),cut=0,topcol=(1.12,1.08,1)); 
    for i in range(6): a=i*1.05; strawtuft(m,(math.cos(a)*.95,.02,math.sin(a)*.82),.4,3)
    A,B=V(.35,.75,.25),V(1.05,2.05,.55); m.tube('Wood',[A,B],.026,5); d=nz(B-A); s=nz(np.cross(d,(0,0,1)))
    for q in(-1,0,1): m.tube('MetalDark',[A+s*q*.02,A+s*q*.1-d*.08,A+s*q*.12-d*.4],.014,4,col=(1.4,1.4,1.4))
    m.save(dist=.6,rays=12)
def picnic():
    m=new('picnic',205); n=6; S=1.05; c1,c2=srgb('#c9543f'),srgb('#f1e4c6')
    for i in range(n):
        for j in range(n):
            f=lambda a,b:V((a/n*2-1)*S,.03+.02*math.sin(a*2.1+b*1.7),(b/n*2-1)*S*.8); k=(i%2)+(j%2); m.quad('ClothAny',f(i,j+1),f(i+1,j+1),f(i+1,j),f(i,j),col=[c2,(c1+c2)/2,c1][k]*1.0,lines=False,n=(0,1,0),noao=True)
    basket(m,-.45,-.25,.27,.24,['#d9a35a','#e2b56c'],.03)
    m.lathe('RoundAny',[(.09,.04),(.11,.12),(.1,.26),(.07,.3),(.075,.33)],8,col=srgb('#e9dfc8')); m.ball('RoundAny',(.42,.1,.2),.08,6,srgb('#c8412f')); m.ball('RoundAny',(.55,.1,.08),.08,6,srgb('#c8412f'))
    m.push((.45,.045,-.3)); m.lathe('RoundAny',[(.2,0),(.22,.03),(.001,.02)],10,col=srgb('#efe6d2')); m.lathe('RoundAny',[(.15,.02),(.13,.09),(.001,.11)],9,col=srgb('#d59a4e')); m.pop(); m.save(dist=.4,rays=12)
def milk_cans():
    m=new('milk_cans',206)
    for x,z,s in[(-.27,0,1),(.24,.16,.92)]: m.push((x,0,z)); m.lathe('MetalDark',[(.16*s,0),(.185*s,.05),(.185*s,.38*s),(.1*s,.5*s),(.1*s,.56*s),(.14*s,.58*s),(.13*s,.64*s),(.001,.66*s)],10,col=(2,2,1.95)); m.pop()
    m.box('WoodGrey',(0,-.0,.05),(1.1,.06,.7),j=.01); m.save(dist=.4,rays=12)
SK=['#e8b48c','#d99c72','#b97a52','#efc4a0']; HR=['#4b2e1e','#8a5230','#d9a24f','#2e2320','#b5603a','#cfc4b4']; SH=['#c8574a','#f1e4c6','#e0a13c','#5f8f9c','#7a8f5c','#8d7bb0','#d98a6a']; PT=['#4a5f7a','#6d4c35','#5c5a4c','#7a4a3c']
def person(m,x,z,s,pose,rot,k):
    r=m.r; mark={g:len(v) for g,v in m.g.items()}; m.push((x,0,z),RY(rot)*s if 0 else RY(rot)); C='ClothCrowd'; sk=srgb(r.choice(SK)); hr=srgb(r.choice(HR)); sh=srgb(SH[k%len(SH)]); pt=srgb(r.choice(PT)); dress=r.random()<.42; q=lambda v:[(a*s,b*s) for a,b in v]
    if dress: m.lathe(C,q([(.25,.32),(.2,.62),(.13,.86),(.16,1.08),(.15,1.24),(.06,1.32)]),6,cols=[sh*.75,sh*.9,sh,sh,sh*1.05,sh])
    else: m.lathe(C,q([(.15,.74),(.16,.86),(.155,1.0),(.175,1.2),(.06,1.32)]),6,cols=[pt,sh*.8,sh,sh*1.05,sh])
    for sx in(-1,1):
        m.tube(C,[(sx*.085*s,0,.02),(sx*.08*s,.8*s,0)],[.06*s,.08*s],4,caps=(False,False),col=sk if dress else pt); m.box(C,(sx*.085*s,.04,.05),(.11*s,.08,.23*s),col=srgb('#4a3226'))
        a=V(sx*.17,1.2,0)*s; 
        if pose==1 or (pose==2 and sx>0): e,h=V(sx*.3,1.38,.06)*s,V(sx*.27,1.66,.08)*s
        elif pose==3: e,h=V(sx*.25,1.0,.12)*s,V(sx*.05,1.08,.27)*s
        else: e,h=V(sx*.24,.98,.02)*s,V(sx*.22,.76,.08)*s
        m.tube(C,[a,e,h],[.055*s,.048*s,.04*s],4,col=sh*.92,caps=(False,False)); m.ball(C,h,.052*s,4,sk)
        if pose==2 and sx>0: # флажок
            m.tube(C,[h-V(0,.1,0),h+V(.02,.5,0)],.012,3,col=srgb('#a98258')); t=h+V(.02,.5,0); fc=srgb(r.choice(SH)); m.quad(C,t-V(0,.24,0),t+V(.34,-.2,.03),t+V(.34,.02,.03),t,col=fc,lines=False); m.quad(C,t,t+V(.34,.02,.03),t+V(.34,-.2,.03),t-V(0,.24,0),col=fc*.9,lines=False)
    hc=V(0,1.47,.01)*s; m.ball(C,hc,.135*s,6,sk,sq=1.1,top=1.02)
    if r.random()<.45: m.push(hc+V(0,.07*s,0)); hc_=srgb(r.choice(['#e2bf74','#8a5a36','#c8574a','#d8c08a'])); m.lathe(C,q([(.001,-.012),(.26,-.02),(.27,.01),(.135,.03),(.12,.13),(.001,.15)]),7,col=hc_); m.pop(); m.ball(C,hc+V(0,-.0,-.035)*s,.14*s,5,hr)
    else: m.ball(C,hc+V(0,.035,-.035)*s,.15*s,6,hr); 
    if dress: m.ball(C,hc+V(0,-.06,-.12)*s,.1*s,5,hr)
    m.pop(); al=((k*.377)%1)*.98+.01
    for g,v in m.g.items():
        for P in v[mark.get(g,0):]: P[2][:,3]=al
def crowd(name,seed,sc):
    m=new(name,seed); m.mat('ClothCrowd','#ffffff')
    for i in range(5): person(m,-1.6+i*.8+m.r.uniform(-.12,.12),m.r.uniform(-.25,.25),sc[i],[1,2,3,0,2,1,3][(i+seed)%7],m.r.uniform(-.35,.35),i+seed)
    m.save(ao=False)
def crowd_a(): crowd('crowd_a',207,[1,.95,.68,1.05,.98])
def crowd_b(): crowd('crowd_b',212,[1.04,.72,1,.96,.64])
def tent():
    m=new('tent',213); n=10; R=2.3; c1,c2=srgb('#c8574a'),srgb('#f3e6c8'); P=lambda i,r,y:V(math.sin(i*2*math.pi/n+math.pi/n)*r,y,math.cos(i*2*math.pi/n+math.pi/n)*r)
    for i in range(n):
        c=c1 if i%2 else c2; m.quad('ClothAny',P(i,R*1.12,2.05),P(i+1,R*1.12,2.05),P(i+1,R*.5,2.95),P(i,R*.5,2.95),col=c,nu=1); m.tri('ClothAny',P(i,R*.5,2.95),P(i+1,R*.5,2.95),(0,3.9,0),c*1.05)
        a,b=P(i,R*1.12,2.05),P(i+1,R*1.12,2.05); mm=(a+b)/2-V(0,.34,0); m.tri('ClothAny',a,mm,b,(c2 if i%2 else c1)*.95)
        if i not in(n-1,): m.quad('ClothAny',P(i,R,0),P(i+1,R,0),P(i+1,R,2.1),P(i,R,2.1),col=c*.93,nu=1); m.quad('ClothAny',P(i+1,R*.98,0),P(i,R*.98,0),P(i,R*.98,2.1),P(i+1,R*.98,2.1),col=c*.55,lines=False)
        m.beam('Wood',P(i,R*1.0,0),P(i,R*1.0,2.1),.08,.08)
    m.quad('ClothAny',V(-R,.02,R),V(R,.02,R),V(R,.02,-R),V(-R,.02,-R),col=srgb('#8a6a48')*.6,lines=False) if 0 else None
    m.tube('Wood',[(0,3.8,0),(0,4.7,0)],.035,5); m.mat('FoliageFlag','#ffffff'); c=srgb('#e0a13c'); f=V(0,4.65,0); m.add('FoliageFlag',[f,f-V(0,.42,0),f+V(.8,-.2,0)],[(0,.5,1)]*3,np.hstack([np.array([c,c*.9,c]),[[0],[0],[1.4]]]),[(.5,.5)]*3,(1,0),[(0,1,2)],True)
    m.save(dist=1.,rays=14,power=.5)
def turn_sign():
    m=new('turn_sign',214); 
    for sx in(-1,1): m.beam('Wood',(sx*.75,-.05,0),(sx*.75,1.75,0),.1,.09)
    for k in range(3): m.beam(W,(-1,1.02+k*.3,0),(1,1.02+k*.3,0),.29,.05,up=(0,0,1),nu=3,col=srgb('#f1e4c6')*m.r.uniform(.94,1.04))
    for f in(1,-1):
        for i in range(2):
            x=-.38+i*.7; z=.04*f
            for s in(1,-1): a,b,c,d=(x-.2,1.32,z),(x+.12,1.32,z),(x-.16,1.32+s*.42,z),(x-.48,1.32+s*.42,z); q=(a,b,c,d) if s*f>0 else (a,d,c,b); m.quad(W,*q,col=srgb('#c25b3f'),lines=False)
    m.save(dist=.4,rays=10)
def finish_line(): # поперёк дорожки: вдоль Z 9.4 м
    m=new('finish_line',215)
    for i in range(3):
        for j in range(16): x,z=-.78+i*.52,-4.7+j*.5875; k=(i+j)%2; m.quad('ClothAny',(x,.0,z+.5875),(x+.52,.0,z+.5875),(x+.52,.0,z),(x,.0,z),col=srgb('#3d302b') if k else srgb('#f7eeda'),lines=False,n=(0,1,0),noao=True)
    m.save(ao=False)
