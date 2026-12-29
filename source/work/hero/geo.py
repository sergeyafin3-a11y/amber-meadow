# общая геометрия героев: тело задано сечениями, одежда строится как тело + отступ. Blender-оси: лицо -Y, левая рука +X, Z вверх
import sys,bpy; sys.path.insert(0,'/root/work/scripts')
import numpy as np
from parts import part,add,lock,tube,sheet,curve,Surf,nz
from human import KEEP,PAR,one,loadq
from hbody import normals
from scipy.interpolate import PchipInterpolator as Pch
def smf(a,b,x): t=np.clip((np.asarray(x,float)-a)/(b-a),0,1); return t*t*(3-2*t)
BI={b:i for i,b in enumerate(KEEP)}
def col(n,r=0,g=.5,b=0,a=1): return [np.array((r,g,b,a),float)]*n
def joints(sex):
    b=sex=='boy'; sx=.136 if b else .122; hx=.080; uz=1.192 if b else 1.187
    J=dict(Hips=(0,-.010,.862),Abdomen=(0,-.008,.940),Torso=(0,-.004,1.020),Chest=(0,-.002,1.110),Neck=(0,.004,1.262),Head=(0,-.004,1.335))
    for s,g in(('.L',1),('.R',-1)):
        J['Shoulder'+s]=(g*.055,0,1.205); J['UpperArm'+s]=(g*sx,.002,uz); J['LowerArm'+s]=(g*(sx+.222),.006,uz); J['Hand'+s]=(g*(sx+.440),-.012,uz)
        J['UpperLeg'+s]=(g*hx,-.002,.800); J['LowerLeg'+s]=(g*(hx+.002),-.020,.435); J['Foot'+s]=(g*(hx+.004),.004,.075)
    return {k:np.array(v,float) for k,v in J.items()}
class Rigw:
    """веса по положению вершины в T-позе"""
    def __init__(s,J): s.J=J; s.sx=J['UpperArm.L'][0]; s.el=J['LowerArm.L'][0]; s.wr=J['Hand.L'][0]
    def torso(s,p):
        z=p[2]; w=np.zeros(20); B=['Hips','Abdomen','Torso','Chest','Neck']; Z=[.930,1.010,1.095,1.268]; r=1.
        for b,zz in zip(B[:-1],Z): k=float(smf(zz-.045,zz+.045,z)) if b!='Chest' else float(smf(1.245,1.29,z)); w[BI[b]]+=r*(1-k); r*=k
        w[BI['Neck']]+=r; return w
    def chest(s,p): return one('Chest')
    def arm(s,p):
        x=abs(p[0]); sd='.L' if p[0]>0 else '.R'; a=float(smf(s.sx-.05,s.sx-.01,x)); b=float(smf(s.el-.040,s.el+.040,x)); c=float(smf(s.wr-.030,s.wr+.012,x))
        return (one('Chest')*(1-a)+one('UpperArm'+sd)*a)*(1-b)+(one('LowerArm'+sd)*(1-c)+one('Hand'+sd)*c)*b
    def leg(s,p,hipw=.075):
        z=p[2]; u=float(smf(-.035,.035,p[0])); a=float(smf(.800+hipw,.800-hipw*.9,z)) if False else 1-float(smf(.800-hipw,.800+hipw,z)); b=1-float(smf(.435-.05,.435+.05,z)); c=1-float(smf(.078,.120,z))
        o=np.zeros(20)
        for sd,k in(('.L',u),('.R',1-u)):
            if k>0: o+=k*((one('UpperLeg'+sd)*(1-b)+one('LowerLeg'+sd)*b)*(1-c)+one('Foot'+sd)*c)
        return one('Hips')*(1-a)+o*a if z<.93 else s.torso(p)
    def skirt(s,p,z0=.93,z1=.66,mx=.80):
        """юбка: у пояса корпус, ниже плавно за бёдрами"""
        k=1-float(smf(z1,z0,p[2])); u=float(smf(-.15,.15,p[0])); t=s.torso(p); return t*(1-k*mx)+k*mx*(u*one('UpperLeg.L')+(1-u)*one('UpperLeg.R'))
class Section:
    """корпус: таблица (z, полуширина, вперёд, назад, показатель)"""
    def __init__(s,T,y0=0.): T=np.array(T,float); s.f=Pch(T[:,0],T[:,1:]); s.z0,s.z1=T[0,0],T[-1,0]; s.y0=y0
    def raw(s,phi,z):
        hw,fr,bk,e=s.f(np.clip(z,s.z0,s.z1)); sn,cs=np.sin(phi),np.cos(phi); q=2/e
        return np.array((np.sign(sn)*abs(sn)**q*hw, s.y0-(fr if cs>0 else bk)*np.sign(cs)*abs(cs)**q, z))
    def nrm(s,phi,z):
        a=s.raw(phi+.03,z)-s.raw(phi-.03,z); b=s.raw(phi,min(z+.01,s.z1))-s.raw(phi,max(z-.01,s.z0)); n=np.cross(a,b); return nz(n)
    def at(s,phi,z,off=0): return s.raw(phi,z)+(s.nrm(phi,z)*off if off else 0)
    def offset(s,d,dz=None):
        """новая секция толще на d(z)"""
        Z=np.linspace(s.z0,s.z1,40); R=[]
        for z in Z: h,f,b,e=s.f(z); k=d(z) if callable(d) else d; R.append((z,h+k,f+k,b+k,e))
        return Section(R,s.y0)
def loft(P,G,mat,W,C=None,closed=True,cap=(False,False),inner=0.0,outward=None):
    """G: rows x cols x 3; ориентация наружу выбирается сама; inner>0 добавляет изнанку"""
    G=np.asarray(G,float); r,c=G.shape[:2]; V=G.reshape(-1,3); F=[]
    cc=c if closed else c-1
    for i in range(r-1):
        for j in range(cc): F.append((i*c+j,i*c+(j+1)%c,(i+1)*c+(j+1)%c,(i+1)*c+j))
    ctr=G.mean(1); s=0
    for i in range(r-1):
        for j in range(0,cc,2):
            f=F[i*cc+j]; n=np.cross(V[f[2]]-V[f[0]],V[f[3]]-V[f[1]]); d=V[list(f)].mean(0)-(ctr[i]+ctr[i+1])/2 if outward is None else np.asarray(outward,float); s+=np.dot(n,d)
    fl=s<0; 
    if fl: F=[f[::-1] for f in F]
    W=[W(p) for p in V] if callable(W) else W; C=C if C is not None else col(len(V)); C=[np.asarray(x,float) for x in C]
    V2=[*V]; W2=list(W); C2=list(C)
    for e,k in((cap[0],0),(cap[1],r-1)):
        if e:
            V2.append(G[k].mean(0)); W2.append(np.mean([W[k*c+j] for j in range(c)],0)); C2.append(np.mean([C[k*c+j] for j in range(c)],0)); m=len(V2)-1
            for j in range(cc): f=(m,k*c+(j+1)%c,k*c+j) if (k==0)!=fl else (m,k*c+j,k*c+(j+1)%c); F.append(f)
    M=mat if isinstance(mat,str) else [mat[i] for i in range(r-1) for _ in range(cc)]+[mat[0]]*(len(F)-(r-1)*cc)
    add(P,V2,F,M,W2,C2)
    if inner:
        N=normals(np.array(V2),F); V3=np.array(V2)-N*inner; add(P,V3,[f[::-1] for f in F],M,W2,[c_*np.array((1,1,0,1))+np.array((0,0,.75,0)) for c_ in C2])
def ringG(fn,zs,n=24,a0=-np.pi,a1=np.pi,closed=True):
    A=np.linspace(a0,a1,n,endpoint=not closed); return np.array([[fn(a,z) for a in A] for z in zs])
def sphere(P,c,r,mat,W,n=8,m=5,sq=(1,1,1),colr=None):
    G=[[np.asarray(c)+np.array((np.sin(t)*np.sin(a)*sq[0],-np.sin(t)*np.cos(a)*sq[1],np.cos(t)*sq[2]))*r for a in np.linspace(0,2*np.pi,n,endpoint=False)] for t in np.linspace(.25,np.pi-.25,m)]
    loft(P,G,mat,[W]*(n*m),C=colr,cap=(True,True))
def strip3(P,pts,r,mat,Wf,n=5,flat=1.,closed=False,side=None): tube(P,pts,r,mat,[Wf(p) for p in pts],n=n,flat=flat,closed=closed,side=side)
# ---- корпус
GIRL=[(.700,.120,.080,.090,2.2),(.765,.150,.092,.112,2.25),(.830,.151,.092,.116,2.25),(.900,.134,.088,.100,2.2),(.975,.110,.080,.076,2.1),(1.040,.113,.088,.076,2.1),(1.100,.121,.106,.082,2.15),(1.140,.121,.108,.084,2.2),(1.180,.113,.088,.082,2.2),(1.212,.093,.066,.074,2.1),(1.236,.071,.052,.062,2.05),(1.258,.052,.043,.048,2.),(1.30,.045,.040,.044,2.)]
BOY=[(.700,.120,.082,.088,2.2),(.765,.140,.094,.106,2.3),(.830,.140,.094,.106,2.3),(.900,.131,.090,.094,2.25),(.975,.122,.086,.080,2.2),(1.040,.126,.092,.082,2.2),(1.100,.136,.100,.088,2.25),(1.140,.136,.100,.090,2.25),(1.182,.127,.088,.086,2.2),(1.216,.104,.068,.076,2.1),(1.242,.077,.054,.064,2.05),(1.264,.055,.046,.050,2.),(1.30,.049,.043,.047,2.)]
def body(sex): return Section(BOY if sex=='boy' else GIRL)
ARM=[(-.052,.004),(-.044,.026),(-.026,.043),(0,.0495),(.04,.0475),(.12,.042),(.20,.0375),(.225,.0370),(.26,.0375),(.31,.0365),(.38,.0305),(.43,.0265),(.47,.026)]
LEG=[(.03,.034),(.075,.036),(.12,.038),(.20,.046),(.30,.058),(.36,.056),(.435,.056),(.50,.062),(.60,.074),(.70,.083),(.76,.086)]
class Arm:
    def __init__(s,J,sg,off=lambda u:0.): 
        A=np.array(ARM); s.r=Pch(A[:,0],A[:,1]); s.o=np.array((sg*J['UpperArm.L'][0],0,J['UpperArm.L'][2])); s.sg=sg; s.off=off; s.yc=Pch([0,.222,.44,.5],[.002,.006,-.010,-.012],extrapolate=True)
    def at(s,a,u,d=0):  # u вдоль руки от плеча, a угол: 0 вверх
        r=float(s.r(np.clip(u,-.052,.47)))+s.off(u)*(1 if u>-.02 else max(0,(u+.052)/.032))+d; return np.array((s.o[0]+s.sg*u,float(s.yc(np.clip(u,0,.5)))+r*np.sin(a),s.o[2]+r*np.cos(a)))
def sleeve(P,arm,us,mat,Rw,n=14,inner=0.,C=None,cap=(False,False)): loft(P,ringG(arm.at,us,n),mat,Rw.arm,cap=cap,inner=inner,C=C)
class Leg:
    """штанина с верхом: rt(z) радиус; выше zc половина таза, шов по центру"""
    def __init__(s,sec,rt,sg,zc=.752,cx=.081,cy=lambda z:-.004,ry=1.05): s.sec=sec; s.rt=rt; s.sg=sg; s.zc=zc; s.cx=cx; s.cy=cy; s.ry=ry
    def at(s,a,z,d=0):  # a: 0 наружу, +pi/2 вперёд, pi внутрь
        a=(a+np.pi)%(2*np.pi)-np.pi; r=s.rt(z)+d; q=np.array((s.cx+r*np.cos(a),s.cy(z)-r*s.ry*np.sin(a),z)); k=float(smf(s.zc-.040,s.zc,z))
        if k>0:
            lim=np.pi*.62; 
            if abs(a)<=lim: h=s.sec.at(np.pi/2-a/lim*np.pi/2,z,d)
            else: f=s.sec.at(0,z,d)[1]; b=s.sec.at(np.pi,z,d)[1]; t=(abs(a)-lim)/(np.pi-lim); m=(f+b)/2; h=np.array((0,(f if a>0 else b)*(1-t)+m*t,z))
            h=np.array((max(h[0],0),h[1],z)); q=q*(1-k)+h*k
        q[0]=max(q[0],.0015 if z<s.zc else 0); q[0]*=s.sg; return q
def trousers(P,sec,rt,zs,mat,Rw,n=16,**kw):
    """zs по убыванию от пояса к низу"""
    L={}
    lim=np.pi*.62
    for sg in(1,-1):
        L[sg]=l=Leg(sec,rt,sg,**kw); 
        A=np.r_[np.linspace(-lim,lim,n-4),lim+(np.pi-lim)*np.array((.5,)),np.pi,-lim-(np.pi-lim)*np.array((.5,))]; c=len(A)
        G=np.array([[l.at(a,z) for a in A] for z in zs]); V=G.reshape(-1,3); F=[]
        for i in range(len(zs)-1):
            for j in range(c):
                if zs[i+1]>=l.zc-1e-6 and j>=n-5 and True: continue   # внутренняя стенка таза не нужна
                f=(i*c+j,i*c+(j+1)%c,(i+1)*c+(j+1)%c,(i+1)*c+j); F.append(f if sg<0 else f[::-1])
        q=F[len(F)-c+2]; nn=np.cross(V[q[2]]-V[q[0]],V[q[3]]-V[q[1]]); 
        if np.dot(nn,V[list(q)].mean(0)-G[-1].mean(0))<0: F=[f[::-1] for f in F]
        ao=[np.array((0,.5,.55*float(np.exp(-((v[2]-(l.zc-.02))/.045)**2))*float(smf(.05,.0,abs(v[0]))) if False else .5*float(np.exp(-((v[2]-(l.zc-.03))/.05)**2)*(1-smf(.0,.06,abs(v[0])))),1)) for v in V]
        add(P,V,F,mat,[Rw.leg(p) for p in V],ao)
    return L
def weld(P,eps=2e-4):
    """склеить совпавшие вершины одного материала (шов штанов)"""
    V=np.array(P['V']); key={}; mp=np.arange(len(V)); vm={}
    for f,m in zip(P['F'],P['mat']):
        for i in f: vm.setdefault(i,m)
    for i,v in enumerate(V):
        k=(tuple(np.round(v/eps).astype(int)),vm.get(i)); mp[i]=key.setdefault(k,i)
    P['F']=[tuple(mp[i] for i in f) for f in P['F']]; F=[];M=[]
    for f,m in zip(P['F'],P['mat']):
        g=[]; [g.append(i) for i in f if i not in g]
        if len(g)>2: F.append(tuple(g)); M.append(m)
    used=np.unique(np.concatenate([np.array(f) for f in F])); q=-np.ones(len(V),int); q[used]=np.arange(len(used))
    P['F']=[tuple(int(q[i]) for i in f) for f in F]; P['mat']=M
    for k in('V','W','C'): P[k]=[P[k][i] for i in used]
    return P
_H={}
def decim(V,F,x,ratio):
    import bmesh
    bm=bmesh.new(); vs=[bm.verts.new(v) for v in V]; [bm.faces.new([vs[i] for i in f]) for f in F if len(set(f))>2]; bmesh.ops.delete(bm,geom=[v for v in bm.verts if abs(v.co.x)<x],context='VERTS'); me=bpy.data.meshes.new('h'); bm.to_mesh(me); o=bpy.data.objects.new('h',me); bpy.context.scene.collection.objects.link(o)
    m=o.modifiers.new('d','DECIMATE'); m.ratio=ratio; e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); return np.array([v.co for v in e.vertices]),[list(q.vertices) for q in e.polygons]
def hands(P,J,sex,mat='Skin',scale=1.10,x0=-.075):
    k='women/Casual'; scale=scale*(1.07 if sex=='boy' else 1)
    if k not in _H: o,j=loadq(k,['Body']); _H[k]=(o['Body'],j)
    (V,F,M,W),j=_H[k][:2]
    if len(_H[k])==2: V,F=decim(V,F,j['Hand.L'][0]+x0-.045,.42); _H[k]=((V,F,None,None),j,1)
    for s,g in(('.L',1),('.R',-1)):
        h=j['Hand'+s]; sel=(V[:,0]-h[0])*g>x0; f=[q for q in F if all(sel[i] for i in q)]; u=np.unique(sum([list(q) for q in f],[])); m=-np.ones(len(V),int); m[u]=np.arange(len(u))
        X=(V[u]-h)*np.array((scale*.93,scale*1.02,scale*1.12)); X=X+J['Hand'+s]; Wt=[]; A=Arm(J,g); U_=(X[:,0]-A.o[0])*g
        for i in range(len(X)):  # запястье плавно переходит в руку
            t=1-float(smf(.415,.455,U_[i])); y0=float(A.yc(np.clip(U_[i],0,.5))); d=np.array((X[i,1]-y0,X[i,2]-A.o[2])); r=np.linalg.norm(d); q=float(A.r(np.clip(U_[i],0,.47)))+.0008; X[i,1:]=np.array((y0,A.o[2]))+d*(1-t+t*q/max(r,1e-5))
        for p in X: c=float(smf(-.030,.012,(p[0]-J['Hand'+s][0])*g)); Wt.append(one('Hand'+s)*c+one('LowerArm'+s)*(1-c))
        add(P,X,[tuple(m[i] for i in q) for q in f],mat,Wt,col(len(X)))
def boot(P,J,Rw,rows,mat,sole='Sole',n=18,top_in=True,sole_h=.016,toe=1.0):
    """rows: (z, полуширина, носок y, пятка y)"""
    for s,g in(('.L',1),('.R',-1)):
        o=J['Foot'+s]; 
        def ring(z,hw,yf,yb,off=0,tw=.10*g):
            R=[]
            for a in np.linspace(0,2*np.pi,n,endpoint=False):
                cs,sn=np.cos(a),np.sin(a); yy=(yf if cs>0 else yb)*abs(cs)**.92
                x=hw*np.sign(sn)*abs(sn)**.92*(1+.10*max(0,-yy/.15)*(1 if z<.07 else 0)); r=np.array((x*(1+off/hw),(yy)*(1+off/.1) if True else 0)); c_,s_=np.cos(tw*min(1,(.12/ max(z,.12)))),np.sin(tw*min(1,(.12/max(z,.12))))
                # носок наружу
                R.append((o[0]+r[0]*c_-r[1]*s_,o[1]+r[0]*s_+r[1]*c_,z))
            return R
        w=lambda p:(lambda c:one('Foot'+s)*(1-c)+one('LowerLeg'+s)*c)(float(smf(.075,.125,p[2])))
        G=[ring(*r) for r in rows]; loft(P,G,mat,w)
        if sole: q=rows[0]; loft(P,[ring(0,q[1]*.98,q[2]*.98,q[3]*.98),ring(0.0005,q[1],q[2],q[3],.004),ring(sole_h,q[1],q[2],q[3],.005),ring(sole_h+.002,q[1],q[2],q[3],-.002)],sole,w,cap=(True,False))
def bake_ao(P,pts,amt=.5): # затемнить у точек (центр, радиус)
    V=np.array(P['V']); C=P['C']
    for i,v in enumerate(V):
        k=max([amt*np.exp(-(((v-np.array(c))/np.array(r))**2).sum()) for c,r in pts]); 
        if k>.03: C[i]=np.array((C[i][0],C[i][1],max(C[i][2],k),C[i][3]))
def count(P): return sum(len(f)-2 for f in P['F'])
