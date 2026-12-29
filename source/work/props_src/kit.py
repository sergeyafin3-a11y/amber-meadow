# Набор для сборки предметов: numpy -> GLB. Метры, Y вверх, перед +Z.
# COLOR.rgb*2 = множитель цвета (тон доски, AO), COLOR.a = случайное число детали (у листвы: сила ветра)
# UV = метры вдоль/поперёк волокна, UV2 = размер грани (линии контура по краям) | (-1,k) UV.x = расстояние до края
import numpy as np, json, struct, os, random, math
OUT='/root/work/props/art/models/env/'
def srgb(h):
    h=h.lstrip('#'); c=np.array([int(h[i:i+2],16)/255 for i in(0,2,4)]); return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def V(*a): return np.array(a,float)
def nz(v): v=np.asarray(v,float); return v/max(np.linalg.norm(v),1e-9)
def rotm(axis,ang):
    a=nz(axis);c,s=math.cos(ang),math.sin(ang);x,y,z=a
    return np.array([[c+x*x*(1-c),x*y*(1-c)-z*s,x*z*(1-c)+y*s],[y*x*(1-c)+z*s,c+y*y*(1-c),y*z*(1-c)-x*s],[z*x*(1-c)-y*s,z*y*(1-c)+x*s,c+z*z*(1-c)]])
RX=lambda a:rotm((1,0,0),a);RY=lambda a:rotm((0,1,0),a);RZ=lambda a:rotm((0,0,1),a)
class M:
    def __init__(s,name,seed=None):
        s.name=name; s.g={}; s.col={}; s.r=random.Random(seed if seed is not None else name); s.xf=[(np.eye(3),np.zeros(3))]; s.tag=0
    # материалы
    def mat(s,name,hexc): s.col[name]=hexc; return name
    def push(s,pos=(0,0,0),R=None):
        A,b=s.xf[-1]; R=np.eye(3) if R is None else np.asarray(R); s.xf.append((A@R,A@np.asarray(pos,float)+b))
    def pop(s): s.xf.pop()
    def add(s,mat,P,N,C,UV,UV2,T,noao=False):
        A,b=s.xf[-1]; P=np.asarray(P,float)@A.T+b; N=np.asarray(N,float)@A.T
        n=len(P); C=np.asarray(C,float)
        if C.ndim==1: C=np.tile(C,(n,1))
        if C.shape[1]==3: C=np.hstack([C,np.full((n,1),s.r.random())])
        UV=np.asarray(UV,float); UV2=np.asarray(UV2,float)
        if UV2.ndim==1: UV2=np.tile(UV2,(n,1))
        g=s.g.setdefault(mat,[]); g.append((P,N,C.copy(),UV,UV2,np.asarray(T,int).reshape(-1,3),noao))
    def tone(s,v=.12,hue=.03,base=1.0):
        t=base*(1+s.r.uniform(-v,v)); return np.array([t*(1+s.r.uniform(-hue,hue)),t,t*(1+s.r.uniform(-hue,hue))])
    def quad(s,mat,a,b,c,d,col=(1,1,1),nu=1,nv=1,lines=True,fade=None,n=None,noao=False):
        # a->b вдоль волокна, a->d поперёк; против часовой с лица
        a,b,c,d=[np.asarray(x,float) for x in(a,b,c,d)]; U=(np.linalg.norm(b-a)+np.linalg.norm(c-d))/2; W=(np.linalg.norm(d-a)+np.linalg.norm(c-b))/2
        N=nz(np.cross(c-a,d-b)) if n is None else nz(n); P=[];UV=[];C=[]
        col=np.asarray(col,float)
        for j in range(nv+1):
            for i in range(nu+1):
                u,v=i/nu,j/nv; P.append((a*(1-u)+b*u)*(1-v)+(d*(1-u)+c*u)*v); UV.append((u*U,v*W))
                k=1. if fade is None else fade(P[-1]); C.append(np.append(col*k,0))
        T=[]
        for j in range(nv):
            for i in range(nu):
                q=j*(nu+1)+i; T+=[(q,q+1,q+nu+2),(q,q+nu+2,q+nu+1)]
        C=np.array(C); C[:,3]=s.r.random()
        s.add(mat,P,np.tile(N,(len(P),1)),C,UV,(U,W) if lines else (0,0),T,noao)
    def tri(s,mat,a,b,c,col=(1,1,1)):
        a,b,c=[np.asarray(x,float) for x in(a,b,c)]; N=nz(np.cross(b-a,c-a)); s.add(mat,[a,b,c],[N]*3,col,[(0,0),(np.linalg.norm(b-a),0),(0,np.linalg.norm(c-a))],(0,0),[(0,1,2)])
    def box(s,mat,c,size,R=None,j=0.,col=None,skip='',taper=(1,1),nu=1):
        # волокно вдоль самой длинной стороны; j неровность углов; taper сужение верха
        c=np.asarray(c,float); h=np.asarray(size,float)/2; R=np.eye(3) if R is None else R; col=s.tone() if col is None else np.asarray(col,float)
        p={}
        for x in(0,1):
            for y in(0,1):
                for z in(0,1):
                    q=np.array([(2*x-1)*h[0]*(taper[0] if y else 1),(2*y-1)*h[1],(2*z-1)*h[2]*(taper[1] if y else 1)])+np.array([s.r.uniform(-j,j) for _ in range(3)]); p[x,y,z]=R@q+c
        L=int(np.argmax(h)); seed=s.r.random()
        F={'+x':[(1,0,1),(1,0,0),(1,1,0),(1,1,1)],'-x':[(0,0,0),(0,0,1),(0,1,1),(0,1,0)],'+y':[(0,1,1),(1,1,1),(1,1,0),(0,1,0)],'-y':[(0,0,0),(1,0,0),(1,0,1),(0,0,1)],'+z':[(0,0,1),(1,0,1),(1,1,1),(0,1,1)],'-z':[(1,0,0),(0,0,0),(0,1,0),(1,1,0)]}
        for k,f in F.items():
            if k in skip: continue
            q=[p[i] for i in f]; e=[f[1][i]-f[0][i] for i in range(3)]
            if e[L]==0 and not k.endswith('xyz'[L]): q=q[1:]+q[:1]
            end=k.endswith('xyz'[L]); s.quad(mat,*q,col=col*(1.12 if end and L!=1 else 1),nu=1 if end else nu)
    def beam(s,mat,a,b,w,t,up=(0,1,0),j=0.,col=None,skip='',nu=1,bow=0):
        # доска из a в b; w ширина (вдоль side), t толщина (вдоль up)
        a,b=np.asarray(a,float),np.asarray(b,float); x=nz(b-a); z=np.cross(x,np.asarray(up,float))
        if np.linalg.norm(z)<1e-3: z=np.cross(x,(0,0,1.))
        z=nz(z); y=np.cross(z,x); s.box(mat,(a+b)/2,(np.linalg.norm(b-a),t,w),np.stack([x,y,z],1),j,col,skip,nu=nu)
    def tube(s,mat,pts,rad,n=8,caps=(True,True),col=None,capmat=None,capcol=None,j=0.,ends=True,ring=1):
        # гладкая труба по точкам; rad список радиусов
        pts=[np.asarray(p,float) for p in pts]; k=len(pts); rad=[rad]*k if np.isscalar(rad) else rad; col=s.tone() if col is None else np.asarray(col,float)
        L=np.concatenate([[0],np.cumsum([np.linalg.norm(pts[i+1]-pts[i]) for i in range(k-1)])]); P=[];N=[];UV=[];C=[]; ref=None; rings=[]
        cj=[1+s.r.uniform(-j,j) for _ in range(n)]
        for i in range(k):
            t=nz(pts[min(i+1,k-1)]-pts[max(i-1,0)])
            if ref is None: ref=nz(np.cross(t,(0,0,1) if abs(t[2])<.9 else (1,0,0)))
            ref=nz(ref-t*np.dot(ref,t)); bi=np.cross(t,ref); rg=[]
            sl=(rad[min(i+1,k-1)]-rad[max(i-1,0)])/max(L[min(i+1,k-1)]-L[max(i-1,0)],1e-6)
            for q in range(n+1):
                an=2*math.pi*q/n; d=ref*math.cos(an)+bi*math.sin(an); r=rad[i]*cj[q%n]*(1+s.r.uniform(-j,j)*.3 if q<n else 1); 
                if q==n: P.append(rg[0]); 
                else: P.append(pts[i]+d*r)
                rg.append(P[-1]); N.append(nz(d-t*sl)); UV.append((L[i],3+q/n*2*math.pi*max(rad))); C.append(col)
            rings.append(rg)
        T=[]
        for i in range(k-1):
            for q in range(n):
                a=i*(n+1)+q; T+=[(a,a+1,a+n+2),(a,a+n+2,a+n+1)]
        s.add(mat,P,N,np.array(C),UV,(L[-1],6+2*math.pi*max(rad)) if ends else (0,0),T)
        for e in(0,1):
            if not caps[e]: continue
            i=0 if e==0 else k-1; rg=rings[i][:-1]; t=nz(pts[1]-pts[0])*-1 if e==0 else nz(pts[-1]-pts[-2]); r=rad[i]
            PP=[pts[i]]+rg; u=[(r,0)]+[(0,q/n*3) for q in range(n)]; T=[(0,1+(q+1)%n,1+q) if e==0 else (0,1+q,1+(q+1)%n) for q in range(n)]
            s.add(capmat or mat,PP,[t]*(n+1),(col*1.15 if capcol is None else np.asarray(capcol,float)),u,(-1,ring),T)
    def lathe(s,mat,prof,n=12,col=(1,1,1),squash=None,cols=None,lines=False,j=0,ribs=None):
        # профиль [(r,y)] снизу вверх
        P=[];N=[];UV=[];C=[];k=len(prof);L=0
        for i,(r,y) in enumerate(prof):
            a=prof[max(i-1,0)];b=prof[min(i+1,k-1)]; dr,dy=b[0]-a[0],b[1]-a[1]
            if i: L+=math.hypot(r-prof[i-1][0],y-prof[i-1][1])
            for q in range(n+1):
                an=2*math.pi*q/n; rr=r*(1+(ribs[1]*(abs(math.cos(an*ribs[0]/2))-.6) if ribs else 0)); P.append((math.sin(an)*rr,y,math.cos(an)*rr)); N.append(nz((math.sin(an)*dy,-dr,math.cos(an)*dy)) if abs(dr)+abs(dy)>1e-6 else (0,1,0)); UV.append((L,3+an*max(p[0] for p in prof))); C.append(np.asarray(col if cols is None else cols[i])*(1+(ribs[2]*(abs(math.cos(an*ribs[0]/2))-.6) if ribs else 0)))
        T=[]
        for i in range(k-1):
            for q in range(n): a=i*(n+1)+q; T+=[(a,a+1,a+n+2),(a,a+n+2,a+n+1)]
        s.add(mat,P,N,np.array(C),UV,(L,20) if lines else (0,0),T)
    def blob(s,mat,c,size,sub=2,rough=.15,freq=1.3,col=(1,1,1),flat=False,cut=None,seed=None,R=None,topcol=None,shape=None):
        P,T=ico(sub); sd=s.r.random()*99 if seed is None else seed; d=np.array([noise3(p*freq+sd) for p in P]); P=P*(1+d*rough*2)[:,None]
        if shape is not None: P=np.array([shape(p) for p in P])
        P=P*np.asarray(size,float)/2
        if R is not None: P=P@np.asarray(R).T
        P=P+np.asarray(c,float)
        if cut is not None: P[:,1]=np.maximum(P[:,1],cut)
        N=vnorm(P,T); C=np.tile(np.asarray(col,float),(len(P),1))
        if topcol is not None:
            k=np.clip((N[:,1]-.35)*2,0,1)[:,None]; C=C*(1-k)+np.asarray(topcol)*k
        if flat:
            Q=P[T].reshape(-1,3); n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); sm=N[T].reshape(-1,3); n=np.repeat(n,3,0)*flat+sm*(1-flat); n/=np.linalg.norm(n,axis=1,keepdims=True)
            v=np.repeat(np.array([s.r.uniform(.93,1.07) for _ in T]),3)[:,None]; s.add(mat,Q,n,C[T].reshape(-1,3)*v,Q[:,[0,1]],(0,0),np.arange(len(Q)))
        else: s.add(mat,P,N,C,P[:,[0,1]],(0,0),T)
    def ball(s,mat,c,r,n=7,col=(1,1,1),sq=.92,top=1.25):
        s.push(c); k=[(0,-1),(.72,-.68),(1,0),(.74,.66),(0,.86)]; s.lathe(mat,[(a*r,b*r*sq) for a,b in k],n,cols=[np.asarray(col)*t for t in(.7,.85,1,top*.95,top)]); s.pop()
    # листва: карточка из атласа (cell 0..3), нормаль = наружу от центра кроны
    def card(s,mat,c,w,h,face,up,cell,nrm,col,sway=(0,1),bend=0,solid=0,base=False,noao=True,flip=False):
        # c центр (или основание, base=True); sway = ветер внизу/вверху
        c=np.asarray(c,float); f=nz(face); up=np.asarray(up,float); x=nz(np.cross(up,f)); y=nz(np.cross(f,x)); lo=0 if base else -.5
        P=[c-x*w/2+y*h*lo,c+x*w/2+y*h*lo,c+x*w/2+y*h*(lo+1),c-x*w/2+y*h*(lo+1)]
        u0,v0=(cell%4)*.25,(cell//4)*.25; e=.004; a,b=(u0+.25-e,u0+e) if flip else (u0+e,u0+.25-e); U=[(a,v0+.25-e),(b,v0+.25-e),(b,v0+e),(a,v0+e)]
        n=np.asarray(nrm,float); N=np.tile(nz(n),(4,1)) if n.ndim==1 else n; col=np.asarray(col,float); C=np.tile(col,(4,1)) if col.ndim==1 else col
        C=np.hstack([C,np.array([[sway[0]],[sway[0]],[sway[1]],[sway[1]]])]); s.add(mat,P,N,C,U,(solid,bend),[(0,1,2),(0,2,3)],noao)
    def leaf(s,mat,a,b,w,col,sway=(0,1),bend=1,n=2,droop=0,nrm=None,tip=.0,col2=None):
        # цельный лист-полоска от a к b, ширина w в середине
        a,b=np.asarray(a,float),np.asarray(b,float); d=b-a; x=np.cross(d,(0,1,0)); x=nz(x) if np.linalg.norm(x)>1e-4 else V(1,0,0); P=[];C=[];N=[]
        for i in range(n+1):
            t=i/n; p=a+d*t; p=p+V(0,-droop*t*t+droop*.5*math.sin(t*math.pi),0); ww=w*(.35 if i==0 else (tip if i==n else 1)); P+=[p-x*ww/2,p+x*ww/2]; cc=np.asarray(col,float)*(.7+.4*t) if col2 is None else np.asarray(col)*(1-t)+np.asarray(col2)*t; C+=[np.append(cc,sway[0]*(1-t)+sway[1]*t)]*2
            N+=[nz(nrm if nrm is not None else nz(np.cross(x,d))*.6+V(0,.8,0))]*2
        T=[]
        for i in range(n): T+=[(2*i,2*i+1,2*i+3),(2*i,2*i+3,2*i+2)]
        s.add(mat,P,N,np.array(C),[(.5,.5)]*len(P),(1,bend),T,True)
    # запечённая тень в углах
    def ao(s,dist=1.2,rays=20,power=.75,ground=True,warm=(1.0,.96,.92)):
        from mathutils.bvhtree import BVHTree
        VP=[];F=[];o=0
        for m,g in s.g.items():
            for P,N,C,U,U2,T,na in g:
                if na: continue
                VP+=P.tolist();F+=(T+o).tolist();o+=len(P)
        if ground: VP+=[(-99,0,-99),(99,0,-99),(99,0,99),(-99,0,99)];F+=[(o,o+2,o+1),(o,o+3,o+2)]
        bv=BVHTree.FromPolygons(VP,F); rs=np.random.RandomState(1); D=[]
        for i in range(rays):
            y=1-(i+.5)/rays; a=i*2.399963; r=math.sqrt(1-y*y); D.append((r*math.cos(a),y,r*math.sin(a)))
        D=np.array(D)
        for m,g in s.g.items():
            for P,N,C,U,U2,T,na in g:
                if na or m.startswith('Glow'): continue
                cen=P.mean(0); big=np.linalg.norm(P-cen,axis=1).max(); 
                for i in range(len(P)):
                    n=N[i]; t=nz(np.cross(n,(0,1,0) if abs(n[1])<.9 else (1,0,0))); b=np.cross(n,t); dirs=D[:,[0]]*t+D[:,[2]]*b+D[:,[1]]*n
                    dl=(cen-P[i])*min(.12,.05/max(big,1e-6)+.02); dl=dl-n*(dl@n); p=P[i]+dl+n*.012; h=0; p=p.tolist()
                    for k,q in enumerate(dirs):
                        r=bv.ray_cast(p,q.tolist(),dist)
                        if r[0] is not None: h+=(1-r[3]/dist)**.6*(.4+D[k,1]) 
                    a=1-min(1,h/(sum(.4+D[:,1])))*power; C[i,:3]*=a**np.array([1.0,1.06,1.0])
    def save(s,out=OUT,ao=True,**kw):
        if ao: s.ao(**kw)
        bin_=b'';acc=[];views=[];prims=[];mats=[]; nt=0
        def put(a,ct,ty,tgt,mm=False,norm=False):
            nonlocal bin_
            while len(bin_)%4: bin_+=b'\0'
            views.append(dict(buffer=0,byteOffset=len(bin_),byteLength=a.nbytes,target=tgt)); d=dict(bufferView=len(views)-1,componentType=ct,count=len(a),type=ty)
            if norm: d['normalized']=True
            if mm: d['min']=a.min(0).tolist();d['max']=a.max(0).tolist()
            bin_+=a.tobytes(); acc.append(d); return len(acc)-1
        LO=[];HI=[]
        for m,g in s.g.items():
            P=np.vstack([x[0] for x in g]).astype('f4');N=np.vstack([x[1] for x in g]);N=(N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)).astype('f4');C=np.vstack([x[2] for x in g]);C[:,:3]*=.5;C=(np.clip(C,0,1)*255+.5).astype('u1');U=np.vstack([x[3] for x in g]).astype('f4');U2=np.vstack([x[4] for x in g]).astype('f4')
            o=0;T=[]
            for x in g: T.append(x[5]+o);o+=len(x[0])
            T=np.vstack(T).astype('u4').reshape(-1,1); T=T.astype('u2') if o<65535 else T; nt+=len(T)//3; LO.append(P.min(0));HI.append(P.max(0))
            c=srgb(s.col[m]); mats.append(dict(name=m,pbrMetallicRoughness=dict(baseColorFactor=[*map(float,c),1.],metallicFactor=0.,roughnessFactor=1.)))
            prims.append(dict(attributes=dict(POSITION=put(P,5126,'VEC3',34962,True),NORMAL=put(N,5126,'VEC3',34962),COLOR_0=put(C,5121,'VEC4',34962,norm=True),TEXCOORD_0=put(U,5126,'VEC2',34962),TEXCOORD_1=put(U2,5126,'VEC2',34962)),indices=put(T,5123 if T.dtype=='u2' else 5125,'SCALAR',34963),material=len(mats)-1))
        while len(bin_)%4: bin_+=b'\0'
        J=dict(asset=dict(version='2.0',generator='amber meadow kit'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=s.name)],meshes=[dict(primitives=prims,name=s.name)],materials=mats,accessors=acc,bufferViews=views,buffers=[dict(byteLength=len(bin_))])
        j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
        open(out+s.name+'.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(bin_))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(bin_),b'BIN\0')+bin_)
        lo,hi=np.min(LO,0),np.max(HI,0); print('%-14s tri %5d mats %d  size %.2f x %.2f x %.2f  lo(%.2f %.2f %.2f) %dKB'%(s.name,nt,len(mats),*(hi-lo),*lo,(len(bin_)+len(j))//1024))
_ic={}
def ico(sub):
    if sub in _ic: return _ic[sub][0].copy(),_ic[sub][1]
    t=(1+5**.5)/2; v=[nz(x) for x in[(-1,t,0),(1,t,0),(-1,-t,0),(1,-t,0),(0,-1,t),(0,1,t),(0,-1,-t),(0,1,-t),(t,0,-1),(t,0,1),(-t,0,-1),(-t,0,1)]]
    f=[(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)]
    for _ in range(sub):
        c={};nf=[]
        def mid(a,b):
            k=(min(a,b),max(a,b))
            if k not in c: v.append(nz(v[a]+v[b]));c[k]=len(v)-1
            return c[k]
        for a,b,d in f: x,y,z=mid(a,b),mid(b,d),mid(d,a); nf+=[(a,x,z),(b,y,x),(d,z,y),(x,y,z)]
        f=nf
    _ic[sub]=(np.array(v),np.array(f)); return _ic[sub][0].copy(),_ic[sub][1]
def vnorm(P,T):
    n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); N=np.zeros_like(P)
    for i in range(3): np.add.at(N,T[:,i],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
_rs=np.random.RandomState(7); _G=_rs.uniform(-1,1,(32,32,32))
def noise3(p):
    i=np.floor(p).astype(int); f=p-i; f=f*f*(3-2*f); r=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1): r+=_G[(i[0]+a)%32,(i[1]+b)%32,(i[2]+c)%32]*(f[0] if a else 1-f[0])*(f[1] if b else 1-f[1])*(f[2] if c else 1-f[2])
    return r
# общая палитра (sRGB)
PAL=dict(Wood='#a98258',WoodGrey='#9a8a74',WoodDark='#6d4c35',PlankRed='#a4432f',PlankCream='#e2cfa4',PlankOchre='#c98f4b',Trim='#ead9b4',RoofBlue='#5f7f99',Shingle='#8a6a52',ShingleRed='#a85a3c',Hay='#dcaa48',FoliageHay='#e2b250',Metal='#6f7a80',MetalDark='#4a4a4f',Stone='#b3a48f',StoneRed='#c4714a',PaintGreen='#4f8a5c',Rope='#c9a56c',Cloth='#d9c7a0',Soil='#7c5536',GlowWindow='#ffcf7a')
# несколько узлов и вращение: m.parts=[(имя,геометрия,позиция)], m.spin=(узел,сек/оборот); m.clips={имя:(длина,{узел:[(t,(rx,ry,rz) град,(dx,dy,dz))]})}
def quat(e):
    x,y,z=[math.radians(a)/2 for a in e]; cx,sx,cy,sy,cz,sz=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
    return [sx*cy*cz-cx*sy*sz,cx*sy*cz+sx*cy*sz,cx*cy*sz-sx*sy*cz,cx*cy*cz+sx*sy*sz] # порядок X затем Y затем Z
_save=M.save
def save2(s,out=OUT,ao=True,**kw):
    if not getattr(s,'parts',None): return _save(s,out,ao,**kw)
    parts=s.parts; root=s.g; mats=[];acc=[];views=[];buf=bytearray();nt=0
    def put(a,ct,ty,tgt=None,mm=False,norm=False):
        while len(buf)%4: buf.append(0)
        v=dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes)
        if tgt: v['target']=tgt
        views.append(v); d=dict(bufferView=len(views)-1,componentType=ct,count=len(a),type=ty)
        if norm: d['normalized']=True
        if mm: d['min']=np.atleast_1d(a.min(0)).tolist();d['max']=np.atleast_1d(a.max(0)).tolist()
        buf.extend(a.tobytes()); acc.append(d); return len(acc)-1
    def mesh(g):
        nonlocal nt; pr=[]
        for m,l in g.items():
            if m not in mats: mats.append(m)
            P,N,C,U,U2=[np.vstack([x[i] for x in l]) for i in range(5)]; o=0;T=[]
            for x in l: T.append(x[5]+o);o+=len(x[0])
            T=np.vstack(T).astype('u2').reshape(-1,1); nt+=len(T)//3; C=C.copy();C[:,:3]*=.5; N=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
            pr.append(dict(attributes=dict(POSITION=put(P.astype('f4'),5126,'VEC3',34962,True),NORMAL=put(N.astype('f4'),5126,'VEC3',34962),COLOR_0=put((np.clip(C,0,1)*255+.5).astype('u1'),5121,'VEC4',34962,norm=True),TEXCOORD_0=put(U.astype('f4'),5126,'VEC2',34962),TEXCOORD_1=put(U2.astype('f4'),5126,'VEC2',34962)),indices=put(T,5123,'SCALAR',34963),material=mats.index(m)))
        return pr
    nodes=[dict(name=s.name,children=[])];meshes=[];idx={s.name:0}
    if root: s.g=root; ao and s.ao(**kw); meshes.append(dict(primitives=mesh(root),name=s.name+'_base')); nodes[0]['mesh']=0
    for p in parts:
        nm,g,pos=p[:3]; par=p[3] if len(p)>3 else s.name; s.g=g
        if ao: s.ao(**dict(kw,ground=False,dist=min(kw.get('dist',.5),.5)))
        meshes.append(dict(primitives=mesh(g),name=nm)); nodes.append(dict(name=nm,mesh=len(meshes)-1,translation=[float(x) for x in pos])); idx[nm]=len(nodes)-1; nodes[idx[par]].setdefault('children',[]).append(idx[nm])
    s.g=root; clips=dict(getattr(s,'clips',{}))
    if getattr(s,'spin',None): clips['spin']=(s.spin[1],{s.spin[0]:[(s.spin[1]*i/4,(0,0,-90*i),(0,0,0)) for i in range(5)]})
    an=[]
    for c,(L,tr) in clips.items():
        sm=[];ch=[]
        for nd,keys in tr.items():
            b=nodes[idx[nd]].get('translation',[0,0,0]); ti=put(np.array([[k[0]] for k in keys],'f4'),5126,'SCALAR',mm=True); q=[quat(k[1]) for k in keys]
            for i in range(1,len(q)):
                if np.dot(q[i],q[i-1])<0: q[i]=[-x for x in q[i]]
            sm.append(dict(input=ti,output=put(np.array(q,'f4'),5126,'VEC4'),interpolation='LINEAR')); ch.append(dict(sampler=len(sm)-1,target=dict(node=idx[nd],path='rotation')))
            if any(any(k[2]) for k in keys if len(k)>2): sm.append(dict(input=ti,output=put(np.array([np.add(b,k[2]) for k in keys],'f4'),5126,'VEC3'),interpolation='LINEAR')); ch.append(dict(sampler=len(sm)-1,target=dict(node=idx[nd],path='translation')))
        an.append(dict(name=c+'-loop',samplers=sm,channels=ch))
    while len(buf)%4: buf.append(0)
    J=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=nodes,meshes=meshes,materials=[dict(name=m,pbrMetallicRoughness=dict(baseColorFactor=[*map(float,srgb(s.col[m])),1.],metallicFactor=0.,roughnessFactor=1.)) for m in mats],accessors=acc,bufferViews=views,buffers=[dict(byteLength=len(buf))])
    if an: J['animations']=an
    j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4); b=bytes(buf)
    open(out+s.name+'.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b); print('%-14s tri %5d mats %d nodes %d clips %s %dKB'%(s.name,nt,len(mats),len(nodes),list(clips),(len(b)+len(j))//1024))
M.save=save2
