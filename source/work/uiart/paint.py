# Маленькая "акварельная" рисовалка: формы + заливка с пигментом + чернильный контур.
import numpy as np, math
from PIL import Image, ImageDraw
from scipy import ndimage as nd
def hexc(h):
    h=h.lstrip('#'); return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)],np.float32)
def pnoise(h,w,sy,sx,rng):  # периодический гладкий шум 0..1 (sy,sx сигмы)
    a=rng.standard_normal((h,w)).astype(np.float32)
    a=nd.gaussian_filter(a,(sy,sx),mode='wrap'); a-=a.mean(); a/=a.std()+1e-6
    return np.clip(a*.22+.5,0,1)
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def curve(pts,n=14,closed=True):
    P=[np.array(p,float) for p in pts]; N=len(P); out=[]
    rng=range(N) if closed else range(N-1)
    for i in rng:
        p0=P[(i-1)%N] if closed or i>0 else P[0]; p1=P[i]; p2=P[(i+1)%N]; p3=P[(i+2)%N] if closed or i+2<N else P[-1]
        for t in np.linspace(0,1,n,endpoint=False):
            out.append(tuple(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t**3)))
    if not closed: out.append(tuple(P[-1]))
    return out
def ell(cx,cy,rx,ry,rot=0,a0=0,a1=360,n=60):
    r=math.radians(rot); o=[]
    for t in np.linspace(math.radians(a0),math.radians(a1),n):
        x,y=rx*math.cos(t),ry*math.sin(t); o.append((cx+x*math.cos(r)-y*math.sin(r),cy+x*math.sin(r)+y*math.cos(r)))
    return o
def stroke(pts,w,w1=None,smooth=True,cap=True): # лента вдоль кривой, толщина w->w1 (или список)
    p=np.array(curve(pts,12,False) if smooth and len(pts)>2 else pts,float)
    if len(p)==2: p=np.array([p[0]+(p[1]-p[0])*t for t in np.linspace(0,1,8)])
    d=np.gradient(p,axis=0); d/=np.linalg.norm(d,axis=1)[:,None]+1e-9; nrm=np.stack([-d[:,1],d[:,0]],1)
    k=np.linspace(0,1,len(p))
    if isinstance(w,(list,tuple)): ww=np.interp(k,np.linspace(0,1,len(w)),w)
    else: ww=w+(w-w)*k if w1 is None else w+(w1-w)*k
    a=p+nrm*ww[:,None]/2; b=p-nrm*ww[:,None]/2
    o=[tuple(x) for x in a]
    if cap and ww[-1]>1: 
        an=math.atan2(nrm[-1][1],nrm[-1][0]); o+=[(p[-1][0]+ww[-1]/2*math.cos(an-t),p[-1][1]+ww[-1]/2*math.sin(an-t)) for t in np.linspace(0.2,math.pi-.2,7)]
    o+=[tuple(x) for x in b[::-1]]
    if cap and ww[0]>1:
        an=math.atan2(-nrm[0][1],-nrm[0][0]); o+=[(p[0][0]+ww[0]/2*math.cos(an-t),p[0][1]+ww[0]/2*math.sin(an-t)) for t in np.linspace(0.2,math.pi-.2,7)]
    return o
INK=hexc('2e1c16'); 
class Cv:
    def __init__(s,w,h=None,unit=None,seed=1,wob=.45):
        h=h or w; s.w,s.h=w,h; s.u=unit or w/100.; s.rng=np.random.default_rng(seed)
        s.c=np.zeros((h,w,3),np.float32); s.a=np.zeros((h,w),np.float32)
        u=s.u; n=lambda k:(pnoise(h,w,k*u,k*u,s.rng)-.5)
        s.dx=(n(4)*2+n(1.2)*.7)*wob*u*2; s.dy=(n(4)*2+n(1.2)*.7)*wob*u*2
        s.big=pnoise(h,w,9*u,9*u,s.rng); s.mid=pnoise(h,w,2.6*u,2.6*u,s.rng); s.fine=pnoise(h,w,.55*u,.55*u,s.rng)
        s.yy,s.xx=np.mgrid[0:h,0:w].astype(np.float32)
    def _polys(s,shape): return shape if isinstance(shape,list) and shape and isinstance(shape[0],list) else [shape]
    def mask(s,shape,raw=False,box=None):
        polys=s._polys(shape); y0,y1,x0,x1=box or (0,s.h,0,s.w); w,h=max(0,x1-x0),max(0,y1-y0); o=np.zeros((h,w),np.float32)
        if w<2 or h<2: return o
        im=Image.new('L',(w*2,h*2),0); d=ImageDraw.Draw(im)
        for p in polys: d.polygon([((x*s.u-x0)*2,(y*s.u-y0)*2) for x,y in p],fill=255)
        m=np.asarray(im.resize((w,h),Image.BOX),np.float32)/255
        if raw: return m
        sl=(slice(y0,y1),slice(x0,x1)); yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
        return nd.map_coordinates(m,[yy+s.dy[sl],xx+s.dx[sl]],order=1,mode='constant')
    def bbox(s,shape,pad):
        P=np.array([q for p in s._polys(shape) for q in p])*s.u
        x0,y0=np.floor(P.min(0)-pad).astype(int); x1,y1=np.ceil(P.max(0)+pad).astype(int)
        y0,x0=max(0,y0),max(0,x0); return y0,max(y0,min(s.h,y1)),x0,max(x0,min(s.w,x1))
    def fill(s,m,col,sh=.5,hi=.35,ink=1.,r=6.,strokes=None,sa=.3,clip=None,al=1.,inkcol=None,wash=.5,dark=None,cut=None,box=None):
        u=s.u; col=hexc(col) if isinstance(col,str) else np.array(col,np.float32); box=box or (0,s.h,0,s.w); full=np.zeros((s.h,s.w),np.float32)
        sl=(slice(box[0],box[1]),slice(box[2],box[3]))
        if cut is not None: m=m*(1-s.mask(cut,box=box))
        if clip is not None: m=m*(clip[sl] if isinstance(clip,np.ndarray) else s.mask(clip,box=box))
        if m.size==0 or m.max()<=0: return full
        big,mid,fine=s.big[sl],s.mid[sl],s.fine[sl]; C=np.broadcast_to(col,m.shape+(3,)).copy()
        lt=np.clip(col*1.18+np.array([.09,.07,.03],np.float32),0,1); d=np.array([.62,.52,.62],np.float32)*col if dark is None else hexc(dark)
        if sh>0 or hi>0:
            g=nd.gaussian_filter(m,r*u*.5,truncate=3); gy,gx=np.gradient(g); L=(gx*.55+gy*.83)*r*u*1.6
            L=L+(mid-.5)*.32+(fine-.5)*.14
            k=sm(-.10,-.30,L)*sh+sm(-.06,-.18,L)*sh*.45; q=sm(.12,.34,L)*hi
            C=C+(d-col)*np.clip(k,0,1)[...,None]; C=C+(lt-C)*q[...,None]
        C=C*(1+((big-.5)*.34+(mid-.5)*.22+(fine-.5)*.10)*wash)[...,None]
        if strokes is not None: C=C*(1+(s.dirn(strokes)[sl]-.5)*sa*2)[...,None]
        if ink>0 or wash>0:
            ed=nd.distance_transform_edt(np.pad(m>.5,1))[1:-1,1:-1]/u
            C=C*(1-.18*np.exp(-(ed/1.8)**2)*wash)[...,None]
        if ink>0:
            t=ink*(.55+1.1*mid)*1.15
            e=sm(t+.35,t-.25,ed); ic=(col*.22+INK*.78)*.95 if inkcol is None else hexc(inkcol)
            C=C+(ic-C)*(e*.93)[...,None]
        full[sl]=m; m=np.clip(m,0,1)*al
        s.c[sl]=C*m[...,None]+s.c[sl]*(1-m)[...,None]; s.a[sl]=m+s.a[sl]*(1-m)
        return full
    def __call__(s,shape,col,**k):
        b=s.bbox(shape,k.get('r',6.)*s.u*.6+4); return s.fill(s.mask(shape,box=b),col,box=b,**k)
    def dirn(s,ang,l=9.,t=.45):
        key=(ang,l,t)
        if not hasattr(s,'_d'): s._d={}
        if key not in s._d:
            H=int(max(s.w,s.h)*1.5); a=pnoise(H,H,t*s.u,l*s.u,s.rng); a=nd.rotate(a,-ang,reshape=False,order=1,mode='wrap')
            o=(H-s.h)//2,(H-s.w)//2; s._d[key]=a[o[0]:o[0]+s.h,o[1]:o[1]+s.w]
        return s._d[key]
    def line(s,pts,w=1.2,col=None,al=.9,smooth=True,taper=True,clip=None): # чернильный штрих
        ww=[w*.35,w,w*.9,w*.3] if taper else w
        sp=stroke(pts,ww,smooth=smooth,cap=False); b=s.bbox(sp,4); sl=(slice(b[0],b[1]),slice(b[2],b[3])); m=s.mask(sp,box=b); c=INK if col is None else hexc(col); m=np.clip(m*(.75+.5*s.mid[sl]),0,1)*al
        if clip is not None: m=m*clip[sl]
        s.c[sl]=c*m[...,None]+s.c[sl]*(1-m)[...,None]; s.a[sl]=m+s.a[sl]*(1-m)
    def shadow(s,al=.35,off=(1.2,2.2),bl=1.8,col='3a2436'):
        g=nd.gaussian_filter(nd.shift(s.a,(off[1]*s.u,off[0]*s.u),order=1),bl*s.u)*al; c=hexc(col)
        s.c=s.c+c*(g*(1-s.a))[...,None]; s.a=s.a+g*(1-s.a)
    def img(s,size=None):
        # c уже премножен по накоплению над чёрным нулём: восстановим
        a=s.a; c=np.where(a[...,None]>1e-3,s.c/np.maximum(a,1e-3)[...,None],0)
        rgb=c; bg=nd.distance_transform_edt(a<.02,return_indices=True)[1]; rgb=rgb[bg[0],bg[1]]
        im=np.concatenate([np.clip(rgb,0,1),np.clip(a,0,1)[...,None]],2)
        if size:
            w,h=size if isinstance(size,tuple) else (size,size)
            pm=im.copy(); pm[...,:3]*=pm[...,3:]; ch=[np.asarray(Image.fromarray(pm[...,i]).resize((w,h),Image.LANCZOS)) for i in range(4)]
            al=np.clip(ch[3],0,1); im=np.stack([np.where(al>.004,ch[i]/np.maximum(al,.004),0.) for i in range(3)]+[al],2)
            ind=nd.distance_transform_edt(al<.02,return_indices=True)[1]; im[...,:3]=im[...,:3][ind[0],ind[1]]
        return Image.fromarray((np.clip(im,0,1)*255+.5).astype(np.uint8),'RGBA')
