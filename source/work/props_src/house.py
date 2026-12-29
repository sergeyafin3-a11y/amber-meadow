from ranch import *
def smoke(): pass
def house():
    m=M('house',41); mats(m,'PlankCream','Trim','RoofBlue','Wood','WoodGrey','WoodDark','Stone','GlowWindow','MetalDark'); m.mat('PaintDoor','#4f7f79'); m.mat('PaintShutter','#5b8a86'); m.mat('Brick','#a65f45')
    W=3.15; z0,z1=-2.75,1.45; h=2.75; y0=.42; zc=(z0+z1)/2; D=(z1-z0)/2; ry=4.75; pz=2.85
    for a,b,n in[((-W,0,z1),(W,0,z1),9),((W,0,z1),(W,0,z0),7),((-W,0,z0),(-W,0,z1),7)]:
        a,b=V(*a),V(*b); s=np.linalg.norm(b-a)/n
        for i in range(n): p=a+(b-a)*(i+.5)/n; al=abs(b[0]-a[0])>1; m.blob('Stone',p+V(0,.18,0),(s*1.08 if al else .3,.56,.3 if al else s*1.08),1,.14,col=m.tone(.15,.05),flat=.5)
    def tn(u,y): return m.tone(.09,.03)*(.9 if y<.7 else 1)*(np.array([.86,.88,.9]) if m.r.random()<.12 else 1)
    door=(W-.52,W+.52,y0,2.45); wl=(.75,1.85,1.15,2.25); wr=(2*W-1.85,2*W-.75,1.15,2.25)
    wall(m,'PlankCream',(-W,0,z1),(W,0,z1),y0,None,.24,[door,wl,wr],horizontal=True,H=h,ptone=tn); wall(m,'PlankCream',(W,0,z0),(-W,0,z0),y0,None,.26,(),horizontal=True,H=h,ptone=tn)
    top=lambda u:h+(ry-h)*(1-abs(u-D)/D)
    for sx in(1,-1):
        a,b=((W,0,z1),(W,0,z0)) if sx>0 else ((-W,0,z0),(-W,0,z1)); wall(m,'PlankCream',a,b,y0,None,.24,(),horizontal=True,H=h,ptone=tn)
        wall(m,'PlankCream',a,b,h,top,.26,(),1,br=[D],ptone=tn); m.beam('Trim',(sx*(W+.03),h,z1+.02),(sx*(W+.03),h,z0),.14,.07,up=(sx,0,0),nu=3)
        window(m,(sx*(W+.02),1.7,zc+.2),.9,1.0,(sx,0,0),cross=(1,1),shutters='PaintShutter'); window(m,(sx*(W+.02),3.55,zc),.55,.6,(sx,0,0),cross=(1,1))
        for z in(z0,z1): m.beam('Trim',(sx*(W+.0),y0-.05,z),(sx*(W+.0),h,z),.2,.2,up=(0,0,1),nu=3,j=.006)
    for u in(wl,wr): window(m,((u[0]+u[1])/2-W,1.7,z1+.02),1.0,1.0,(0,0,1),cross=(1,1),shutters='PaintShutter')
    # дверь
    c=V(0,y0,z1); 
    for i in range(4): m.beam('PaintDoor',c+V(-.37+i*.247,.03,.03),c+V(-.37+i*.247,1.98,.03),.24,.05,up=(0,0,1),j=.004,nu=2,col=m.tone(.1))
    m.quad('GlowWindow',c+V(-.25,1.25,.062),c+V(.25,1.25,.062),c+V(.25,1.75,.062),c+V(-.25,1.75,.062),(1,1,1),lines=False,noao=True); m.beam('PaintDoor',c+V(0,1.25,.07),c+V(0,1.75,.07),.04,.03,up=(0,0,1)); m.beam('PaintDoor',c+V(-.25,1.5,.07),c+V(.25,1.5,.07),.04,.03,up=(0,0,1))
    for y in(1.22,1.79,.35): m.beam('PaintDoor',c+V(-.46,y,.065),c+V(.46,y,.065),.09,.03,up=(0,0,1),col=(.82,.82,.82))
    m.blob('MetalDark',c+V(.36,.98,.1),(.09,.09,.09),1,0,col=(2.2,1.7,.9))
    for sx in(-1,1): m.beam('Trim',c+V(sx*.57,0,.05),c+V(sx*.57,2.05,.05),.13,.1,up=(0,0,1),nu=2)
    m.beam('Trim',c+V(-.68,2.09,.06),c+V(.68,2.09,.06),.16,.13,up=(0,0,1))
    # крыльцо
    for i in range(22): x=-W+.05+(2*W-.1)*(i+.5)/22; m.beam('Wood',(x,y0-.03,z1),(x,y0-.03+m.r.uniform(-.008,.008),pz+m.r.uniform(-.02,.04)),(2*W-.1)/22*.97,.06,col=m.tone(.13)*1.05,nu=2,j=.004)
    m.beam('WoodDark',(-W,.27,pz-.05),(W,.27,pz-.05),.2,.08,up=(0,0,1),nu=4,col=(1.2,1.2,1.2)); 
    for x in(-W+.1,-1.05,1.05,W-.1): m.box('Stone',(x,.12,pz-.12),(.3,.28,.26),j=.02)
    for i in range(3): 
        for k in range(2): m.beam('Wood',(-.95,.31-i*.13,pz+.1+i*.24+k*.12),(.95,.31-i*.13,pz+.1+i*.24+k*.12),.12,.06,j=.006,nu=2,col=m.tone(.12)*1.02)
        m.box('WoodDark',(0,.2-i*.09,pz+.06+i*.24),(1.8,.18-i*.03,.04))
    prh=1.32; pxs=[-W+.1,-1.05,1.05,W-.1]; ph=.44
    for x in pxs: m.beam('Trim',(x,y0-.05,pz-.1),(x,prh+.1,pz-.1),.14,.14,up=(0,0,1),nu=2,j=.006); m.box('Trim',(x,prh+.13,pz-.1),(.2,.06,.2),j=.004)
    for x0,x1 in((pxs[0],pxs[1]),(pxs[2],pxs[3])):
        m.beam('Trim',(x0,prh,pz-.1),(x1,prh,pz-.1),.12,.07); m.beam('Trim',(x0,.58,pz-.1),(x1,.58,pz-.1),.07,.06); n=8
        for i in range(1,n): x=x0+(x1-x0)*i/n; m.beam('Trim',(x,.58,pz-.1),(x,prh-.02,pz-.1),.07,.035,up=(0,0,1),j=.003)
    for sx in(-1,1): m.beam('Trim',(sx*(W-.1),prh,z1),(sx*(W-.1),prh,pz-.1),.12,.07); m.beam('Trim',(sx*(W-.1),.58,z1),(sx*(W-.1),.58,pz-.1),.07,.06); [m.beam('Trim',(sx*(W-.1),.58,z1+.22+k*.25),(sx*(W-.1),prh-.02,z1+.22+k*.25),.07,.035,up=(sx,0,0)) for k in range(4)]
    # козырёк над дверью на двух столбах
    cw,cz,cy,ct=1.0,z1+.98,2.42,2.98
    for sx in(-1,1): m.beam('Trim',(sx*.86,y0,cz-.1),(sx*.86,cy,cz-.1),.12,.12,up=(0,0,1),nu=3,j=.005); m.beam('Trim',(sx*.86,cy-.02,z1),(sx*.86,cy-.02,cz+.05),.1,.1)
    m.beam('Trim',(-cw,cy+.02,cz-.1),(cw,cy+.02,cz-.1),.12,.1,up=(0,0,1)); m.tri('PlankCream',(-cw+.05,cy+.06,cz-.08),(cw-.05,cy+.06,cz-.08),(0,ct-.04,cz-.08),(1,1,1)); m.blob('MetalDark',(0,cy+.24,cz-.05),(.16,.16,.05),1,0,col=(2.2,1.7,.9))
    for sx in(1,-1):
        A=lambda x,y:((x,y,cz+.12),(x,y,z1)) if sx>0 else ((-x,y,z1),(-x,y,cz+.12)); a_,b_=A(cw+.2,cy-.02);c_,d_=A(0,ct+.06); metalroof(m,'RoofBlue',a_,b_,c_,d_,.36,0,nv=1); m.beam('Trim',(sx*(cw+.2),cy-.07,cz+.12),(0,ct,cz+.12),.13,.05,up=(0,0,1))
    # крыша: южный скат переходит в навес крыльца
    ov=.42; ex=W+.42
    metalroof(m,'RoofBlue',(-ex,h-.12,z1+.28),(ex,h-.12,z1+.28),(-ex,ry+.12,zc),(ex,ry+.12,zc),.43,.06); metalroof(m,'RoofBlue',(ex,h-.28,z0-.35),(-ex,h-.28,z0-.35),(ex,ry+.12,zc),(-ex,ry+.12,zc),.43,.06)
    for sx in(-1,1):
        m.beam('Trim',(sx*ex,h-.23,z1+.3),(sx*ex,ry+.0,zc),.2,.06,up=(sx,0,0),nu=2); m.beam('Trim',(sx*ex,h-.39,z0-.36),(sx*ex,ry+.0,zc),.2,.06,up=(sx,0,0),nu=2)
    m.beam('Trim',(-ex,h-.19,z1+.27),(ex,h-.19,z1+.27),.12,.05,up=(0,0,1),nu=5)
    for i in range(8):
        a=-ex+2*ex*i/8;b=-ex+2*ex*(i+1)/8; s=lambda x:-.06*math.sin(math.pi*(x+ex)/2/ex)
        for sz in(-1,1): m.beam('RoofBlue',(a,ry+.13+s(a),zc+sz*.1),(b+.02,ry+.13+s(b),zc+sz*.1),.24,.035,up=(0,1,sz*.8),col=m.tone(.06)*1.15)
    # мансардное окошко
    m.push((0,3.5,0)); dz=.62; w=.62
    m.box('PlankCream',(0,.05,zc+D*.62-.3),(1.24,1.0,1.1),col=(1,1,1),skip='-y'); window(m,(0,.1,zc+D*.62+.26),.66,.62,(0,0,1),cross=(1,1))
    zf=zc+D*.62+.5; zb=zc+.15
    for sx in(1,-1):
        A=lambda x,y,q:((x,y,zf),(x,y,q)) if sx>0 else ((-x,y,q),(-x,y,zf)); a,b=A(.86,.38,zb+.62);c,d=A(0,1.02,zb); metalroof(m,'RoofBlue',a,b,c,d,.4,0,nv=1); m.beam('Trim',(sx*.86,.34,zf),(0,.98,zf),.14,.05,up=(0,0,1))
    m.tri('PlankCream',(-.62,.53,zf-.2),(.62,.53,zf-.2),(0,.95,zf-.2),(1,1,1)); m.pop()
    # труба кирпичная и железная
    m.push((-1.95,0,zc-.35))
    for r in range(9):
        y=3.9+r*.19
        for k in range(4):
            m.push((0,y,0),RY(k*math.pi/2)); m.box('Brick',(-.13+.03*(r%2),0,.27),(.34,.175,.13),j=.008,col=m.tone(.16,.04)); m.box('Brick',(.18+.03*(r%2),0,.27),(.24,.175,.13),j=.008,col=m.tone(.16,.04)); m.pop()
    m.box('Stone',(0,5.62,0),(.86,.12,.86),j=.012); m.box('WoodDark',(0,5.7,0),(.4,.03,.4),col=(.35,.35,.35)); m.box('Brick',(0,5.74,0),(.5,.14,.5),j=.01); m.box('WoodDark',(0,5.815,0),(.34,.01,.34),col=(.3,.3,.3)); m.pop()
    m.push((2.0,0,zc+.55)); m.tube('MetalDark',[(0,4.0,0),(0,5.25,0)],.1,10,col=(1.35,1.35,1.4)); m.lathe('MetalDark',[(.21,5.27),(.17,5.33),(0,5.42)],10,(1.35,1.35,1.4)); m.lathe('MetalDark',[(.0,5.26),(.21,5.27)][::-1],10,(.7,.7,.7)); strip(m,'MetalDark',circ(.115,4.7,10),circ(.115,4.76,10),(1.7,1.7,1.7)); m.pop()
    # цветы, лавка, фонарь, половик
    for x in(-1.25,1.25):
        m.push((x,.0,pz+.42)); m.lathe('Brick',[(.13,0),(.17,.24),(.19,.24),(.19,.29),(.16,.29)],9,(1.15,1.1,1.05)); flowers(m,(0,.26,0),.4,.36,9,['#d8604a','#f2c04a','#f6efdc'],(.1,.26),cards=6,sz=.07); m.pop()
    for u in(wl,wr):
        x=(u[0]+u[1])/2-W; m.box('Wood',(x,1.0,z1+.2),(1.15,.2,.24),j=.008); flowers(m,(x,1.08,z1+.2),1.0,.2,12,['#d8604a','#f6efdc','#e58fa0'],(.06,.2),cards=8,sz=.06)
    m.mat('ClothRug','#b0583f'); m.box('ClothRug',(0,y0+.015,z1+.5),(1.0,.02,.6),col=(1,1,1)); m.box('ClothRug',(0,y0+.018,z1+.5),(.8,.022,.42),col=(1.5,2.2,1.9))
    lantern(m,(.85,2.0,z1+.2),1.3); m.beam('MetalDark',(.85,2.4,z1),(.85,2.4,z1+.24),.03,.03)
    m.push((-2.1,y0,z1+.36)); 
    for k in range(2): m.beam('Wood',(-.6,.4,-.1+k*.17),(.6,.4,-.1+k*.17),.16,.05,nu=2)
    for sx in(-1,1): m.box('WoodDark',(sx*.5,.2,-.02),(.07,.4,.3))
    m.pop()
    flowers(m,(-2.2,0,pz+.25),1.9,.4,14,['#f6efdc','#e9a23b','#c0688f'],(.15,.38),cards=12,sz=.07); flowers(m,(2.2,0,pz+.25),1.9,.4,14,['#f6efdc','#e9a23b','#d8604a'],(.15,.38),cards=12,sz=.07)
    m.save(dist=1.5,rays=18,power=.52)
