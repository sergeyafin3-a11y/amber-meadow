from village import *
import math
def pier():
    m=M('pier',301); mats(m,'WoodGrey','Wood','WoodDark'); W=2.5; L=11.; n=34; Y=.3
    for i in range(n): z=-.2+L*(i+.5)/n; m.beam('WoodGrey',(-W/2-m.r.uniform(0,.13),Y-.04,z),(W/2+m.r.uniform(0,.13),Y-.04+m.r.uniform(-.014,.014),z+m.r.uniform(-.025,.025)),L/n*.95,.08,j=.008,nu=3,col=m.tone(.17,.05)*1.05)
    for sx in(-1,1):
        m.beam('Wood',(sx*(W/2-.25),Y-.18,-.2),(sx*(W/2-.25),Y-.18,L-.25),.2,.2,nu=6)
        for z in(1.2,3.8,6.4,8.6,10.6): h=.55 if z in(3.8,8.6) else .95; m.tube('Wood',[(sx*(W/2+.02),-2.4,z),(sx*(W/2+.03),h,z)],[.12,.1],8,capmat='WoodDark',capcol=(1.3,1.2,1.1))
        for z in(3.8,8.6): pass
    for z in(1.2,3.8,6.4,8.6,10.6): m.beam('WoodDark',(-W/2,Y-.34,z),(W/2,Y-.34,z),.16,.16)
    # канат между высокими столбиками слева, справа вход в лодку
    m.mat('ClothRope','#c9a878')
    for a,b in((1.2,6.4),(6.4,10.6)):
        p=[(-W/2-.02,.8-.34*math.sin(math.pi*t/7),a+(b-a)*t/7) for t in range(8)]; m.tube('ClothRope',p,[.028]*8,6)
    m.save(dist=.9,ground=False)
def boat():
    m=M('boat',302); mats(m,'Wood','WoodGrey','WoodDark'); m.mat('PaintBoat','#5f8f8a'); m.mat('PaintTrim','#efe0bd'); L=3.6
    # шпангоуты: полуширина и борт по длине
    def rib(t): # t -1..1 корма..нос
        w=.68*(1-max(0,t)**2.4)*(1-.28*max(0,-t)**2); h=.52+.2*max(0,t)**2+.06*max(0,-t)**2; return max(w,.02),h
    n=14; k=5
    for sg in(1,-1):
        for j in range(k-1):
            for i in range(n):
                P=[]
                for (a,b) in((i,j),(i+1,j),(i+1,j+1),(i,j+1)):
                    t=-1+2*a/n; w,h=rib(t); s=b/(k-1); P.append((sg*w*math.sin(math.pi/2*(.18+.82*s))**.8*(1 if b else .55),.02+h*s**1.35+.05*max(0,t),t*L/2))
                c=tuple(np.array((1,1,1))*(1.0+.05*((i+j)%2)-(0.12 if j==0 else 0))); mt='PaintTrim' if j==k-2 else 'PaintBoat'
                q=P if sg<0 else P[::-1]; m.quad(mt,*q,c); m.quad('Wood',*q[::-1],(.78,.74,.7))
        r=[]
        for i in range(n+1): t=-1+2*i/n; w,h=rib(t); r.append((sg*(w+.02),.03+h+.05*max(0,t),t*L/2))
        m.tube('Wood',r,[.036]*(n+1),6)
    for i in range(n):
        a=-1+2*i/n; b=a+2/n; wa=rib(a)[0]*.5; wb=rib(b)[0]*.5; m.quad('Wood',(-wa,.07,a*L/2),(-wb,.07,b*L/2),(wb,.07,b*L/2),(wa,.07,a*L/2),(.8,.75,.7))
    w,h=rib(-1); m.beam('PaintBoat',(-w*.92,h*.55,-L/2),(w*.92,h*.55,-L/2),h*.95,.06,up=(0,1,0)) 
    for z,ww in((-1.15,.56),(-.1,.64),(.85,.5)): m.beam('Wood',(-ww,.36,z),(ww,.36,z),.3,.05,nu=3,j=.006)
    for sg in(1,-1): # вёсла лежат вдоль борта
        m.tube('WoodGrey',[(sg*.34,.42,-1.3),(sg*.42,.46,1.0)],[.026,.024],7); m.blob('Wood',(sg*.43,.47,1.18),(.075,.02,.24),1,.05)
    m.save(dist=.9,ground=False)
def loom():
    m=M('loom',303); mats(m,'Wood','WoodGrey','WoodDark'); m.mat('ClothWeave','#b9603f'); m.mat('ClothCream','#f1e2c0'); m.mat('ClothBlue','#5d86a0'); m.mat('ClothMust','#d99b3a')
    for sx in(-1,1): m.beam('Wood',(sx*.72,-.05,0),(sx*.72,1.75,-.1),.11,.1,nu=4,j=.006); m.beam('Wood',(sx*.72,.1,-.35),(sx*.72,.1,.4),.1,.1,j=.006)
    for y in(.35,1.6): m.tube('Wood',[(-.86,y,-.03),(.86,y,-.03)],[.06,.06],9,capmat='WoodDark')
    for i in range(27): x=-.58+1.16*i/26; m.tube('ClothCream',[(x,.4,.0),(x,1.58,.0)],[.006,.006],4)
    y=.4
    for c,h in(('ClothWeave',.13),('ClothCream',.04),('ClothBlue',.1),('ClothCream',.03),('ClothMust',.12),('ClothWeave',.05),('ClothCream',.05),('ClothBlue',.08)): m.beam(c,(-.6,y+h/2,.01),(.6,y+h/2,.01),h,.022,up=(0,1,0),nu=6,j=.003); y+=h
    for i,c in enumerate(('ClothWeave','ClothBlue','ClothMust')): m.ball(c,(.95+i*.21,.1,.25-.1*(i%2)),.105,9,(1,1,1))
    m.save(dist=.9)
def pitchfork(): # вилы в руках: начало у развилки, черенок вверх
    m=M('pitchfork',311); mats(m,'Wood'); m.mat('MetalDark','#6d6a68')
    m.tube('Wood',[(0,-.02,0),(.004,.7,.004),(0,1.36,0)],[.019,.021,.020],7); m.tube('MetalDark',[(-.10,-.035,0),(-.05,-.005,0),(.05,-.005,0),(.10,-.035,0)],[.011]*4,6); m.tube('MetalDark',[(0,.10,0),(0,-.01,0)],[.024,.022],7)
    for x in(-.10,0,.10): m.tube('MetalDark',[(x,-.03 if x else 0,0),(x*1.1,-.17,.012),(x*1.05,-.34,.045)],[.010,.009,.003],5)
    m.save(dist=.5,ground=False)
def net():
    m=M('net',304); mats(m,'WoodGrey','Wood'); m.mat('ClothRope','#c9a878'); m.mat('RoundFloat','#c65a3c')
    for sx in(-1,1): m.beam('WoodGrey',(sx*1.3,-.05,0),(sx*1.3,1.5,0),.09,.09,j=.006)
    m.beam('WoodGrey',(-1.45,1.45,0),(1.45,1.45,0),.08,.07)
    f=lambda x,s:(x,1.42-(1.0+.12*math.sin(x*4))*s-.1*math.cos(x*1.2)*s,.05*math.sin(x*5+s*3))
    for i in range(15): x=-1.2+2.4*i/14; m.tube('ClothRope',[f(x+(.17*(q%2)),q/6) for q in range(7)],[.009]*7,4)
    for q in range(7): m.tube('ClothRope',[f(-1.2+2.4*i/14,q/6) for i in range(15)],[.009]*15,4)
    for i in range(6): p=f(-1.1+2.2*i/5,1.0); m.ball('RoundFloat',p,.055,7,(1,1,1))
    m.save(dist=.9)
