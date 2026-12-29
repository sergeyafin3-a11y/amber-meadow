from parts import *
def wearred(m):
    def f(u,y):
        t=m.tone(.15,.03); 
        if m.r.random()<.11: t=t*np.array([1.18,1.65,1.7])*.92   # выгоревшая доска
        if m.r.random()<.10: t=t*.72
        return t
    return f
def cupola(m,ry):
    # башенка с флюгером-лошадкой
    m.push((0,ry+.05,-.6)); m.box('PlankRed',(0,.35,0),(.95,.9,.95),j=.01,col=(1.05,1,1),skip='-y+y')
    for s in range(4):
        R=RY(s*math.pi/2); m.push(R=R)
        for k in range(4): m.box('Trim',(0,.24+k*.13,.5),(.6,.05,.07),RX(.5),col=(1,1,1))
        for sx in(-1,1): m.box('Trim',(sx*.42,.4,.47),(.12,.8,.09),col=(1,1,1))
        a=.72; m.pop()
        m.push(R=R); m.quad('Shingle',(-a,.78,a),(a,.78,a),(.03,1.32,.03),(-.03,1.32,.03),(1.1,1.08,1.05),nu=2); m.quad('WoodDark',(a,.77,a),(-a,.77,a),(0,.78,0),(0,.78,0),(.6,.6,.6),lines=False); m.pop()
    m.tube('MetalDark',[(0,1.25,0),(0,2.0,0)],.022,5); m.beam('MetalDark',(-.3,1.55,0),(.3,1.55,0),.025,.025); m.beam('MetalDark',(0,1.55,-.3),(0,1.55,.3),.025,.025)
    sil=[(-.42,2.12),(-.3,2.28),(-.05,2.25),(.12,2.28),(.24,2.5),(.33,2.52),(.46,2.36),(.4,2.3),(.29,2.36),(.24,2.16),(.3,2.0),(.42,1.92),(.4,1.88),(.22,1.94),(.14,2.08),(-.12,2.08),(-.2,1.9),(-.34,1.8),(-.36,1.85),(-.26,1.94),(-.24,2.1),(-.36,2.14),(-.5,2.0)]
    from mathutils.geometry import tessellate_polygon
    from mathutils import Vector
    t=tessellate_polygon([[Vector((x,y,0)) for x,y in sil]])
    for sg in(1,-1):
        P=[(x,y,.012*sg) for x,y in sil]; tt=[]
        for a,b,c in t:
            n=np.cross(np.subtract(P[b],P[a]),np.subtract(P[c],P[a]))[2]; tt.append((a,b,c) if n*sg>0 else (a,c,b))
        m.add('MetalDark',P,[(0,0,sg)]*len(P),(1.3,1.2,1.1),[(0,0)]*len(P),(0,0),tt,True)
    m.pop()
def barngeo(name,seed,W,D,h,kx,ky,ry,gw,gh,beam,lf,wallc,roofc,cup=True):
    m=M(name,seed); mats(m,'PlankRed','WoodGrey','Wood','WoodDark','Trim','Shingle','Hay','GlowWindow','MetalDark','Stone','Rope')
    m.mat('PlankRed',wallc); m.mat('Shingle',roofc)
    def top(u):
        x=abs(u-W); return ry+(ky-ry)*x/kx if x<kx else ky+(h-ky)*(x-kx)/(W-kx)
    gate=(W-gw,W+gw,.0,gh); loft=(W-.8,W+.8,lf[0],lf[1])
    br=[W,W-kx,W+kx]; tn=wearred(m)
    # фундамент из камней
    for a,b,n in[((-W,0,D),(-gw-.1,0,D),5),((gw+.1,0,D),(W,0,D),5),((W,0,D),(W,0,-D),11),((-W,0,-D),(-W,0,D),11)]:
        a,b=V(*a),V(*b)
        for i in range(n): p=a+(b-a)*(i+.5)/n; s=np.linalg.norm(b-a)/n; m.blob('Stone',p+V(0,.12,0),(s*1.08 if abs(b[0]-a[0])>1 else .42,.42,.42 if abs(b[0]-a[0])>1 else s*1.08),1,.16,col=m.tone(.16,.05),flat=.5)
    y0=.22
    # перед: низ до балки, фронтон выше чуть выступает
    wall(m,'PlankRed',(-W,0,D),(W,0,D),y0,lambda u:min(top(u),beam),.31,[gate],3,ptone=tn,br=br)
    F=D+.09; wall(m,'PlankRed',(-W,0,F),(W,0,F),beam,lambda u:max(top(u),beam+.0),.31,[(loft[0],loft[1],loft[2],loft[3])],3,ptone=tn,br=br)
    wall(m,'PlankRed',(W,0,-D),(-W,0,-D),y0,lambda u:top(u),.34,(),3,ptone=tn,br=br)
    for sx in(1,-1):
        a,b=((W,0,D),(W,0,-D)) if sx>0 else ((-W,0,-D),(-W,0,D)); wall(m,'PlankRed',a,b,y0,lambda u:h+.1,.32,(),3,ptone=tn)
        for z in(-2.0,1.4): window(m,(sx*W+sx*.02,1.75,z),.85,.75,(sx,0,0),cross=(1,1))
    T='Trim'; z=F+.05
    m.beam(T,(-W-.02,beam,F+.06),(W+.02,beam,F+.06),.2,.12,up=(0,0,1),nu=6,j=.01)
    for sx in(-1,1):
        m.beam(T,(sx*W,y0,D+.05),(sx*W,beam-.1,D+.05),.2,.12,up=(0,0,1),nu=3,j=.008); m.beam(T,(sx*(W+.05),y0,D-.02),(sx*(W+.05),h,D-.02),.2,.1,up=(1,0,0),nu=3,j=.008)
        m.beam(T,(sx*W,h+.02,z),(sx*kx,ky-.04,z),.2,.1,up=(0,0,1),nu=2,j=.008); m.beam(T,(sx*kx,ky-.04,z),(0,ry-.1,z),.2,.1,up=(0,0,1),nu=2,j=.008)
        m.beam(T,(sx*(gw+.11),0,D+.07),(sx*(gw+.11),gh+.11,D+.07),.2,.14,up=(0,0,1),nu=3,j=.008)
    m.beam(T,(-gw-.3,gh+.11,D+.08),(gw+.3,gh+.11,D+.08),.22,.16,up=(0,0,1),nu=4,j=.008)
    # створки ворот распахнуты, серое дерево
    for sx in(-1,1):
        hinge=V(sx*(gw+.15),0,D+.16); ang=sx*math.radians(26); dr=V(sx*math.cos(ang*sx),0,math.sin(abs(ang))); nn=nz(np.cross((0,1,0),dr))*sx*-1
        nn=nn if nn[2]>0 else -nn
        nb=round(gw/.29); dl=nb*.285; dh=gh-.09
        for i in range(nb): u=.14+i*.285; m.beam('WoodGrey',hinge+dr*u+V(0,.1+m.r.uniform(-.03,.04),0),hinge+dr*u+V(0,dh+m.r.uniform(-.05,.05),0),.275,.06,up=nn,nu=3,j=.008,col=m.tone(.2,.05))
        q=nn*.055; c=(.86,.84,.82)
        for y in(.42,dh-.34): m.beam('WoodGrey',hinge+dr*.02+q+V(0,y,0),hinge+dr*dl+q+V(0,y+.02,0),.2,.05,up=nn,j=.008,col=c,nu=2)
        m.beam('WoodGrey',hinge+dr*.1+q*1.5+V(0,.5,0),hinge+dr*(dl-.06)+q*1.5+V(0,dh-.4,0),.17,.045,up=nn,j=.008,col=c,nu=2)
        for y in(.5,dh-.4): m.beam('MetalDark',hinge+dr*-.05+q*1.7+V(0,y,0),hinge+dr*.5+q*1.7+V(0,y,0),.07,.03,up=nn)
    # внутри: темнота, сено, тёплый отсвет
    m.mat('WoodInside','#5a3d2c'); zz=D-.02; bz=D-min(3.0,2*D-.6); H=gh+.05; gi=gw+.85
    m.quad('WoodInside',(-gi,0,bz),(gi,0,bz),(gi,H,bz),(-gi,H,bz),(.55,.5,.5),noao=True,lines=False)
    for sx in(-1,1):
        a,b=(sx*gi,0,bz),(sx*(gw+.01),0,zz); 
        if sx<0: m.quad('WoodInside',(-(gw+.01),0,zz),(-gi,0,bz),(-gi,H,bz),(-(gw+.01),H,zz),(.5,.46,.48),noao=True,lines=False)
        else: m.quad('WoodInside',(gi,0,bz),((gw+.01),0,zz),((gw+.01),H,zz),(gi,H,bz),(.5,.46,.48),noao=True,lines=False)
    m.quad('WoodInside',(-(gw+.01),H-.02,zz),((gw+.01),H-.02,zz),(gi,H-.02,bz),(-gi,H-.02,bz),(.35,.33,.36),noao=True,lines=False)
    m.quad('Hay',(-(gw+.01),.03,D+.25),((gw+.01),.03,D+.25),(gi,.03,bz),(-gi,.03,bz),(.82,.78,.72),nu=3,nv=3,lines=False)
    m.blob('Hay',(-.7,.35,bz+.7),(2.5,2.6,1.7),2,.2,2.,(1,.96,.86),cut=.0,topcol=(1.15,1.1,1)); m.blob('Hay',(1.2,.2,bz+.8),(2.0,1.7,1.6),2,.2,2.,(.95,.9,.8),cut=.0,topcol=(1.1,1.06,1))
    strawtuft(m,(-.6,.05,D+.2),.45,5); strawtuft(m,(1.1,.05,D+.45),.4,4); strawtuft(m,(-1.4,.05,D+.7),.35,3)
    # сеновал
    m.quad('WoodInside',(-.85,loft[2]-.02,F-.7),(.85,loft[2]-.02,F-.7),(.85,loft[3],F-.7),(-.85,loft[3],F-.7),(.45,.42,.45),noao=True,lines=False)
    for sx in(-1,1):
        x=sx*.8
        q=[(x,loft[2],F),(x,loft[2],F-.7),(x,loft[3],F-.7),(x,loft[3],F)]; m.quad('WoodInside',*(q if sx<0 else q[::-1][2:]+q[::-1][:2]),(.6,.55,.55),lines=False,noao=True)
        m.beam(T,(sx*.86,loft[2]-.08,z),(sx*.86,loft[3]+.05,z),.15,.1,up=(0,0,1),j=.006)
        for i in range(3): m.beam('WoodGrey',(sx*(1.06+.25*i),loft[2]+.02,z+.03+.05*i),(sx*(1.06+.25*i),loft[3]-.02,z+.03+.05*i),.24,.05,up=(0,0,1),j=.008,col=m.tone(.18))
    m.beam(T,(-1.0,loft[3]+.06,z),(1.0,loft[3]+.06,z),.16,.12,up=(0,0,1)); m.beam(T,(-1.0,loft[2]-.06,z+.06),(1.0,loft[2]-.06,z+.06),.13,.26,up=(0,0,1))
    m.blob('Hay',(0,loft[2]+.2,F-.2),(1.5,1.0,1.0),2,.2,2.2,(1,.97,.9),topcol=(1.15,1.1,1)); haytop(m,(0,loft[2]+.2,F-.2),(.76,.52,.52),12,.5); haytop(m,(-.7,.35,bz+.7),(1.25,1.3,.85),12,.8); haytop(m,(1.2,.2,bz+.8),(1.0,.85,.8),8,.7); straws(m,(0,loft[2]+.15,F+.2),(0,-.5,1),26,.4,sp=.45)
    m.beam('Wood',(0,lf[1]+.35,F-.4),(0,lf[1]+.4,F+.95),.16,.16,j=.01); m.tube('Rope',[(0,lf[1]+.3,F+.8),(.02,lf[0]+.8,F+.8),(-.02,lf[0]-.2,F+.8)],.022,5,caps=(False,False)); ring(m,'MetalDark',.11,.05,.05,10,'x') if 0 else None
    m.tube('MetalDark',[(-.05,lf[1]+.2,F+.8),(.05,lf[1]+.2,F+.8)],.11,10)
    m.tube('MetalDark',[(0,lf[0]-.2,F+.8),(.0,lf[0]-.3,F+.8),(.07,lf[0]-.35,F+.8),(.1,lf[0]-.27,F+.8)],.02,5)
    # подкова над воротами
    pts=[(math.sin(a)*.17,(beam+lf[0])/2+.06-math.cos(a)*.2,z+.05) for a in np.linspace(-2.5,2.5,9)]; m.tube('MetalDark',pts,.035,5,col=(1.5,1.4,1.25))
    # крыша
    ov=.42; Z0,Z1=-D-.35,F+.5; cf=lambda v,u:(1.1-.16*v)*(1.25 if m.r.random()<.05 else 1)*(np.array([.92,1.0,.76]) if m.r.random()<.06 else 1)
    ex=W+.42; ey=h-.42*(ky-h)/(W-kx)
    for sx in(1,-1):
        A=lambda x,y:(V(x,y,Z1),V(x,y,Z0)) if sx>0 else (V(-x,y,Z0),V(-x,y,Z1))
        e0,e1=A(ex,ey+.1); k0,k1=A(kx+.03,ky+.12); r0,r1=A(0,ry+.14)
        shingles(m,'Shingle',e0,e1,k0,k1,.44,.46,.05,cf=cf); k0b,k1b=A(kx+.1,ky+.06); shingles(m,'Shingle',k0b,k1b,r0,r1,.44,.46,.07,cf=cf)
        # торцевые доски и низ свеса
        for zz,o in((Z1,1),(Z0,-1)):
            m.beam('WoodDark',(sx*ex,ey+.03,zz),(sx*kx,ky+.03,zz),.22,.07,up=(0,0,1),nu=2,col=(1.25,1.2,1.15)); m.beam('WoodDark',(sx*(kx+.02),ky+.02,zz),(0,ry+.05,zz),.22,.07,up=(0,0,1),nu=2,col=(1.25,1.2,1.15))
        q=[(sx*ex,ey+.02,Z1),(sx*ex,ey+.02,Z0),(sx*kx,ky-.02,Z0),(sx*kx,ky-.02,Z1)]; m.quad('WoodDark',*(q[::-1] if sx>0 else q),(.7,.7,.7),lines=False); q=[(sx*kx,ky-.02,Z1),(sx*kx,ky-.02,Z0),(0,ry,Z0),(0,ry,Z1)]; m.quad('WoodDark',*(q[::-1] if sx>0 else q),(.7,.7,.7),lines=False)
    for i in range(9):
        a=Z0+(Z1-Z0)*i/9;b=Z0+(Z1-Z0)*(i+1)/9; s=lambda t:-.07*math.sin(math.pi*(t-Z0)/(Z1-Z0)); 
        for sx in(-1,1): m.beam('Shingle',(sx*.12,ry+.13+s(a),a),(sx*.12,ry+.13+s(b),b+.03),.28,.04,up=(sx*.45,1,0),col=m.tone(.12)*1.08)
    if cup: cupola(m,ry)
    for sx in(-1,1): lantern(m,(sx*(gw+.6),beam+.12,F+.42),1.6); m.beam('MetalDark',(sx*(gw+.6),beam+.65,F),(sx*(gw+.6),beam+.65,F+.48),.04,.04)
    m.save(dist=1.6,rays=18,power=.55)
def barn(): barngeo('barn',11,4.55,4.05,3.1,3.15,5.05,6.35,1.75,2.95,3.3,(3.75,5.1),'#a8432e','#94745b')
def barn2(): barngeo('barn2',12,3.55,3.0,2.7,2.45,4.35,5.4,1.45,2.55,2.9,(3.3,4.45),'#c48d4e','#7f8488',False)
def fence(name,kind):
    m=M(name,{'fence_rail':3,'fence_post':5,'fence_broken':9}[name]); mats(m,'WoodGrey')
    def post(x,h=1.2,lean=0):
        R=RZ(lean)@RX(m.r.uniform(-.03,.03))@RY(m.r.uniform(-.1,.1)); b=V(x,-.12,0); w=.19
        c=m.tone(.08,.04)*1.02; n=5; P=[(-w/2,-w/2),(w/2,-w/2),(w/2+.01,w/2),(-w/2,w/2+.01)]; hh=[h+m.r.uniform(-.035,.05) for _ in P]
        q=[[b+R@V(a*(1.06-.14*t),(z0+.12)*t,c2*(1.06-.14*t)) for t in(0,.5,1)] for (a,c2),z0 in zip(P,hh)]
        for i in range(4):
            i2=(i+1)%4; s=[(1,0),(2,1),(3,2),(0,3)][i]; A,B=q[s[0]],q[s[1]]
            for k in(0,1): m.quad('WoodGrey',B[k],B[k+1],A[k+1],A[k],c*(.85+.2*k)*m.r.uniform(.94,1.06),lines=True)
        m.quad('WoodGrey',q[3][2],q[2][2],q[1][2],q[0][2],c*1.28)
    def rail(y,x0,x1,dy0=0,dy1=0,z=.0,w=.17):
        c=m.tone(.12,.04); m.beam('WoodGrey',(x0,y+dy0,z),(x1,y+dy1,z),w*1.08,.075,up=(0,0,1),col=c,j=.012,nu=4)
    if kind==0: post(-1); rail(.92,-1.06,1.06,.02,-.01,.02); rail(.5,-1.06,1.06,-.01,.025,-.015)
    if kind==1: post(0,1.24)
    if kind==2: post(-1,1.15,.12); rail(.88,-1.06,.35,.05,-.3,.05); rail(.45,-1.0,1.0,-.02,-.38,-.03); rail(.12,-.2,1.15,.0,-.06,.25)
    m.save(dist=.5,rays=16)
def hayround(m,c=(0,0,0),R=.78,W=1.3,yaw=0,roll=0,tufts=True,seed=0):
    m.mat('Hay',PAL['Hay']); m.push(c,RY(yaw)@RZ(roll)); n=22; k=5; rows=[]
    prof=[(-.5,.94),(-.44,1.0),(-.15,1.025),(.15,1.02),(.44,1.0),(.5,.94)]; P=[];N=[];UV=[];C=[];T=[]
    for i,(z,r) in enumerate(prof):
        for q in range(n+1):
            a=2*math.pi*(q%n)/n; rr=R*r*(1+.022*noise3(V(math.cos(a)*2,math.sin(a)*2,i*.8+seed))*2); y=math.sin(a)*rr; y=max(y,-R*.93); P.append((math.cos(a)*rr,y,z*W)); N.append(nz((math.cos(a),math.sin(a),(z*1.4)**3*2))); UV.append((3+2*math.pi*R*q/n,(z+.5)*W)); C.append(np.array([1,1,1.])*(1.05 if i%2 else .93)*(1+.06*math.sin(q*2.1+i)))
    for i in range(len(prof)-1):
        for q in range(n): a=i*(n+1)+q; T+=[(a,a+1,a+n+2),(a,a+n+2,a+n+1)]
    m.add('Hay',P,N,np.array(C),UV,(6+2*math.pi*R,W),T)
    for s,row in((-1,0),(1,len(prof)-1)):
        rg=P[row*(n+1):row*(n+1)+n]; ce=V(0,.02,s*(W/2+.05)); mid=[np.asarray(p)*.55+ce*.45+V(0,0,s*.0) for p in rg]; nn=[nz(np.append(np.asarray(p)[:2]*.25,s)) for p in rg]
        PP=[ce]+mid+rg; NN=[(0,0,s)]+nn+nn; CC=[(.62,.55,.5)]+[(.8,.75,.7)]*n+[(.98,.95,.9)]*n; UU=[(R,0)]+[(R*.45,q/n*5) for q in range(n)]+[(0,q/n*5) for q in range(n)]; TT=[]
        for q in range(n):
            a,b=1+q,1+(q+1)%n; TT+=[(0,a,b),(a,a+n,b+n),(a,b+n,b)]
        if s<0: TT=[t[::-1] for t in TT]
        m.add('Hay',PP,NN,np.array(CC),UU,(-1,2),TT)
    m.pop()
    if tufts:
        for i in range(5): a=m.r.uniform(0,6.3); strawtuft(m,V(c[0],c[1]-R*.92,c[2])+V(math.cos(a)*R*.75,.0,math.sin(a)*W*.6),.3,1)
        for i in range(12): a=m.r.uniform(.3,2.8); s=m.r.choice([-1,1]); p=V(math.cos(a)*R,math.sin(a)*R,s*W*.47); p=RY(yaw)@p+np.asarray(c); straws(m,p,RY(yaw)@V(math.cos(a),math.sin(a),s*.8),1,.2,sp=.05)
def haytop(m,c,s,n,sz=.5):
    # пучки соломы по поверхности кучи (полуэллипсоид s)
    m.mat('FoliageHay',PAL['FoliageHay'])
    for i in range(n):
        y=1-(i+.5)/n*.95; a=i*2.39996+m.r.uniform(-.3,.3); r=math.sqrt(1-y*y); d=V(math.cos(a)*r,y,math.sin(a)*r); p=np.asarray(c,float)+d*np.asarray(s)*1.0; nn=nz(d/np.asarray(s)); t=nz(np.cross(nn,(m.r.uniform(-1,1),m.r.uniform(-1,1),m.r.uniform(-1,1)))); w=sz*m.r.uniform(.8,1.3)
        m.card('FoliageHay',p+nn*.03,w,w,nn,t,13,nn,np.array([1,1,1.])*(.72+.42*y)*m.r.uniform(.9,1.1),(.05,.05),flip=m.r.random()<.5)
def hay_round(): m=M('hay_round',4); hayround(m,(0,.72,0)); m.save(dist=.8)
def hay_stack():
    m=M('hay_stack',6); hayround(m,(-.83,.72,0),.79,1.3,.06,.4,seed=3); hayround(m,(.83,.70,.1),.77,1.32,-.08,1.4,seed=7); hayround(m,(.02,2.0,.02),.77,1.28,.03,2.2,seed=11,tufts=False)
    for i in range(14): a=m.r.uniform(0,6.3); strawtuft(m,(math.cos(a)*1.6,.02,math.sin(a)*.95),.38,1)
    straws(m,(.1,2.75,.1),(0,1,.4),8,.25,sp=.35); m.save(dist=1)
def hay_bale():
    m=M('hay_bale',8); mats(m,'Hay','Rope'); m.box('Hay',(0,.24,0),(1.0,.48,.55),j=.03,col=(1,1,1),nu=3)
    for x in(-.24,.26): m.box('Rope',(x,.245,0),(.035,.5,.575),j=.008,col=(.75,.6,.5))
    straws(m,(0,.45,0),(0,1,.3),10,.16,sp=.4); strawtuft(m,(0,.02,0),.65,5); m.save(dist=.5)
def hay_loose():
    m=M('hay_loose',12); mats(m,'Hay'); m.blob('Hay',(0,.0,0),(1.7,1.0,1.35),2,.22,1.8,(.95,.92,.85),cut=-.02,topcol=(1.12,1.08,1)); m.blob('Hay',(.6,.0,.35),(1.0,.5,.8),1,.2,2,(.95,.92,.85),cut=-.02,topcol=(1.12,1.08,1))
    for i in range(16): a=m.r.uniform(0,6.3); r=m.r.uniform(.5,.95); strawtuft(m,(math.cos(a)*r*1.05,max(0.02,.42*(1-r)),math.sin(a)*r*.85),.34,1)
    haytop(m,(0,.0,0),(.8,.5,.62),16); straws(m,(0,.4,0),(0,1,.4),16,.28,sp=.35); m.save(dist=.7)
def wagon():
    m=M('wagon',21); mats(m,'PaintGreen','Wood','WoodDark','MetalDark','Hay'); G='PaintGreen'
    def gt(): 
        t=m.tone(.14,.05); return t*np.array([1.5,1.12,1.0]) if m.r.random()<.14 else t
    # кузов наклонён вперёд, стоит на дышле
    m.push((0,.92,0),RX(.20)); L,W=2.5,1.5
    for i in range(5): m.beam(G,(-W/2+.15+i*.3,-.03,-L/2),(-W/2+.15+i*.3,-.03,L/2),.29,.06,col=gt()*.85,j=.006,nu=3)
    for sx in(-1,1):
        for k in range(3): m.beam(G,(sx*(W/2+.02+k*.045),.13+k*.215,-L/2-.02*k),(sx*(W/2+.02+k*.045),.13+k*.215,L/2+.02*k),.205,.055,up=(sx,.2,0),col=gt(),j=.008,nu=4)
        for z in(-L/2+.12,0,L/2-.12): m.beam(G,(sx*(W/2+.05),-.12,z),(sx*(W/2+.2),.8,z),.1,.07,up=(sx,0,0),col=gt()*.8,j=.005)
        m.beam(G,(sx*(W/2+.16),.79,-L/2-.08),(sx*(W/2+.16),.79,L/2+.08),.13,.06,col=gt()*1.15,nu=3,j=.008)
        m.beam('Wood',(sx*.45,-.12,-L/2+.1),(sx*.45,-.12,L/2-.1),.12,.13,j=.006)
    for sz in(-1,1):
        for k in range(3): m.beam(G,(-W/2-.04*k,.13+k*.215,sz*L/2),(W/2+.04*k,.13+k*.215,sz*L/2),.205,.055,up=(0,.1,sz),col=gt(),j=.008,nu=2)
        m.beam(G,(-W/2-.14,.79,sz*(L/2+.03)),(W/2+.14,.79,sz*(L/2+.03)),.13,.06,col=gt()*1.15,j=.008,nu=2)
        for x in(-.45,.45): m.beam(G,(x,.0,sz*(L/2+.05)),(x,.76,sz*(L/2+.05)),.09,.05,up=(0,0,sz),col=gt()*.85)
    m.blob('Hay',(.05,.16,-.35),(1.45,.95,1.6),2,.2,2,(1,.96,.9),topcol=(1.15,1.1,1)); haytop(m,(.05,.2,-.35),(.74,.5,.8),14,.55); straws(m,(0,.6,-.4),(0,1,.3),14,.3,sp=.45); straws(m,(.6,.75,-.2),(1,.2,.1),6,.3,sp=.2)
    m.beam(G,(-.32,-.1,L/2-.2),(0,-.38,L/2+1.35),.11,.09,col=gt()*.95,j=.006,nu=2); m.beam(G,(.32,-.1,L/2-.2),(0,-.38,L/2+1.35),.11,.09,col=gt()*.95,j=.006,nu=2); m.box('MetalDark',(0,-.4,L/2+1.38),(.14,.12,.14))
    m.pop()
    m.tube('Wood',[(-1.12,.56,-.15),(1.12,.56,-.15)],.06,6); m.box('Wood',(0,.68,-.15),(1.2,.16,.16))
    for sx in(-1,1): m.push((sx*1.02,.56,-.15),RX(m.r.random())@RZ(sx*-.03)); wheel(m,.58,.11,'Wood',spokes=8,n=18); m.pop()
    m.box('WoodDark',(0,.12,1.0),(.16,.26,.16)) if 0 else None
    strawtuft(m,(.9,.02,.5),.4,3); strawtuft(m,(-.7,.02,-1.1),.4,3); m.save(dist=.9)
def trough():
    m=M('trough',22); mats(m,'WoodGrey','MetalDark'); m.mat('Water','#5f93a3'); L,W,h=1.8,.62,.55
    for sx in(-1,1):
        for k in range(2): m.beam('WoodGrey',(-L/2,.2+k*.24,sx*(W/2-.05+k*.04)),(L/2,.2+k*.24,sx*(W/2-.05+k*.04)),.235,.06,up=(0,.2,sx),j=.01,nu=3)
        m.box('WoodGrey',(sx*L/2,.32,0),(.07,.5,W*.98),j=.01); m.box('WoodGrey',(sx*(L/2-.25),.09,0),(.14,.2,W+.12),j=.01,col=(.8,.78,.76))
        m.box('MetalDark',(sx*.45,.33,0),(.05,.52,W+.09),col=(1.2,1.1,1),skip='+y-y')
    m.quad('Water',(-L/2+.03,.45,W/2),(L/2-.03,.45,W/2),(L/2-.03,.45,-W/2),(-L/2+.03,.45,-W/2),(1.05,1.05,1),nu=4,nv=2,lines=False); m.save(dist=.5)
def bucketgeo(m,mat='Wood',h=.32,r0=.12,r1=.165,n=12,fill=None,hoop='MetalDark'):
    for i in range(n):
        a0,a1=2*math.pi*i/n,2*math.pi*(i+1)/n; P=lambda r,a,y:V(math.sin(a)*r,y,math.cos(a)*r); c=m.tone(.12); m.quad(mat,P(r0,a1,0),P(r1,a1,h),P(r1,a0,h),P(r0,a0,0),c); m.quad(mat,P(r0*.9,a0,.03),P(r1*.88,a0,h),P(r1*.88,a1,h),P(r0*.9,a1,.03),c*.6,lines=False); m.quad(mat,P(r1,a0,h),P(r1,a1,h),P(r1*.88,a1,h),P(r1*.88,a0,h),c*1.2,lines=False)
    for y in(.22,.78): 
        r=r0+(r1-r0)*y+.007; w=.035; strip(m,hoop,circ(r,h*y-w/2,n),circ(r+.003,h*y+w/2,n),(1.2,1.1,1.05))
    if fill: disc(m,fill[0],r0+(r1-r0)*fill[1],h*fill[1],n,col=fill[2],k=0)
def bucket():
    m=M('bucket',23); mats(m,'Wood','MetalDark'); m.mat('Water','#5f93a3'); bucketgeo(m,fill=('Water',.8,(1,1,1))); m.tube('MetalDark',[(math.cos(a)*.17,.3+math.sin(a)*.2,.06*math.sin(a)) for a in np.linspace(0,math.pi,8)],.009,4); m.save(dist=.25)
def well():
    m=M('well',24); mats(m,'Stone','Wood','WoodDark','Shingle','Rope','MetalDark'); m.mat('Water','#3f6b78'); R=.92
    for r in range(3):
        n=9
        for i in range(n):
            a=2*math.pi*(i+.5*(r%2)+m.r.uniform(-.08,.08))/n; m.push((math.sin(a)*R,.15+r*.28,math.cos(a)*R),RY(a)); m.blob('Stone',(0,0,0),(.72,.36,.36),1,.14,1.2,m.tone(.17,.06),flat=.55); m.pop()
    n=14; strip(m,'Stone',circ(.78,.9,n)[::-1],circ(.78,.2,n)[::-1],(.5,.5,.55),lines=False,flip=False) ; disc(m,'Water',.8,.32,14,col=(.9,.9,1),k=0)
    for i in range(12): a=2*math.pi*i/12; m.push((math.sin(a)*.93,.93,math.cos(a)*.93),RY(a)); m.box('WoodDark' if 0 else 'Wood',(0,0,0),(.5,.08,.34),j=.012,col=m.tone(.15)); m.pop()
    for sx in(-1,1): m.beam('Wood',(sx*.98,.1,0),(sx*.98,2.15,0),.15,.15,j=.008,nu=3); m.beam('Wood',(sx*.98,1.6,.0),(sx*.98,2.02,.36),.09,.08,j=.006); m.beam('Wood',(sx*.98,1.6,.0),(sx*.98,2.02,-.36),.09,.08,j=.006)
    m.beam('Wood',(-1.2,2.12,0),(1.2,2.12,0),.12,.12); m.tube('Wood',[(-1.0,1.55,0),(1.0,1.55,0)],.085,8); m.tube('Rope',[(-.25,1.55,0),(.2,1.55,0)],.11,8,col=(1,1,1))
    m.tube('Rope',[(.1,1.5,.1),(.1,1.2,.1)],.018,5,caps=(False,False)); m.push((.1,.95,.1)); bucketgeo(m,'Wood',.27,.11,.14,10); m.pop()
    m.beam('MetalDark',(1.0,1.55,0),(1.18,1.55,0),.04,.04); m.beam('MetalDark',(1.18,1.55,0),(1.18,1.28,.12),.04,.04); m.tube('Wood',[(1.16,1.28,.12),(1.36,1.28,.12)],.03,6)
    y0,y1=2.0,2.6
    shingles(m,'Shingle',(-1.25,y0,.72),(1.25,y0,.72),(-1.2,y1,0),(1.2,y1,0),.3,.28,.04); shingles(m,'Shingle',(1.25,y0,-.72),(-1.25,y0,-.72),(1.2,y1,0),(-1.2,y1,0),.3,.28,.04)
    for sx in(-1,1):
        for sz in(-1,1): m.beam('WoodDark',(sx*1.23,y0-.04,sz*.72),(sx*1.19,y1-.04,0),.12,.05,up=(sx,0,0),col=(1.3,1.25,1.2))
    q=[(-1.2,y0-.05,.7),(1.2,y0-.05,.7),(1.2,y1-.05,0),(-1.2,y1-.05,0)]; m.quad('WoodDark',*q[::-1],(.7,.7,.7),lines=False)
    for sz in(-1,1): m.beam('Shingle',(-1.23,y1+.03,sz*.07),(1.23,y1+.03,sz*.07),.2,.04,up=(0,1,sz*.6),col=(1.15,1.1,1.05),nu=4)
    m.save(dist=.9)
def board_sign():
    m=M('board_sign',25); mats(m,'Wood','WoodGrey','Shingle','WoodDark'); m.mat('ClothPaper','#efe0b8')
    for sx in(-1,1): m.beam('Wood',(sx*.88,0,0),(sx*.88,2.05,0),.13,.13,j=.008,nu=3)
    for k in range(4): m.beam('WoodGrey',(-.85,.82+k*.235,0),(.85,.82+k*.235+m.r.uniform(-.01,.01),0),.225,.05,up=(0,0,1),j=.008,nu=3,col=m.tone(.12))
    m.beam('Wood',(-.95,.68,.03),(.95,.68,.03),.09,.1,up=(0,0,1)); m.beam('Wood',(-.95,1.65,.03),(.95,1.65,.03),.09,.1,up=(0,0,1))
    for x,y,w,h,r in[(-.5,1.3,.42,.5,.06),(.02,1.22,.36,.46,-.05),(.52,1.32,.44,.36,.04),(.5,.93,.3,.26,-.08),(-.42,.87,.34,.2,-.03)]:
        m.push((x,y,.032),RZ(r)); m.quad('ClothPaper',(-w/2,-h/2,.0),(w/2,-h/2,.02),(w/2,h/2,.0),(-w/2,h/2,.0),m.tone(.07)); 
        for i in range(max(2,int(h/.09))): m.quad('WoodDark',(-w*.36,h*.36-i*.075,.012),(w*m.r.uniform(.1,.36),h*.36-i*.075,.016),(w*.3,h*.36-i*.075+.018,.012),(-w*.36,h*.36-i*.075+.018,.012),(1.6,1.5,1.4),lines=False)
        m.box('MetalDark' if 0 else 'WoodDark',(0,h*.42,.02),(.035,.035,.03),col=(2,.7,.5)); m.pop()
    shingles(m,'Shingle',(-1.15,1.98,.38),(1.15,1.98,.38),(-1.1,2.28,0),(1.1,2.28,0),.24,.26,.02); shingles(m,'Shingle',(1.15,1.98,-.38),(-1.15,1.98,-.38),(1.1,2.28,0),(-1.1,2.28,0),.24,.26,.02); m.beam('Shingle',(-1.13,2.3,0),(1.13,2.3,0),.16,.05,nu=3); m.save(dist=.7)
def signpost():
    m=M('signpost',26); mats(m,'Wood','WoodGrey','WoodDark'); m.beam('Wood',(0,-.05,0),(.03,2.3,0),.14,.14,j=.01,nu=3)
    for y,s,a,l in((1.95,1,.12,1.05),(1.62,-1,-.15,.95),(1.3,1,-.35,.85)):
        m.push((0.02,y,.1),RY(a)@RZ(m.r.uniform(-.05,.05))); h=.12; x0,x1=-s*.2,s*l*.8
        P=[(x0,-h),(x1,-h),(x1+s*.16,0),(x1,h),(x0,h)]; c=m.tone(.1)
        A,B=((x0,x1) if s>0 else (x1,x0)); m.quad('WoodGrey',(A,-h,.03),(B,-h,.03),(B,h,.03),(A,h,.03),c,nu=2); m.quad('WoodGrey',(A,h,.03),(B,h,.03),(B,h,-.03),(A,h,-.03),c*1.25,lines=False); m.quad('WoodGrey',(B,-h,-.03),(A,-h,-.03),(A,h,-.03),(B,h,-.03),c)
        tip=(x1+s*.17,0,.03); q=[(x1,-h,.03),tip,(x1,h,.03)]; m.tri('WoodGrey',*(q if s>0 else q[::-1]),c); q=[(x1,h,.03),tip,(x1+s*.17,0,-.03),(x1,h,-.03)]; m.quad('WoodGrey',*(q if s>0 else q[::-1]),c*1.25,lines=False)
        for i in range(4): xx=min(x0,x1)+.18+i*l*.17; m.quad('WoodDark',(xx,-.04,.034),(xx+l*.12,-.04,.034),(xx+l*.12,.04,.034),(xx,.04,.034),(1.1,1,1),lines=False)
        m.pop()
    mats(m,'Stone'); [m.blob('Stone',(math.cos(a)*.17,.05,math.sin(a)*.17),(.24,.2,.22),1,.15,col=m.tone(.15),flat=.5) for a in(0,1.4,2.9,4.4)]
    flowers(m,(0,0,.18),.6,.4,6,['#f3e6b8','#e88a4a','#f6f0e0'],(.1,.24)); m.save(dist=.5)
def lantern_post():
    m=M('lantern_post',27); mats(m,'Wood','Stone'); m.beam('Wood',(0,-.05,0),(0,2.35,0),.13,.13,j=.008,nu=3); m.beam('Wood',(-.1,2.2,0),(.62,2.24,0),.1,.09,j=.006); m.beam('Wood',(0,1.75,0),(.4,2.2,0),.07,.07); lantern(m,(.52,1.72,0),1.7); [m.blob('Stone',(math.cos(a)*.15,.04,math.sin(a)*.15),(.22,.18,.2),1,.15,col=m.tone(.15),flat=.5) for a in(.4,1.8,3.2,4.9)]
    flowers(m,(-.05,0,.15),.5,.35,4,['#f3e6b8','#c96f8a'],(.1,.2),cards=4); m.save(dist=.5)
def doghouse():
    m=M('doghouse',28); mats(m,'PlankOchre','Trim','ShingleRed','WoodDark','Wood'); m.mat('Cloth','#a9584a'); W,D,h=.62,.7,.75; ry=1.35
    top=lambda u:h+(ry-h)*(1-abs(u-W)/W); wall(m,'PlankOchre',(-W,0,D),(W,0,D),.06,top,.2,[(W-.27,W+.27,.0,.72)],2,br=[W]); wall(m,'PlankOchre',(W,0,-D),(-W,0,-D),.06,top,.22,(),2,br=[W]); wall(m,'PlankOchre',(W,0,D),(W,0,-D),.06,lambda u:h,.22,(),2,horizontal=True,H=h); wall(m,'PlankOchre',(-W,0,-D),(-W,0,D),.06,lambda u:h,.22,(),2,horizontal=True,H=h)
    m.quad('WoodDark',(-.3,.05,D-.35),(.3,.05,D-.35),(.3,.8,D-.35),(-.3,.8,D-.35),(.4,.4,.42),lines=False,noao=True); m.quad('WoodDark',(-.35,.07,D),(.35,.07,D),(.35,.07,D-.4),(-.35,.07,D-.4),(.8,.75,.7),lines=False); m.blob('Cloth',(0,.08,D-.12),(.5,.16,.4),1,.1,col=(1,1,1))
    for sx in(-1,1): m.beam('Trim',(sx*.31,.05,D+.03),(sx*.31,.74,D+.03),.09,.05,up=(0,0,1)); q=[(sx*.27,.06,D),(sx*.27,.06,D-.35),(sx*.27,.74,D-.35),(sx*.27,.74,D)]; m.quad('WoodDark',*(q if sx<0 else [q[1],q[0],q[3],q[2]]),(.6,.6,.6),lines=False)
    m.beam('Trim',(-.37,.77,D+.03),(.37,.77,D+.03),.1,.05,up=(0,0,1)); m.quad('Trim',(-.17,.9,D+.03),(.17,.9,D+.03),(.17,1.03,D+.03),(-.17,1.03,D+.03)) 
    e=W+.16; ey=h-.16*(ry-h)/W
    for sx in(1,-1):
        A=lambda x,y:((x,y,D+.16),(x,y,-D-.12)) if sx>0 else ((-x,y,-D-.12),(-x,y,D+.16)); a,b=A(e,ey+.04);c,d=A(0,ry+.04); shingles(m,'ShingleRed',a,b,c,d,.26,.27,.02); 
        for z in(D+.14,-D-.1): m.beam('Trim',(sx*e,ey,z),(0,ry,z),.09,.04,up=(0,0,1))
        q=[(sx*e,ey,D+.15),(sx*e,ey,-D-.1),(0,ry-.01,-D-.1),(0,ry-.01,D+.15)]; m.quad('WoodDark',*(q[::-1] if sx>0 else q),(.7,.7,.7),lines=False)
    m.beam('ShingleRed',(0,ry+.05,-D-.13),(0,ry+.05,D+.17),.15,.05,col=(1.15,1.1,1.05)); m.save(dist=.6)
def scarecrow():
    m=M('scarecrow',29); mats(m,'Wood','Hay','Rope'); m.mat('ClothShirt','#b0503c'); m.mat('ClothPants','#5b7391'); m.mat('ClothSack','#dcc596'); m.mat('ClothHat','#c99a4e'); m.mat('WoodDark',PAL['WoodDark'])
    m.beam('Wood',(0,-.05,0),(.02,2.05,0),.09,.09,j=.006,nu=3); m.beam('Wood',(-.95,1.42,0),(.95,1.5,0),.07,.07,j=.006)
    m.push((0,1.12,.02)); m.lathe('ClothShirt',[(.24,-.2),(.27,.0),(.29,.2),(.24,.36),(.1,.44)],10,(1,1,1),cols=[(.75,.75,.78),(.95,.95,.95),(1,1,1),(1.05,1.05,1.05),(1,1,1)]); m.pop()
    for sx in(-1,1): m.tube('ClothShirt',[(sx*.12,1.46,.02),(sx*.45,1.46+.02*sx,.02),(sx*.78,1.42+.03*sx,.02)],[.13,.12,.15],7,col=(1,1,1)); straws(m,(sx*.82,1.42+.03*sx,.02),(sx,-.5,0),12,.26,sp=.04)
    m.tube('ClothPants',[(-.1,1.0,.02),(-.13,.7,.03),(-.15,.42,.02)],[.16,.13,.14],7,col=(1,1,1)); m.tube('ClothPants',[(.1,1.0,.02),(.14,.68,.05),(.17,.38,.03)],[.16,.13,.14],7,col=(.95,.95,.95))
    for x in(-.15,.17): straws(m,(x,.4,.02),(0,-1,0),9,.2,sp=.05)
    m.box('Hay',(.12,1.2,.29),(.14,.14,.02),RZ(.2),col=(1.2,1,.7)) ; m.box('ClothPants',(-.12,1.05,.285),(.13,.13,.02),RZ(-.15),col=(1.1,1.1,1.1))
    m.tube('Rope',[(math.sin(a)*.27,1.04,math.cos(a)*.27+.02) for a in np.linspace(0,6.28,12)],.02,4)
    m.push((0.01,1.75,.03),RZ(-.07)); m.blob('ClothSack',(0,.02,0),(.44,.46,.42),2,.06,1.5,(1,1,1)); straws(m,(0,-.2,.05),(0,-.6,.6),10,.18,sp=.08)
    for sx in(-1,1): m.box('WoodDark',(sx*.085,.06,.2),(.05,.055,.02),RZ(.6),col=(.7,.6,.6))
    m.tube('WoodDark',[(-.1,-.07,.19),(-.03,-.1,.205),(.04,-.1,.205),(.1,-.06,.19)],.009,4,col=(.8,.6,.6)); m.tube('Rope',[(0,.0,.2),(0,-.02,.3)],[.035,.008],5,col=(1.3,.75,.4))
    m.lathe('ClothHat',[(.44,.13),(.43,.15),(.2,.2)],14,(1,1,1),cols=[(.8,.8,.8),(1.05,1.05,1.05),(.95,.95,.95)]); m.lathe('ClothHat',[(.0,.12),(.44,.13)][::-1],14,(.6,.6,.6)); m.lathe('ClothHat',[(.215,.19),(.2,.34),(.14,.42),(0,.43)],12,(1,1,1)); m.lathe('ClothShirt',[(.222,.19),(.215,.26)],12,(.9,.9,.9))
    m.pop(); flowers(m,(0,0,0),.5,.4,3,['#f3e6b8','#e8a03a'],(.1,.24),cards=5); m.save(dist=.5)
def flower_bed():
    m=M('flower_bed',30); mats(m,'Stone','Soil'); L,W=1.0,.42
    for i in range(13): a=2*math.pi*i/13; m.push((math.sin(a)*L,.06,math.cos(a)*W),RY(math.atan2(math.sin(a)/L,math.cos(a)/W))); m.blob('Stone',(0,0,0),(.42,.24,.26),1,.16,col=m.tone(.17,.05),flat=.5); m.pop()
    m.blob('Soil',(0,.03,0),(1.9,.24,.78),2,.1,2,(.9,.9,.9)); m.mat('FoliageLeaf','#6d8a3f')
    flowers(m,(0,.12,0),1.6,.55,26,['#f6efdc','#e9a23b','#d8604a','#c0688f','#f3d25e','#8d86c2'],(.16,.42),cards=22,sz=.075); m.save(dist=.4)
def mailbox():
    m=M('mailbox',31); mats(m,'Wood','WoodDark'); m.mat('RoofBlue',PAL['RoofBlue']); m.mat('PaintRed','#b5493a'); m.beam('Wood',(0,-.05,0),(.02,1.02,0),.1,.1,j=.006,nu=2); m.beam('Wood',(0,.98,-.2),(0,.98,.26),.16,.05)
    n=8; A=[];B=[]
    for z,arr in((.3,A),(-.26,B)):
        arr+= [(-.13,1.0,z),(.13,1.0,z)]+[(.13*math.cos(a),1.15+.13*math.sin(a),z) for a in np.linspace(0,math.pi,n)]
    strip(m,'RoofBlue',B[::1],A[::1],(1,1,1),smooth=True,flip=False); 
    for P,s in((A,1),(B,-1)): 
        c=V(0,1.12,P[0][2]); m.add('RoofBlue',[c]+P,[(0,0,s)]*(len(P)+1),(1.1,1.1,1.1),[(.13,0)]+[(0,i*.1) for i in range(len(P))],(-1,0),[(0,1+i,1+(i+1)%len(P))[::s] for i in range(len(P))])
    m.box('WoodDark',(0,1.2,.315),(.06,.03,.03)); m.beam('PaintRed',(.15,1.1,-.05),(.15,1.38,-.05),.03,.02,up=(1,0,0)); m.box('PaintRed',(.15,1.36,.02),(.02,.08,.15)); flowers(m,(0,0,.05),.4,.3,5,['#f6efdc','#e9a23b'],(.1,.22),cards=4); m.save(dist=.4)
def barrel():
    m=M('barrel',32); mats(m,'Wood','MetalDark'); n=12; h=.86; rr=[.26,.315,.335,.315,.26]; ys=[0,.22,.43,.64,.86]
    for i in range(n):
        a0,a1=2*math.pi*i/n,2*math.pi*(i+1)/n; c=m.tone(.13); P=lambda k,a:V(math.sin(a)*rr[k],ys[k],math.cos(a)*rr[k])
        pts=[];nn=[];uv=[];am=(a0+a1)/2; w=.17
        for k in range(5):
            for q,a in((0,a1),(1,a0)): pts.append(P(k,a)); aa=a*.6+am*.4; nn.append(nz((math.sin(aa),(k-2)*.22,math.cos(aa)))); uv.append((ys[k],q*w))
        T=[]; 
        for k in range(4): b=2*k; T+=[(b,b+2,b+3),(b,b+3,b+1)]
        m.add('Wood',pts,nn,c,uv,(h,w),T)
    for y,r in((.1,.292),(.27,.327),(.59,.327),(.76,.292)): strip(m,'MetalDark',circ(r,y-.025,n),circ(r+(.006 if y<.4 else -.006),y+.025,n),(1.25,1.15,1.05))
    ring(m,'Wood',.262,.225,.03,n,'y'); 
    for i in range(4):
        x0,x1=-.226+i*.113,-.226+(i+1)*.113; f=lambda x:math.sqrt(max(.228**2-x*x,.0004)); c=m.tone(.13)*.95; P=[(x0,.825,f(x0)),((x0+x1)/2,.825,f((x0+x1)/2)),(x1,.825,f(x1)),(x1,.825,-f(x1)),((x0+x1)/2,.825,-f((x0+x1)/2)),(x0,.825,-f(x0))]; m.add('Wood',P,[(0,1,0)]*6,c,[(.5+p[2],p[0]-x0) for p in P],(1.0,.113),[(0,1,2),(0,2,3),(0,3,5),(3,4,5)])
    m.save(dist=.4)
def crate(name='crate',fill=True):
    m=M(name,33); mats(m,'Wood','WoodGrey'); L,W,h=.72,.5,.42
    for sz in(-1,1):
        for k in range(3): m.beam('Wood',(-L/2,.08+k*.135,sz*W/2),(L/2,.08+k*.135+m.r.uniform(-.008,.008),sz*W/2),.12,.03,up=(0,0,sz),j=.006,nu=2)
        for k in range(3): m.beam('Wood',(sz*L/2,.08+k*.135,-W/2),(sz*L/2,.08+k*.135,W/2),.12,.03,up=(sz,0,0),j=.006)
        for sx in(-1,1): m.beam('WoodGrey',(sx*(L/2-.03),.0,sz*(W/2+.02)),(sx*(L/2-.03),h+.02,sz*(W/2+.02)),.07,.03,up=(0,0,sz),j=.004)
    m.quad('Wood',(-L/2,.05,W/2),(L/2,.05,W/2),(L/2,.05,-W/2),(-L/2,.05,-W/2),(.6,.6,.6))
    if fill:
        m.mat('RoundApple','#c0452f'); m.quad('Wood',(-L/2,.3,W/2),(L/2,.3,W/2),(L/2,.3,-W/2),(-L/2,.3,-W/2),(.35,.25,.25),lines=False)
        for i in range(17): m.ball('RoundApple',(((i%6)-2.5)*.115+m.r.uniform(-.02,.02),.345+m.r.uniform(-.015,.045),((i//6)-1)*.14+m.r.uniform(-.02,.02)),.063,7,col=m.tone(.15,.03)*(np.array([1.1,1.7,1]) if m.r.random()<.25 else 1))
    m.save(dist=.35)
def bench():
    m=M('bench',34); mats(m,'Wood','WoodDark'); L=1.5
    for k in range(3): m.beam('Wood',(-L/2,.45,-.16+k*.16),(L/2,.45+m.r.uniform(-.006,.006),-.16+k*.16),.15,.05,j=.006,nu=3)
    for k in range(2): m.beam('Wood',(-L/2,.68+k*.19,-.27-k*.04),(L/2,.68+k*.19,-.27-k*.04),.16,.04,up=(0,-.2,1),j=.006,nu=3)
    for sx in(-1,1): m.beam('WoodDark',(sx*.6,0,.2),(sx*.6,.43,.17),.08,.08); m.beam('WoodDark',(sx*.6,0,-.22),(sx*.6,.93,-.35),.08,.08); m.beam('WoodDark',(sx*.6,.38,-.25),(sx*.6,.38,.22),.07,.07)
    m.save(dist=.4)

def gate_arch():
    m=M('gate_arch',35); mats(m,'Wood','WoodGrey','WoodDark','Stone','MetalDark','Rope','Trim'); X=2.35; H=3.5
    for sx in(-1,1):
        m.beam('Wood',(sx*X,-.1,0),(sx*(X-.03),H,0),.26,.26,j=.012,nu=4); m.beam('Wood',(sx*(X-.05),2.75,0),(sx*(X-.75),H-.05,0),.15,.14,up=(0,0,1),j=.008)
        for i in range(6): a=i*1.05; m.blob('Stone',(sx*X+math.cos(a)*.26,.06,math.sin(a)*.26),(.34,.28,.32),1,.16,col=m.tone(.16,.05),flat=.5)
        flowers(m,(sx*(X+.1),.05,.3),1.0,.5,8,['#f6efdc','#e9a23b','#d8604a'],(.14,.34),cards=8,sz=.07); lantern(m,(sx*(X-.42),2.32,.0),1.5); m.beam('MetalDark',(sx*(X-.05),2.8,0),(sx*(X-.45),2.8,0),.04,.04)
        # плющ
        m.mat('FoliageLeaf','#6d8a3f')
        for i in range(8): a=m.r.uniform(-.6,2.2); y=.3+i*.3; m.card('FoliageLeaf',(sx*X+math.sin(a)*.17,y,math.cos(a)*.17),.45,.45,(math.sin(a),.3,math.cos(a)),(m.r.uniform(-.5,.5),1,0),m.r.choice([0,3]),(math.sin(a),.6,math.cos(a)),np.array([1,1,.95])*m.r.uniform(.85,1.15),(.05,.2))
    m.beam('Wood',(-X-.45,H+.08,0),(X+.45,H+.1,0),.26,.24,up=(0,0,1),j=.012,nu=6); m.beam('Wood',(-X-.2,H+.46,0),(X+.2,H+.44,0),.13,.13,up=(0,0,1),j=.01,nu=5)
    for x in(-1.7,-.9,.9,1.7): m.beam('Wood',(x,H+.15,0),(x,H+.42,0),.1,.1)
    # вывеска с подковой, на цепях
    for sx in(-1,1): m.tube('MetalDark',[(sx*.95,H,.02),(sx*.95,H-.28,.02)],.018,4,caps=(False,False))
    for k in range(3): m.beam('WoodGrey',(-1.25,H-.4-k*.2,.02),(1.25,H-.4-k*.2+m.r.uniform(-.01,.01),.02),.195,.06,up=(0,0,1),j=.01,nu=3,col=m.tone(.1)*1.1)
    for sz in(1,-1):
        m.tube('Trim',[(math.sin(a)*.21,H-.6-math.cos(a)*.22,sz*.05+.02) for a in np.linspace(-2.5,2.5,10)],.04,5,col=(1.05,1.02,.95))
        for sx in(-1,1):
            m.beam('Trim',(sx*.45,H-.6,sz*.055+.02),(sx*1.05,H-.6,sz*.055+.02),.04,.02,up=(0,0,sz)); [m.beam('Trim',(sx*(.6+.17*k),H-.6,sz*.055+.02),(sx*(.68+.17*k),H-.5,sz*.055+.02),.05,.02,up=(0,0,sz)) for k in range(3)]; [m.beam('Trim',(sx*(.6+.17*k),H-.6,sz*.055+.02),(sx*(.68+.17*k),H-.7,sz*.055+.02),.05,.02,up=(0,0,sz)) for k in range(3)]
    m.save(dist=.9)
def plank_pile():
    m=M('plank_pile',36); mats(m,'Wood','WoodGrey','Rope'); 
    for x in(-.6,.6): m.beam('WoodGrey',(x,.05,-.4),(x,.05,.4),.1,.1)
    for r in range(3):
        for i in range(4-r): m.beam('Wood' if (r+i)%3 else 'WoodGrey',(-1+m.r.uniform(-.12,.12),.14+r*.085,-.3+(i+r*.5)*.2),(1+m.r.uniform(-.12,.12),.14+r*.085,-.3+(i+r*.5)*.2+m.r.uniform(-.03,.03)),.185,.075,j=.008,nu=2,col=m.tone(.16)*1.08)
    m.beam('Wood',(-.8,.42,-.1),(.95,.40,.18),.17,.07,j=.008,nu=2,col=(1.2,1.15,1.1)); m.save(dist=.5)
def wheelbarrow():
    m=M('wheelbarrow',37); mats(m,'Wood','PaintGreen','MetalDark','WoodDark','Hay'); G='PaintGreen'; P=lambda x,y,z:V(x,y,z)
    b=[(-.24,.36,-.32),(.24,.36,-.32),(.2,.36,.36),(-.2,.36,.36)]; t=[(-.36,.68,-.45),(.36,.68,-.45),(.33,.68,.55),(-.33,.68,.55)]; b=[V(*q) for q in b];t=[V(*q) for q in t]
    for i in range(4):
        i2=(i+1)%4; c=m.tone(.1)
        for k in(0,1): f=lambda q,w,v:q*(1-v)+w*v; a0,a1=f(b[i],t[i],k/2),f(b[i],t[i],k/2+.5);c0,c1=f(b[i2],t[i2],k/2),f(b[i2],t[i2],k/2+.5); m.quad(G,c0,a0,a1,c1,m.tone(.12)); ce=V(0,.5,0); s=lambda q:q+(ce-q)*V(.08,0,.08); m.quad(G,s(a0),s(c0),s(c1),s(a1),m.tone(.12)*.7)
        m.beam('Wood',t[i],t[i2],.06,.05)
    m.quad(G,b[3],b[2],b[1],b[0],(.6,.6,.6)); m.blob('Hay',(0,.52,.03),(.58,.42,.8),2,.2,2,(1,.95,.9),topcol=(1.15,1.1,1)); haytop(m,(0,.52,.03),(.29,.22,.4),8,.32)
    for sx in(-1,1): m.beam('Wood',(sx*.12,.3,.85),(sx*.34,.52,-1.0),.06,.06,j=.004,nu=2); m.beam('Wood',(sx*.26,.4,-.3),(sx*.3,.0,-.42),.055,.055); m.beam('MetalDark',(sx*.12,.3,.82),(sx*.1,.2,.78),.05,.03)
    m.push((0,.21,.78)); wheel(m,.21,.07,'WoodDark',spokes=5,n=12); m.pop(); m.save(dist=.5)
def laundry_line():
    m=M('laundry_line',38); mats(m,'Wood','Rope','MetalDark'); X=1.9
    for sx in(-1,1): m.beam('Wood',(sx*X,-.05,0),(sx*(X+.04),1.95,0),.1,.1,j=.008,nu=3); m.beam('Wood',(sx*X,1.85,-.35),(sx*X,1.85,.35),.08,.08)
    ln=lambda u:V(-X+2*X*u,1.86-.22*4*u*(1-u),0); m.tube('Rope',[ln(u) for u in np.linspace(0,1,9)],.014,4,caps=(False,False))
    for k,(u0,u1,h,c) in enumerate([(.07,.27,.85,'#efe4cc'),(.31,.45,.6,'#b0503c'),(.49,.66,.75,'#7f9bb0'),(.7,.9,.9,'#efe4cc')]):
        mt=m.mat('Cloth%d'%k if c!='#efe4cc' else 'ClothW',c); nx,ny=5,3; P=[];C=[];UV=[]
        for j in range(ny+1):
            for i in range(nx+1): u=u0+(u1-u0)*i/nx; q=ln(u); y=j/ny; P.append(q+V(.03*math.sin(j*2+k),-h*y*(1+.04*math.sin(i*1.9+k)),.05*math.sin(i*2.1+k)*(.3+y)+.06*y*y)); C.append(np.array([1,1,1.])*(1.05-.12*y)); UV.append((i/nx*2,y))
        T=[]
        for j in range(ny):
            for i in range(nx): a=j*(nx+1)+i; T+=[(a,a+nx+1,a+nx+2),(a,a+nx+2,a+1)]
        N=vnorm(np.array(P),np.array(T)); m.add(mt,P,N,C,UV,(0,0),T); m.add(mt,np.array(P)-N*.008,-N,np.array(C)*.9,UV,(0,0),np.array(T)[:,::-1])
        for u in(u0+.01,u1-.01): m.box('Wood',ln(u)+V(0,0,0),(.03,.11,.04),col=(1.3,1.25,1.1))
    m.push((.3,0,.6)); bucketgeo(m,'Wood',.26,.2,.26,12); m.mat('ClothW','#efe4cc'); m.blob('ClothW',(0,.22,0),(.44,.24,.44),1,.2,2,(1,1,1)); m.pop(); m.save(dist=.6)
def beehive():
    m=M('beehive',39); mats(m,'Wood','WoodDark','Trim'); m.mat('PaintYellow','#dba548'); m.mat('RoofBlue',PAL['RoofBlue']); 
    for sx in(-1,1):
        for sz in(-1,1): m.box('WoodDark',(sx*.24,.15,sz*.2),(.07,.32,.07))
    y=.3
    for h,mt in((.3,'PaintYellow'),(.3,'Trim'),(.2,'PaintYellow')): m.box(mt,(0,y+h/2,0),(.62,h,.54),j=.006,col=m.tone(.05),skip='-y'); m.box('Wood',(0,y+h*.6,.285),(.16,.04,.03)) ; y+=h+.005
    m.box('WoodDark',(0,.36,.275),(.34,.045,.02),col=(.5,.5,.5)); m.beam('Wood',(-.24,.32,.34),(.24,.32,.34),.14,.03); m.box('RoofBlue',(0,y+.05,0),(.74,.1,.66),j=.006,taper=(.94,.94)); m.mat('Stone',PAL['Stone']); m.blob('Stone',(.1,y+.14,-.05),(.24,.14,.2),1,.15,flat=.5)
    flowers(m,(-.1,0,.42),.9,.3,8,['#f3d25e','#9a8fd0','#f6efdc'],(.12,.3),cards=7); m.save(dist=.5)
