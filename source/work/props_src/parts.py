from kit import *
def mats(m,*n):
    for k in n: m.mat(k,PAL[k])
def strip(m,mat,A,B,col=(1,1,1),smooth=True,closed=True,lines=True,flip=False):
    # лента между двумя рядами точек (A низ, B верх; обход так, чтобы наружу было A->A' x вверх)
    A=np.asarray(A,float);B=np.asarray(B,float); n=len(A); 
    if closed: A=np.vstack([A,A[:1]]);B=np.vstack([B,B[:1]])
    k=len(A); fn=[]
    for i in range(k-1): q=np.cross(B[i+1]-A[i],B[i]-A[i+1]); fn.append(nz(q)*(-1 if flip else 1))
    N=[]
    for i in range(k): N.append(nz((fn[(i-1)%(k-1)] if closed or i>0 else fn[0])+(fn[i%(k-1)] if closed or i<k-1 else fn[-1])) if smooth else fn[min(i,k-2)])
    L=np.concatenate([[0],np.cumsum(np.linalg.norm(A[1:]-A[:-1],axis=1))]); w=np.linalg.norm(B[0]-A[0]); P=[];NN=[];UV=[];T=[]
    for i in range(k): P+=[A[i],B[i]];NN+=[N[i]]*2;UV+=[(3+L[i],0),(3+L[i],w)]
    for i in range(k-1): a=2*i; t=[(a,a+2,a+3),(a,a+3,a+1)]; T+=[x[::-1] for x in t] if flip else t
    C=np.asarray(col,float); 
    if C.ndim==2: C=np.repeat(np.vstack([C,C[:1]])[:k],2,0) if len(C)!=2 else np.array([C[0],C[1]]*k)
    m.add(mat,P,NN,C,UV,(L[-1]+6,w) if lines else (0,0),T)
def circ(r,y,n,ax='y',ph=0):
    o=[]
    for i in range(n):
        a=2*math.pi*i/n+ph; s,c=math.sin(a)*r,math.cos(a)*r; o.append((s,y,c) if ax=='y' else ((c,s,y) if ax=='z' else (y,c,s)))
    return np.array(o)
def ring(m,mat,R,r,w,n=16,ax='x',col=None):
    # обод: ось ax, ширина w
    col=m.tone() if col is None else np.asarray(col); f=ax; a,b,c,d=circ(R,-w/2,n,f),circ(R,w/2,n,f),circ(r,-w/2,n,f),circ(r,w/2,n,f)
    strip(m,mat,a,b,col); strip(m,mat,d,c,col*.75); strip(m,mat,b,d,col*1.1); strip(m,mat,c,a,col*1.1)
def disc(m,mat,r,y,n,ax='y',col=(1,1,1),up=1,k=1,c=(0,0,0)):
    P=circ(r,y,n,ax)+np.asarray(c,float); N={'x':V(1,0,0),'y':V(0,1,0),'z':V(0,0,1)}[ax]*up; ce={'x':V(y,0,0),'y':V(0,y,0),'z':V(0,0,y)}[ax]+np.asarray(c,float)
    m.add(mat,np.vstack([[ce],P]),[N]*(n+1),col,[(r,0)]+[(0,i/n*4) for i in range(n)],(-1,k),[(0,1+i,1+(i+1)%n) if up>0 else (0,1+(i+1)%n,1+i) for i in range(n)])
def wheel(m,R=.5,w=.1,wood='Wood',iron='MetalDark',spokes=8,n=18):
    ring(m,wood,R-.015,R-.1,w,n); a,b=circ(R,-w/2,n,'x'),circ(R,w/2,n,'x'); strip(m,iron,a,b,(1.1,1.05,1)); strip(m,iron,b,circ(R-.015,w/2,n,'x'),(1.2,1.1,1)); strip(m,iron,circ(R-.015,-w/2,n,'x'),a,(1.2,1.1,1))
    m.tube(wood,[(-w*.8,0,0),(w*.8,0,0)],.09,8,ring=1)
    for i in range(spokes):
        a=math.pi*2*i/spokes+.2; d=V(0,math.cos(a),math.sin(a)); m.beam(wood,d*.07,d*(R-.09),.055,.045,up=(1,0,0),j=.004)
def cuts(m,L,w,br):
    b=sorted(set([0.,L]+[max(0,min(L,x)) for x in br])); o=[]
    for a,c in zip(b,b[1:]):
        if c-a<.02: continue
        n=max(1,round((c-a)/w)); t=[a+(c-a)*(i+(m.r.uniform(-.16,.16) if 0<i<n else 0))/n for i in range(n+1)]; o+=list(zip(t,t[1:]))
    return o
def wall(m,mat,a,b,y0,top,w=.3,holes=(),nu=2,off=.018,ptone=None,horizontal=False,H=None,br=()):
    # стена от a к b (наружу = направление x вверх). top(u) высота. holes [(u0,u1,y0,y1)]
    a,b=np.asarray(a,float),np.asarray(b,float); L=np.linalg.norm(b-a); d=(b-a)/L; n=nz(np.cross(d,(0,1,0))); ptone=ptone or (lambda u,y:m.tone(.14,.04))
    if not horizontal:
        for u0,u1 in cuts(m,L,w,[x for h in holes for x in h[:2]]+list(br)):
            um=(u0+u1)/2; seg=[[y0,None]]
            for h in holes:
                if h[0]<=um<=h[1]:
                    ns=[]
                    for s0,s1 in seg:
                        if h[2]>s0+.01: ns.append([s0,h[2]])
                        ns.append([h[3],s1])
                    seg=ns
            t0,t1=top(u0),top(u1)
            for s0,s1 in seg:
                o=n*(m.r.uniform(0,off)); tl,tr=(s1,s1) if s1 is not None else (t0,t1)
                if min(tl,tr)-s0<.03 and max(tl,tr)-s0<.06: continue
                P=lambda u,y:a+d*u+V(0,y,0)+o
                c=ptone(um,s0); m.quad(mat,P(u1,s0),P(u1,max(tr,s0+.01)),P(u0,max(tl,s0+.01)),P(u0,s0),c,nu=nu)
    else:
        ys=cuts(m,H-y0,w,[x-y0 for h in holes for x in h[2:]])
        for v0,v1 in ys:
            v0+=y0;v1+=y0;vm=(v0+v1)/2; seg=[[0,L]]
            for h in holes:
                if h[2]<=vm<=h[3]:
                    ns=[]
                    for s0,s1 in seg:
                        if h[0]>=s1 or h[1]<=s0: ns.append([s0,s1]);continue
                        if h[0]>s0+.01: ns.append([s0,h[0]])
                        if h[1]<s1-.01: ns.append([h[1],s1])
                    seg=ns
            o=n*m.r.uniform(0,off)
            for s0,s1 in seg:
                # стыки досок
                c=[s0]; 
                while s1-c[-1]>2.6: c.append(c[-1]+m.r.uniform(1.2,2.2))
                if s1-c[-1]<.3 and len(c)>1: c.pop()
                c.append(s1)
                for q0,q1 in zip(c,c[1:]):
                    P=lambda u,y:a+d*u+V(0,y,0)+o
                    m.quad(mat,P(q0,v0),P(q1,v0),P(q1,v1),P(q0,v1),ptone((q0+q1)/2,vm),nu=max(1,round((q1-q0)/.8)))
def shingles(m,mat,E0,E1,R0,R1,rw=.5,sw=.42,sag=.0,th=.035,cf=None,ragged=.05,over=.0):
    # черепица из досочек: E0->E1 карниз (вид снаружи слева направо), R0->R1 конёк
    E0,E1,R0,R1=[np.asarray(x,float) for x in(E0,E1,R0,R1)]; N=nz(np.cross(E1-E0,R0-E0)); L=np.linalg.norm(E1-E0); H=(np.linalg.norm(R0-E0)+np.linalg.norm(R1-E1))/2
    rows=max(1,round(H/rw)); 
    def P(u,v): return (E0*(1-u)+E1*u)*(1-v)+(R0*(1-u)+R1*u)*v-V(0,1,0)*sag*math.sin(math.pi*u)*(.35+.65*v)
    for r in range(rows):
        n=max(1,round(L/sw)); x=[0]+[(i+m.r.uniform(-.28,.28)+(.0 if r%2 else .5)*0)/n for i in range(1,n)]+[1]
        if r%2 and n>2: x=[0]+[min(max((i-.5+m.r.uniform(-.2,.2))/n,.02),.98) for i in range(1,n+1)]+[1]
        for u0,u1 in zip(x,x[1:]):
            dv=m.r.uniform(-ragged,ragged)/H; v0=max(0,r/rows+dv) if r else dv*.8; v1=(r+1)/rows+.0; lift=th*m.r.uniform(.8,1.5)
            a,b,c,d=P(u1,v0)+N*lift,P(u1,v1)+N*.004,P(u0,v1)+N*.004,P(u0,v0)+N*lift
            col=m.tone(.17,.05)*(cf(r/rows,(u0+u1)/2) if cf else 1); m.quad(mat,a,b,c,d,col); m.quad(mat,P(u0,v0)-N*.01,P(u1,v0)-N*.01,a,d,col*.62,lines=False)
    return N
def metalroof(m,mat,E0,E1,R0,R1,sw=.42,sag=0,rust=None,nv=3,rib=.05):
    E0,E1,R0,R1=[np.asarray(x,float) for x in(E0,E1,R0,R1)]; N=nz(np.cross(E1-E0,R0-E0)); L=np.linalg.norm(E1-E0); n=round(L/sw); al=nz(E1-E0)
    def P(u,v): return (E0*(1-u)+E1*u)*(1-v)+(R0*(1-u)+R1*u)*v-V(0,1,0)*sag*math.sin(math.pi*u)*(.4+.6*v)
    for i in range(n):
        u0,u1=i/n,(i+1)/n; col=m.tone(.10,.03); js=sorted([0,1]+([m.r.uniform(.3,.7)] if nv>1 else []))
        for v0,v1 in zip(js,js[1:]):
            c=col*m.r.uniform(.93,1.07); f=(lambda p:1) if rust is None else rust
            m.quad(mat,P(u1,v0),P(u1,v1),P(u0,v1),P(u0,v0),c,nu=max(1,round((v1-v0)*np.linalg.norm(R0-E0)/.8)),fade=None)
        if i:
            w=al*.03; a,b=P(u0,-.012),P(u0,1); t=N*rib; m.quad(mat,a+w+N*.0,b+w,b+t,a+t,col*.86,lines=False,noao=True); m.quad(mat,a+t,b+t,b-w,a-w,col*1.25,lines=False,noao=True); m.quad(mat,a-w,a+w,a+t,a+t*.99,col*.6,lines=False,noao=True)
    # толщина карниза
    m.quad(mat,E0-N*.05,E1-N*.05,E1,E0,(.62,.62,.66)); return N
def window(m,c,w,h,out,trim='Trim',glow='GlowWindow',cross=(1,1),sill=True,shutters=None,fr=.09,frame=True):
    # окно в плоскости стены: c центр, out наружу
    out=nz(out); x=nz(np.cross((0,1,0),out)); y=V(0,1,0); c=np.asarray(c,float); g=c+out*.012
    m.quad(glow,g-x*w/2-y*h/2,g+x*w/2-y*h/2,g+x*w/2+y*h/2,g-x*w/2+y*h/2,(1,1,1),lines=False,nu=2,nv=2,fade=lambda p:1.08-.25*((p-g)@y)/h*2*.5,noao=True)
    f=c+out*.035
    if frame:
        for sx in(-1,1): m.beam(trim,f+x*sx*(w/2+fr*.35)-y*(h/2+.02),f+x*sx*(w/2+fr*.35)+y*(h/2+.05),fr,.07,up=out,j=.004)
        m.beam(trim,f-x*(w/2+fr*1.1)+y*(h/2+fr*.4),f+x*(w/2+fr*1.1)+y*(h/2+fr*.4),fr*1.2,.09,up=out,j=.004)
    if sill: m.beam(trim,f+out*.05-x*(w/2+fr*1.3)-y*(h/2+fr*.4),f+out*.05+x*(w/2+fr*1.3)-y*(h/2+fr*.4),fr*.8,.18,up=out,j=.004)
    for i in range(cross[0]): q=x*w*((i+1)/(cross[0]+1)-.5); m.beam(trim,f+q-y*h/2,f+q+y*h/2,.04,.04,up=out)
    for i in range(cross[1]): q=y*h*((i+1)/(cross[1]+1)-.5); m.beam(trim,f+q-x*w/2,f+q+x*w/2,.04,.04,up=out)
    if shutters:
        for sx in(-1,1):
            s=f+x*sx*(w/2+fr+.21); 
            for k in(-1,0,1): m.beam(shutters,s+x*k*.125-y*(h/2+.02)*(1+.02*k),s+x*k*.125+y*(h/2+.03),.12,.04,up=out,j=.004)
            for k in(-1,1): m.beam(shutters,s-x*.19+y*k*h*.33+out*.03,s+x*.19+y*k*h*.33+out*.03,.08,.03,up=out,col=(.85,.85,.85))
def lantern(m,p,s=1.,hook=True):
    p=np.asarray(p,float); m.push(p,np.eye(3)*s); mats(m,'MetalDark','GlowWindow')
    m.lathe('GlowWindow',[(.055,0),(.075,.06),(.05,.17)],8,(1.1,1,.9)); m.lathe('MetalDark',[(.0,-.03),(.085,-.03),(.085,0),(.05,.0)],8,(1,1,1)); m.lathe('MetalDark',[(.095,.16),(.05,.23),(.0,.25)],8,(1.2,1.1,1))
    for i in range(4): a=i*math.pi/2+.4; d=V(math.sin(a),0,math.cos(a)); m.beam('MetalDark',d*.078,d*.075+V(0,.17,0),.012,.012,up=d)
    if hook: m.tube('MetalDark',[(0,.24,0),(0,.32,0)],.012,4,caps=(False,False))
    m.pop()
def strawtuft(m,p,r=.3,n=4,mat='FoliageHay',up=.35,col=(1,1,1)):
    m.mat('FoliageHay',PAL['FoliageHay'])
    for i in range(n):
        a=m.r.uniform(0,7); d=V(math.cos(a),0,math.sin(a)); q=np.asarray(p,float)+d*r*m.r.uniform(.1,.6)+V(0,m.r.uniform(.0,.04),0); w=r*m.r.uniform(1.3,2.0)
        m.card(mat,q,w,w*.8,d*.5+V(0,1,0),d+V(0,up,0),13,V(0,1,0)+d*.3,np.asarray(col)*m.r.uniform(.85,1.12),(0.05,.2),flip=m.r.random()<.5)
def straws(m,p,out,n,l=.35,col=(1,1,1),sp=.3):
    m.mat('FoliageHay',PAL['FoliageHay'])
    for i in range(n):
        q=np.asarray(p,float)+V(*(m.r.uniform(-sp,sp) for _ in range(3))); d=nz(np.asarray(out,float)+V(*(m.r.uniform(-.7,.7) for _ in range(3)))); m.leaf('FoliageHay',q,q+d*l*m.r.uniform(.6,1.3),.022,np.asarray(col)*m.r.uniform(.8,1.15),(0,.25),0,2,.08,tip=.3)
def flowers(m,c,w,d,n,cols,h=(.12,.3),green=(.9,1,.8),leafm='FoliageLeaf',cards=6,sz=.045):
    # кустик цветов: зелень из карточек и пятилистные головки
    m.mat(leafm,'#6d8a3f'); m.mat('FoliageBloom','#ffffff'); c=np.asarray(c,float)
    for i in range(cards):
        q=c+V(m.r.uniform(-w,w)*.45,0,m.r.uniform(-d,d)*.45); a=m.r.uniform(0,3.14); hh=m.r.uniform(*h)*1.15; m.card(leafm,q,hh*1.6,hh*1.2,(math.sin(a),.5,math.cos(a)),(0,1,0),m.r.choice([14,12,9]),(math.sin(a)*.3,1,.4),np.asarray(green)*m.r.uniform(.8,1.2),(0,.5),.6,base=True)
    for i in range(n):
        q=c+V(m.r.uniform(-w,w)*.5,m.r.uniform(*h),m.r.uniform(-d,d)*.5); bloom(m,q,sz*m.r.uniform(.8,1.3),srgb(m.r.choice(cols)),stem=q[1]-c[1])
def bloom(m,q,r,col,stem=.0,pet=5,ctr='#e8b13c',tilt=None,bend=.6,sway=.6):
    q=np.asarray(q,float); n=nz(V(m.r.uniform(-.4,.4),1,m.r.uniform(.0,.7)) if tilt is None else tilt); x=nz(np.cross(n,(0,0,1)));z=np.cross(x,n); col=np.asarray(col,float)
    P=[q+n*r*.15];N=[n];C=[np.append(srgb(ctr)*.5/.5,sway)];T=[]; ph=m.r.random()*6
    for i in range(pet):
        a=ph+i*2*math.pi/pet; P+=[q+(x*math.cos(a-.42)+z*math.sin(a-.42))*r*.78,q+(x*math.cos(a)+z*math.sin(a))*r*1.12+n*r*.12,q+(x*math.cos(a+.42)+z*math.sin(a+.42))*r*.78]; k=len(P)-3; N+=[nz(n+(P[k+1]-q)/r*.25)]*3; C+=[np.append(col*.85,sway),np.append(col*1.1,sway),np.append(col*.85,sway)]; T+=[(0,k+1,k),(0,k+2,k+1)]
    P+=[q+n*r*.2+x*r*.28,q+n*r*.2-x*r*.14+z*r*.25,q+n*r*.2-x*r*.14-z*r*.25]; k=len(P)-3; N+=[n]*3; C+=[np.append(srgb(ctr),sway)]*3; T+=[(k,k+2,k+1),(k,k+1,k+2)]
    m.mat('FoliageBloom','#ffffff'); C=np.array(C); m.add('FoliageBloom',P,N,C,[(.5,.5)]*len(P),(1,bend),T,True)
    if stem>.02: m.leaf('FoliageBloom',q-V(m.r.uniform(-.04,.04),stem,m.r.uniform(-.03,.03)),q,.014,srgb('#6b8038'),(0,sway),bend,1,tip=.8)
