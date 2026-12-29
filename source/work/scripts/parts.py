# geometry helpers: parts are dicts V,F,mat(per face name),W(n x bones),C(n x 4)
import numpy as np, mathutils
from mathutils.bvhtree import BVHTree
def nz(v): v=np.asarray(v,float); return v/max(np.linalg.norm(v),1e-9)
class Surf:
    def __init__(s,V,F,W,N):
        s.V=np.asarray(V); s.W=W; s.N=N; T=[]
        for f in F:
            for k in range(1,len(f)-1): T.append((f[0],f[k],f[k+1]))
        s.T=T; s.b=BVHTree.FromPolygons([tuple(v) for v in s.V],T)
    def near(s,p):
        q,n,i,d=s.b.find_nearest(tuple(p)); return np.array(q),s.interp(q,i,s.N),i,d
    def interp(s,q,i,A):
        a,b,c=s.T[i]; w=mathutils.geometry.barycentric_transform(mathutils.Vector(q),*[mathutils.Vector(s.V[k]) for k in(a,b,c)],mathutils.Vector((1,0,0)),mathutils.Vector((0,1,0)),mathutils.Vector((0,0,1)))
        w=np.clip(np.array(w),0,1); w/=w.sum(); return w[0]*A[a]+w[1]*A[b]+w[2]*A[c]
    def weights(s,p):
        q,n,i,d=s.near(p); return s.interp(q,i,s.W)
    def ray(s,o,d):
        q,n,i,t=s.b.ray_cast(tuple(o),tuple(nz(d))); 
        if q is None: return None
        N=nz(s.interp(q,i,s.N)); return np.array(q),N,i
def part(): return dict(V=[],F=[],mat=[],W=[],C=[])
def add(P,V,F,mat,W,C=None):
    b=len(P['V']); P['V']+=[np.asarray(v,float) for v in V]; P['F']+=[tuple(b+i for i in f) for f in F]; P['mat']+=[mat]*len(F) if isinstance(mat,str) else list(mat); P['W']+=list(W); P['C']+=list(C if C is not None else [np.array((0,0,0,1.))]*len(V))
def lock(P,pts,wid,thk,side,mat,W,C=None,n=4,cap=True):
    """tapered lens-section ribbon. pts kx3, wid/thk k, side kx3 width dir"""
    pts=np.asarray(pts,float); k=len(pts); VV=[];FF=[];WW=[];CC=[]
    for i in range(k):
        t=nz(pts[min(i+1,k-1)]-pts[max(i-1,0)]); s=nz(np.asarray(side[i])-t*np.dot(side[i],t)); u=np.cross(t,s)
        for j in range(n):
            a=2*np.pi*j/n; VV.append(pts[i]+s*np.cos(a)*wid[i]/2+u*np.sin(a)*thk[i]/2); WW.append(W[i]); CC.append(C[i] if C is not None else np.array((0,0,0,1.)))
    for i in range(k-1):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n; FF.append((a,b,b+n,a+n))
    if cap: FF.append(tuple(range(n-1,-1,-1))); FF.append(tuple((k-1)*n+j for j in range(n)))
    add(P,VV,FF,mat,WW,CC)
def tube(P,pts,r,mat,W,n=5,flat=1.0,side=None,closed=False,cap=True):
    pts=np.asarray(pts,float); k=len(pts); r=np.broadcast_to(r,(k,)); VV=[];FF=[];WW=[]
    up=np.array((0,0,1.)) 
    for i in range(k):
        a=pts[(i-1)%k] if closed else pts[max(i-1,0)]; b=pts[(i+1)%k] if closed else pts[min(i+1,k-1)]
        t=nz(b-a); s=np.asarray(side[i],float) if side is not None else (np.cross(t,up) if abs(t[2])<.95 else np.cross(t,(0,1,0))); s=nz(s-t*np.dot(s,t)); u=np.cross(t,s)
        for j in range(n):
            q=2*np.pi*(j+.5)/n; VV.append(pts[i]+s*np.cos(q)*r[i]*flat+u*np.sin(q)*r[i]); WW.append(W[i])
    for i in range(k if closed else k-1):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n; c=((i+1)%k)*n; FF.append((a,b,c+(j+1)%n,c+j))
    if cap and not closed: FF.append(tuple(range(n-1,-1,-1))); FF.append(tuple((k-1)*n+j for j in range(n)))
    add(P,VV,FF,mat,WW)
def sheet(P,G,mat,W,C=None,flip=False):
    """G rows x cols x3"""
    G=np.asarray(G); r,c=G.shape[:2]; F=[]
    for i in range(r-1):
        for j in range(c-1):
            f=(i*c+j,i*c+j+1,(i+1)*c+j+1,(i+1)*c+j); F.append(f[::-1] if flip else f)
    add(P,G.reshape(-1,3),F,mat,np.asarray(W).reshape(r*c,-1),None if C is None else np.asarray(C).reshape(r*c,4))
def curve(pts,n):
    """catmull-rom resample"""
    p=np.asarray(pts,float); m=len(p); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; t=np.linspace(0,d[-1],n); q=np.r_[[2*p[0]-p[1]],p,[2*p[-1]-p[-2]]]; out=[]
    for x in t:
        i=min(max(np.searchsorted(d,x,'right')-1,0),m-2); u=(x-d[i])/max(d[i+1]-d[i],1e-9); a,b,c,e=q[i:i+4]
        out.append(.5*((2*b)+(c-a)*u+(2*a-5*b+4*c-e)*u*u+(3*b-a-3*c+e)*u**3))
    return np.array(out)
