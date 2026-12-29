# stylised people: Quaternius bodies + own heads, hair, hats, clothes details
from parts import *
from hbody import nbavg, normals
import bpy,bmesh
QD='/root/dl/qs/public/glb/modular_'
KEEP=['Hips','Abdomen','Torso','Chest','Neck','Head','Shoulder.L','UpperArm.L','LowerArm.L','Hand.L','Shoulder.R','UpperArm.R','LowerArm.R','Hand.R','UpperLeg.L','LowerLeg.L','Foot.L','UpperLeg.R','LowerLeg.R','Foot.R']
PAR={'Hips':None,'Abdomen':'Hips','Torso':'Abdomen','Chest':'Torso','Neck':'Chest','Head':'Neck','Shoulder.L':'Chest','UpperArm.L':'Shoulder.L','LowerArm.L':'UpperArm.L','Hand.L':'LowerArm.L','Shoulder.R':'Chest','UpperArm.R':'Shoulder.R','LowerArm.R':'UpperArm.R','Hand.R':'LowerArm.R','UpperLeg.L':'Hips','LowerLeg.L':'UpperLeg.L','Foot.L':'LowerLeg.L','UpperLeg.R':'Hips','LowerLeg.R':'UpperLeg.R','Foot.R':'LowerLeg.R'}
def RYm(a): c,s=np.cos(a),np.sin(a); return np.array(((c,0,s),(0,1,0),(-s,0,c)))
def loadq(path,want):
    """-> dict piece -> (V,F,matnames,W(n x KEEP)), joints"""
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=QD+path+'.glb')
    A=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; J={b.name:np.array(A.matrix_world@b.head_local) for b in A.data.bones}; PB={b.name:(b.parent.name if b.parent else None) for b in A.data.bones}
    out={}
    for o in [o for o in bpy.data.objects if o.type=='MESH' and 'Ico' not in o.name]:
        key=o.name.split('.')[0].split('_')[-1]
        if key not in want: continue
        bm=bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-4); dl=bm.verts.layers.deform.active
        gn=[g.name for g in o.vertex_groups]; V=np.array([v.co for v in bm.verts]); W=np.zeros((len(V),len(KEEP))); FW=np.zeros((len(V),len(gn)))
        for i,v in enumerate(bm.verts):
            for g,w in v[dl].items(): FW[i,g]=w
        # curl the fingers into a relaxed hand, then drop finger bones
        for sd,sg in(('L',1),('R',-1)):
            for fi,(nm,am) in enumerate((('Index',.42),('Middle',.50),('Ring',.58),('Pinky',.62),('Thumb',.25))):
                ch=[nm+'%d.%s'%(k,sd) for k in(1,2,3) if nm+'%d.%s'%(k,sd) in gn]; ang=0;M=np.eye(3);T=np.zeros(3); base=V.copy(); acc=np.zeros_like(V); tw=np.zeros(len(V))
                for b in ch:
                    R=RYm(sg*am) if nm!='Thumb' else RYm(sg*am)@np.array(((np.cos(.12),-np.sin(.12)*sg,0),(np.sin(.12)*sg,np.cos(.12),0),(0,0,1)))
                    p=J[b]; T=M@(p-R@p)+T; M=M@R; w=FW[:,gn.index(b)]; acc+=w[:,None]*(base@M.T+T); tw+=w
                V=V*(1-tw)[:,None]+acc
        for j,g in enumerate(gn):
            b=g
            while b and b not in KEEP: b=PB.get(b)
            if g=='Root' or b is None: b='Hips'
            W[:,KEEP.index(b)]+=FW[:,j]
        W/=np.maximum(W.sum(1),1e-9)[:,None]
        out[key]=(V,[[v.index for v in f.verts] for f in bm.faces],[o.data.materials[f.material_index].name.split('.')[0] for f in bm.faces],W)
    return out,{b:J[b] for b in KEEP}
def one(b): w=np.zeros(len(KEEP)); w[KEEP.index(b)]=1; return w
def white(n,c=(0,.5,0,1.)): return [np.array(c,float)]*n
# ---------------- head
class Head:
    """c: skull centre, h: head height chin->crown"""
    def __init__(s,c,h,jaw=.37,cheek=1.0,nose=1.0,wide=1.0,chin=1.0):
        s.c=np.array(c,float); s.k=h/.25; k=s.k
        ph=[]; # azimuth dense at the front
        n=30
        for i in range(n): u=(i/n)*2-1; ph.append(np.pi*(.42*u+.58*u**3))
        th=np.pi*np.linspace(0,1,22)**.94; V=[(0,0,.118)]; 
        for t in th[1:-1]:
            for p in ph:
                d=np.array((np.sin(t)*np.sin(p),-np.sin(t)*np.cos(p),np.cos(t))); q=d*np.array((.094*wide,.104,.118 if d[2]>0 else .132*chin)); dn=max(0,-d[2])
                q[0]*=1-jaw*dn**2.0*1.25; 
                if q[1]>0: q[1]*=1-.55*dn**1.2
                else: q[1]*=1-.26*dn**2.2
                q[1]+= .012*sgn(q[1])*0
                V.append(q)
        V.append((0,-.030,-.132*chin)); V=np.array(V,float); m=len(th)-2; F=[(0,1+(j+1)%n,1+j)[::-1] for j in range(n)]
        for i in range(m-1):
            for j in range(n): a=1+i*n+j; b=1+i*n+(j+1)%n; F.append((a,a+n,b+n,b)[::1])
        F+= [(len(V)-1,1+(m-1)*n+(j+1)%n,1+(m-1)*n+j) for j in range(n)]
        F=[f if np.dot(np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]]),V[list(f)].mean(0))>0 else f[::-1] for f in F]
        def bump(c,r,d,vec):
            P=V.copy(); P[:,0]=abs(P[:,0]); g=np.exp(-(((P-np.array(c))/np.array(r))**2).sum(1))*d; V[:]+=np.c_[np.sign(V[:,0])*vec[0]*g,vec[1]*g,vec[2]*g]
        bump((.050,-.070,-.052),(.028,.04,.028),.0075*cheek,(.5,-.85,0)); bump((.037,-.098,-.004),(.020,.04,.020),.0045,(0,1,0)); bump((0,-.09,-.108*chin),(.034,.06,.026),.013,(0,-1,-.15)); bump((.045,-.05,-.092*chin),(.028,.05,.028),.005,(.7,-.5,-.2))
        bump((0,-.102,-.034),(.0125,.05,.0135),.0165*nose,(0,-1,-.12)); bump((0,-.104,-.012),(.010,.05,.026),.0060*nose,(0,-1,0))
        s.V=V*k+s.c; s.F=F; P=(V)*1.0; bl=np.exp(-((np.abs(P[:,0])-.052)**2/.020**2+(P[:,2]+.040)**2/.016**2))*(P[:,1]<0); s.C=np.c_[bl*.85+.35*np.exp(-((P[:,0]**2)/.012**2+(P[:,2]+.036)**2/.012**2))*(P[:,1]<-.1),np.full(len(P),.5),np.zeros(len(P)),np.ones(len(P))]
        s.W=[one('Head')]*len(V); s.S=Surf(s.V,F,np.array(s.W),normals(s.V,F))
    def at(s,x,z,off=0):   # face point from the front, local units
        o=s.c+np.array((x,-.4,z))*s.k; q,n,_=s.S.ray(o,(0,1,0)); return q+n*off*s.k,n
    def out(s,phi,th,off):  # radial point: phi azimuth from the front, th polar from the top
        d=np.array((np.sin(th)*np.sin(phi),-np.sin(th)*np.cos(phi),np.cos(th))); q,n,_=s.S.ray(s.c+d*s.k*.4,-d); return q+nz(d)*off*s.k
    def patch(s,P,cx,cz,rx,rz,off,mat,n=14,rot=0,keys=None,lid=None,pw=2.0):
        V=[];K=[]
        for r in(0,.55,1):
            for a in (np.linspace(0,2*np.pi,n,endpoint=False) if r else [0]):
                ca,sa=np.cos(a),np.sin(a); x=np.sign(ca)*abs(ca)**(2/pw)*rx*r; z=np.sign(sa)*abs(sa)**(2/pw)*rz*r; x,z=x*np.cos(rot)-z*np.sin(rot),x*np.sin(rot)+z*np.cos(rot); V.append(s.at(cx+x,cz+z,off)[0])
                if lid is not None: K.append(s.at(cx+x,lid+(cz+z-lid)*.10,off)[0])
        F=[(0,1+j,1+(j+1)%n) for j in range(n)]+[(1+j,1+n+j,1+n+(j+1)%n,1+(j+1)%n) for j in range(n)]; b=len(P['V']); add(P,V,F,mat,[one('Head')]*len(V),white(len(V)))
        if keys is not None:
            for i,k in enumerate(K): keys[b+i]=k
    def strip(s,P,pts,w,off,mat,keys=None,kpts=None):
        def mk(pp): 
            o=[];
            for i,(x,z) in enumerate(pp):
                a=np.array(pp[max(i-1,0)]);b=np.array(pp[min(i+1,len(pp)-1)]); t=(b-a)/max(np.linalg.norm(b-a),1e-9); nn=np.array((-t[1],t[0])); 
                for sg in(1,-1): o.append(s.at(x+nn[0]*w[i]/2*sg,z+nn[1]*w[i]/2*sg,off)[0])
            return o
        V=mk(pts); F=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(pts)-1)]; q=np.cross(V[1]-V[0],V[3]-V[0]); 
        if q[1]>0: F=[f[::-1] for f in F]
        b=len(P['V']); add(P,V,F,mat,[one('Head')]*len(V),white(len(V)))
        if keys is not None and kpts is not None:
            for i,k in enumerate(mk(kpts)): keys[b+i]=k
def sgn(x): return 1 if x>0 else -1
def face(P,H,keys,eye='Eye',es=1.0,brow=1.0,browz=0.0,smile=1.0,old=0,lash=1.0,ez=-.008,ex=.036):
    b=len(P['V']); add(P,H.V,H.F,'Skin',H.W,H.C)
    for sg in(1,-1):
        cx=sg*ex; rx,rz=.0165*es,.0165*es; lid=ez-.45*rz
        H.patch(P,cx,ez,rx,rz*(1-.12*old),.0012,'EyeWhite',keys=keys,lid=lid,pw=2.3)
        H.patch(P,cx-sg*.0012,ez+.0004,rx*.70,rz*.93*(1-.1*old),.0026,eye,keys=keys,lid=lid)
        H.patch(P,cx-sg*.0012,ez+.001,rx*.36,rz*.55,.0036,'EyeBlack',n=10,keys=keys,lid=lid)
        H.patch(P,cx+.0050*es,ez+.0062*es,rx*.21,rz*.24,.0046,'EyeWhite',n=8,keys=keys,lid=lid)
        a=np.linspace(-.05,1.05,8); arc=lambda q,up:(cx+sg*(q*2-1)*rx*1.12,ez+(np.sin(np.pi*min(max(q,0.02),.98))**.62*rz*1.02 if up else -np.sin(np.pi*min(max(q,.02),.98))*rz*.25-.45*rz)+(.0015 if q>.9 and up else 0))
        H.strip(P,[arc(q,1) for q in a],[.0018,.0030,.0040,.0046,.0050,.0050,.0044,.0014],.0042,'EyeBlack',keys,[arc(q,0) for q in a])
        bz=ez+.0305+browz; a=np.linspace(0,1,6); H.strip(P,[(cx+sg*(-.017+.036*q),bz+.0055*np.sin(np.pi*(q*.8+.12))-.004*q) for q in a],np.array([.0040,.0056,.0056,.0048,.0036,.0014])*brow,.0022,'Brow')
    a=np.linspace(-1,1,9); H.strip(P,[(x*.0185*smile,-.0745-.0055*smile*(1-x*x)+.0045*x*x*0+.003*abs(x)**3) for x in a],np.array([.0010,.0020,.0026,.0030,.0032,.0030,.0026,.0020,.0010]),.0016,'Mouth')
    for sg in(1,-1): # ears
        c=H.c+np.array((sg*.092,.006,-.018))*H.k; k=H.k; V=[];n=8
        for r,o in((1,0),(.75,.009),(.0,.004)):
            for a in np.linspace(0,2*np.pi,n,endpoint=False): V.append(c+np.array((sg*(o+.002),.010*np.sin(a)*0+.014*r*np.cos(a)+.006*o*100*.1,.022*r*np.sin(a)))*k)
        F=[(j,(j+1)%n,n+(j+1)%n,n+j) for j in range(n)]+[(n+j,n+(j+1)%n,2*n+(j+1)%n,2*n+j) for j in range(n)]; F=[f if sg<0 else f[::-1] for f in F]; add(P,V,F,'Skin',[one('Head')]*len(V),white(len(V),(.25,.5,0,1)))
def hairlock(P,H,pts,w,th,W=None,idx=0,side=None,k=9,mat='Hair',prof=(.7,1,1,.75,.08),n=4):
    pts=curve(pts,k); u=np.linspace(0,1,k); wd=w*H.k*np.interp(u,[0,.2,.55,.82,1],prof); tk=th*H.k*np.interp(u,[0,.3,.8,1],[.9,1,.7,.15]); sd=[]
    for i,p in enumerate(pts):
        r=nz(p-H.c-np.array((0,.02,-.02))*H.k); t=nz(pts[min(i+1,k-1)]-pts[max(i-1,0)]); sd.append(np.cross(r,t) if side is None else side)
    lock(P,pts,wd,tk,sd,mat,[one('Head')]*k if W is None else [W(p) for p in pts],[np.array((x*x,(idx%3)/2,0,1)) for x in u],n=n)
def haircap(P,H,hl,off=.013,rows=8,cols=28,mat='Hair',puff=None):
    """hl(phi)->polar angle of the hairline"""
    V=[H.out(0,0.001,off+.002)]; C=[np.array((0,.5,0,1))]
    for r in range(1,rows+1):
        for j in range(cols):
            ph=2*np.pi*j/cols-np.pi; u=r/rows; t=hl(ph)*u; o=off*(1 if u<.85 else np.interp(u,[.85,1],[1,.1])); o+= .0025*np.sin(ph*14+r*.3)*np.sin(np.pi*u); 
            if puff: o+=puff(ph,t)
            V.append(H.out(ph,t,o)); C.append(np.array((0,.35+.3*(j%2),0,1)))
    F=[(0,1+j,1+(j+1)%cols) for j in range(cols)]
    for r in range(rows-1):
        for j in range(cols): a=1+r*cols+j;b=1+r*cols+(j+1)%cols; F.append((a,a+cols,b+cols,b))
    V=np.array(V); F=[f if np.dot(np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]]),V[list(f)].mean(0)-H.c)>0 else f[::-1] for f in F]; add(P,V,F,mat,[one('Head')]*len(V),C)
def hat(P,H,mat='Hat',band='HatBand',brim=.215,crown=.105,tilt=-.10,z=.052,cr=(.112,.122),curl=.030,pinch=.016,droop=.02,seg=26):
    k=H.k; V=[]; c=H.c+np.array((0,.006,z))*k; ct,st=np.cos(tilt),np.sin(tilt); prof=[]
    # (radius factor on crown ellipse, extra radius, z, material)
    rows=[('brim',1.0,-.004),('brim',.985,.003),('brim',.62,.006),('brim',.25,.003),('brim',0,.0),('band',0,.004),('band',0,.028),('cr',-.004,.030),('cr',-.010,crown*.80),('cr',-.022,crown*.97),('cr',-.055,crown*1.0),('cr',-.09,crown*.965)]
    ms=[]; 
    for i,(t,a,zz) in enumerate(rows):
        for j in range(seg):
            p=2*np.pi*j/seg; s_,c_=np.sin(p),np.cos(p); ex=0
            if t=='brim': rr=a*(brim-.115); zz2=zz+(curl*(abs(s_)**2.2)-droop*abs(c_)**2)*a**1.7
            elif t=='band': rr=.0045 if True else 0; zz2=zz
            else: rr=a; zz2=zz-(pinch*np.exp(-(s_/.45)**2)*(1 if a<-.02 else .3) if a<-.008 else 0)
            q=np.array(((cr[0]+rr)*s_,-(cr[1]+rr)*c_,zz2)); 
            q=np.array((q[0],q[1]*ct-q[2]*st,q[1]*st+q[2]*ct)); V.append(c+q*k)
    tp=np.array((0,0,crown*.955-pinch)); tp=np.array((0,-tp[2]*st,tp[2]*ct)); V.append(c+tp*k); F=[]
    for i in range(len(rows)-1):
        for j in range(seg): a=i*seg+j;b=i*seg+(j+1)%seg; F.append((a,b,b+seg,a+seg)); ms.append(band if rows[i][0]=='band' else mat)
    t0=(len(rows)-1)*seg; 
    for j in range(seg): F.append((t0+j,t0+(j+1)%seg,len(V)-1)); ms.append(mat)
    # underside of the brim and inner crown
    b0=len(V)
    for i,(a,zz) in enumerate(((1.0,-.004),(.6,-.003),(0,-.006),(-.10,.012))):
        for j in range(seg):
            p=2*np.pi*j/seg; s_,c_=np.sin(p),np.cos(p); rr=a*(brim-.115) if a>=0 else a; q=np.array(((cr[0]+rr)*s_,-(cr[1]+rr)*c_,zz+(curl*(abs(s_)**2.2)-droop*abs(c_)**2)*max(a,0)**1.7)); q=np.array((q[0],q[1]*ct-q[2]*st,q[1]*st+q[2]*ct)); V.append(c+q*k)
    for i in range(3):
        for j in range(seg): a=b0+i*seg+j;b=b0+i*seg+(j+1)%seg; F.append((a,a+seg,b+seg,b)); ms.append(mat)
    V=np.array(V); 
    f=F[seg*8]; 
    if np.dot(np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]]),V[list(f)].mean(0)-c)<0: F=[g[::-1] for g in F]
    add(P,V,F,ms,[one('Head')]*len(V),white(len(V)))
def ring(P,S,y0z,rad,mat,wfun,r=.012,flat=2.0,n=16,off=.008,axis='z',c=None,tilt=0):
    """ring around a body part by raycasting towards centre c"""
    pts=[];sd=[]
    for a in np.linspace(0,2*np.pi,n,endpoint=False):
        d=np.array((np.cos(a),np.sin(a),0.)) if axis=='z' else np.array((0,np.cos(a),np.sin(a))); o=np.array(c)+np.array((0,0,tilt*d[1])) if axis=='z' else np.array(c); h=S.ray(o+d*rad,-d); p=h[0] if h else o+d*.05; pts.append(p+d*off); sd.append((0,0,1) if axis=='z' else (1,0,0))
    tube(P,pts,r,mat,[wfun(p) for p in pts],n=5,flat=flat,side=sd,closed=True)
def braid(P,path,w0,mat='Hair',tie='Scarf',W=None,n=11):
    c=curve(path,n*2+1)
    for i in range(n):
        u=i/(n-1); s=1 if i%2 else -1; a=c[i*2]; b=c[min(i*2+2,len(c)-1)]; t=nz(b-a); back=nz(np.array((0,1,0))-t*t[1]); x=np.cross(t,back); w=w0*(1-.45*u)*(1 if i else .8)
        p0=a+x*s*w*.62-t*w*.35; p1=(a+b)/2+x*s*w*.30+back*w*.18; p2=b-x*s*w*.35+t*w*.55; pts=[p0-back*w*.1,(p0+p1)/2+back*w*.22+x*s*w*.12,p1+back*w*.1,(p1+p2)/2+back*.0,p2-back*w*.25]
        lock(P,pts,np.array((.35,1.0,1.08,.85,.25))*w*1.05,np.array((.4,.95,1.0,.8,.3))*w*.95,[x*.55+t*.8*s]*5,mat,[W(p) for p in pts],[np.array((.1,(i%2)*.8+.1,0,1))]*5,n=8)
    e=c[-1]; t=nz(c[-1]-c[-3]); tube(P,[e-t*.012,e+t*.004,e+t*.018],[w0*.34,w0*.42,w0*.34],tie,[W(e)]*3,n=7)
    for j in range(5):
        a=2*np.pi*j/5; d=np.array((np.cos(a),np.sin(a)*.8,0)); lock(P,[e+t*.01+d*w0*.12,e+t*.05+d*w0*.42,e+t*(.10+.01*(j%2))+d*w0*.18],np.array((.5,.8,.06))*w0,np.array((.4,.6,.06))*w0,[np.cross(t,d)]*3,mat,[W(e)]*3,[np.array((.6,(j%3)/2,0,1))]*3)
