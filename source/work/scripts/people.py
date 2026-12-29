from human import *
def scaleJ(J,s): return {b:p*s for b,p in J.items()}
from hhair import smf
def inflate(V,F,sel,d): N=normals(V,F); return V+N*(np.asarray(sel,float)*d)[:,None]
def base(cfg):
    """assemble the clothed body; returns parts dict 'Body', joints"""
    B=part(); J=None
    for path,want,cmap in cfg['src']:
        o,j=loadq(path,want); J=J or j
        for key in want:
            V,F,M,W=o[key]; V=V*cfg['s']; fn=cmap.get('_fn'); 
            M=[cmap.get(m,m) for m in M]
            if fn: V,F,M,W=fn(key,V,F,M,W)
            b=np.zeros(len(V)); add(B,V,F,M,W,white(len(V),(0,.5,0,1)))
    return B,scaleJ(J,cfg['s'])
def fcz(V,F): return np.array([V[list(f)].mean(0) for f in F])
def drop(V,F,M,W,keep):
    F2=[f for f,k in zip(F,keep) if k]; M2=[m for m,k in zip(M,keep) if k]; used=np.unique(sum(F2,[])); mp=-np.ones(len(V),int); mp[used]=np.arange(len(used)); return V[used],[[mp[i] for i in f] for f in F2],M2,W[used]
def surf_of(B,skip=()): 
    V=np.array(B['V']); F=[f for f,m in zip(B['F'],B['mat']) if m not in skip]; return Surf(V,F,np.array(B['W']),normals(V,F))
def armring(B,S,x,mat,r=.010,flat=2.2,off=.006,z=None,rad=.12,n=14):
    for sg in(1,-1): ring(B,S,None,rad,mat,S.weights,r=r,flat=flat,n=n,off=off,axis='x',c=(sg*x,z[0],z[1]))
def neck(B,c0,c1,r0,r1): tube(B,[c0,(np.array(c0)+c1)/2,c1],[r0,(r0+r1)/2*.97,r1],'Skin',[one('Neck')]*3,n=12)
def scarf(B,S,c,z,r=.075,mat='Scarf',tails=True):
    pts=[];n=18;W=[]
    for a in np.linspace(0,2*np.pi,n,endpoint=False):
        x,y=np.cos(a),np.sin(a); d=np.array((x,y,0)); o=np.array((c[0],c[1],z+.026*y)); h=S.ray(o+d*.4,-d); q=h[0] if h and np.linalg.norm((h[0]-o)[:2])<r*1.5 else o+d*r; pts.append(q+d*.007+np.array((0,0,.012+.003*np.sin(a*5)))); W.append(one('Neck')*.4+one('Chest')*.6)
    tube(B,pts,.019,mat,W,n=7,flat=1.15,side=[(np.cos(a),np.sin(a),.35) for a in np.linspace(0,2*np.pi,n,endpoint=False)],closed=True)
    if tails:
        k=pts[int(n*.75)]+np.array((.010,-.012,-.010)); w=one('Chest'); tube(B,[k+np.array((-.022,0,.0)),k+np.array((0,-.012,0)),k+np.array((.022,0,0))],[.012,.020,.012],mat,[w]*3,n=6)
        for dx,l in((-.030,.105),(.026,.085)):
            p=[k,k+np.array((dx*.6,-.016,-l*.4)),k+np.array((dx*1.2,-.018,-l))]; q=[]
            for v in p: 
                h=S.ray(v+np.array((0,-.3,0)),(0,1,0)); q.append(np.array((v[0],min(v[1],(h[0][1] if h else 9)-.008),v[2])))
            lock(B,q,[.018,.045,.012],[.012,.010,.005],[(1,0,0)]*3,mat,[w]*3)
def collar(B,c,z,r,mat='Shirt'):
    n=20; G=[];W=[]
    for i,(rr,zz) in enumerate(((r*.90,.006),(r*.98,.036),(r*1.10,.028),(r*1.32,-.012))):
        for a in np.linspace(-np.pi*.90,np.pi*.90,n): G.append((c[0]+np.sin(a)*rr,c[1]+np.cos(a)*rr,z+zz+.012*np.cos(a)*(1 if i<3 else .3)-(.016*(abs(a)/np.pi)**4 if i==3 else 0))); W.append(one('Chest')*.7+one('Neck')*.3)
    sheet(B,np.array(G).reshape(4,n,3),mat,np.array(W).reshape(4,n,-1)); sheet(B,np.array(G).reshape(4,n,3)-np.array((0,0,.002)),mat,np.array(W).reshape(4,n,-1),flip=True)
def finish(parts,J,hc,hk,extra=None):
    """rename bones, build rig dicts"""
    r=dict(J); r['Head']=np.array((0,hc[1]+.018,hc[2]-.105*hk)); r['Neck']=np.array((0,J['Neck'][1],J['Neck'][2]))
    return parts,r
def heroine_like(cfg):
    s=cfg['s']
    def fn(key,V,F,M,W):
        c=fcz(V,F)
        if key=='Body':
            M=['Shirt' if (m=='Skin' and .15*s<abs(q[0])<.325*s) else m for m,q in zip(M,c)]
            x=abs(V[:,0]); sl=smf(.12*s,.2*s,x)*(1-smf(.325*s,.335*s,x)); V=inflate(V,F,sl,.012); lo=(1-smf(1.02*s,1.15*s,V[:,2]))*smf(.94*s,1.0*s,V[:,2])*(x<.2); V=inflate(V,F,lo,.010)
            V=V.copy(); ha=smf(.60*s,.66*s,x)
            sg=np.sign(V[:,0]); hc_=np.array((.60*s,-.093*s,1.445*s)); V[:,0]=np.where(ha>0,sg*(hc_[0]+(abs(V[:,0])-hc_[0])*(1+.06*ha)),V[:,0]); 
            for k in(1,2): V[:,k]=np.where(ha>0,hc_[k]+(V[:,k]-hc_[k])*(1+.10*ha),V[:,k])
        if key=='Legs' : V=inflate(V,F,np.ones(len(V)),.004); lo=V[:,2]<.36*s; V[:,0]=np.where(lo,np.sign(V[:,0])*(.098*s+(abs(V[:,0])-.098*s)*.72),V[:,0]); V[:,1]=np.where(lo,-.075*s+(V[:,1]+.075*s)*.72,V[:,1])
        if key=='Feet': V=V.copy(); 
        return V,F,M,W
    B,J=base(dict(s=s,src=[('women/Casual',['Body'],{'White':'Shirt','_fn':fn}),('women/Casual',['Legs'],{'Orange':'Pants','_fn':fn}),('women/Adventurer',['Feet'],{'Brown_02':'Boots','Brown2':'BootsTrim','_fn':fn})]))
    S=surf_of(B); hk=cfg['hk']; hc=np.array((0,-.052,cfg['top']-(.118+.013)*hk)); H=Head(hc,.25*hk,**cfg.get('head',{}))
    # sleeve cuffs, belt, scarf, neck
    armring(B,S,.322*s,'Shirt',r=.0115,flat=2.0,off=.006,z=(-.060*s,1.443*s),rad=.10)
    ring(B,S,None,.3,'Belt',lambda p:one('Hips')*.5+one('Abdomen')*.5,r=.008,flat=2.5,n=22,off=.005,c=(0,-.065*s,1.092*s)); h=S.ray((0,-.5,1.092*s),(0,1,0))[0]; tube(B,[h+np.array((0,-.012,0)),h+np.array((0,-.022,0))],[.022,.020],'Buckle',[one('Hips')]*2,n=6,flat=1.2,side=[(1,0,0)]*2)
    neck(B,(0,-.040*s,1.46*s),(0,hc[1]+.022,hc[2]-.085*hk),.050*s,.043*s); 
    keys={}; face(B,H,keys,**cfg.get('face',{})); B['_kb']=keys
    return B,J,S,H,hc,hk
def blinkmesh(B):
    K=np.array(B['V']); 
    for i,k in B.pop('_kb').items(): K[i]=k
    return {'blink':K}
def bangs(P,H,curt=1.0,idx=0):
    f=lambda x,z,o:H.at(x,z,o)[0]
    for sg in(1,-1):
        o=H.out
        hairlock(P,H,[o(sg*.10,.42,.016),o(sg*.42,.80,.020),o(sg*.85,1.20,.017),o(sg*1.18,1.62,.014),o(sg*1.28,2.02,.014)],.052,.020,idx=0)
        hairlock(P,H,[o(sg*.04,.50,.018),o(sg*.30,.90,.022),o(sg*.66,1.22,.018),o(sg*.98,1.55,.013)],.042,.018,idx=1)
        hairlock(P,H,[o(sg*.25,.38,.018),o(sg*.80,.80,.022),o(sg*1.35,1.25,.020),o(sg*1.62,1.75,.016),o(sg*1.75,2.15,.010)],.060,.022,idx=2)
    hairlock(P,H,[H.out(-.02,.50,.018),H.out(.16,.86,.023),H.out(.34,1.14,.018),H.out(.40,1.32,.010)],.034,.016,idx=2)
def heroine():
    B,J,S,H,hc,hk=heroine_like(dict(s=.903,top=1.672,hk=1.10,face=dict(eye='Eye',es=1.10)))
    hl=lambda p: np.interp(abs(p),[0,.5,.95,1.25,1.6,2.1,np.pi],[.86,.90,1.10,1.52,1.95,2.22,2.36])
    haircap(B,H,hl); bangs(B,H); o=H.out
    for sg in(1,-1):
        for i,(a,b) in enumerate(((1.7,2.15),(2.1,2.5),(2.55,2.85))): hairlock(B,H,[o(sg*a*.75,.45,.016),o(sg*a,1.0,.021),o(sg*b,1.6,.018),o(sg*(b+.25),2.1,.018),o(sg*3.0,2.45,.014)],.058,.018,idx=i)
    nape=H.out(np.pi,2.30,.012); 
    wb=lambda p:(lambda u: one('Head')*(1-u)+one('Chest')*u)(smf(nape[2]-.03,nape[2]-.16,p[2])*1.0 if False else float(np.clip((nape[2]-.02-p[2])/.16,0,1)))
    by=lambda z:(lambda h:(h[0][1] if h else .05))(S.ray((0.03,.5,z),(0,-1,0)))
    path=[nape+np.array((0,-.01,.02)),nape+np.array((.012,.022,-.05))]+[np.array((x,by(z)+.030,z)) for x,z in((.030,nape[2]-.13),(.050,nape[2]-.22),(.055,nape[2]-.31),(.045,nape[2]-.40))]
    braid(B,path,.066,W=wb); B['_braid']=nape
    scarf(B,S,(0,-.046,0),1.345,r=.075)
    T=part(); hat(T,H,tilt=-.36,z=.058,brim=.200,droop=-.012,curl=.026)
    B['keys']=blinkmesh(B); return dict(Heroine=B,Hat=T),finish(None,J,hc,hk)[1],S
COL=dict(Skin='#f0c39c',Hair='#8a4f2a',Eye='#5a3a22',EyeBlack='#22130f',EyeWhite='#fffaf0',Brow='#5f3520',Mouth='#a8483c',Shirt='#f0e4cc',Pants='#4f6f92',Boots='#7a4726',BootsTrim='#965c34',Belt='#5a341e',Buckle='#d8b060',Scarf='#c9472f',Hat='#e6c274',HatBand='#c9472f',Dress='#a0607a',Apron='#f4ead4',Vest='#6b5238',Beard='#efe9dd',Cap='#5c5548',Suspenders='#7a4a2a')
def cap(P,H,mat='Cap'):
    """soft flat cap"""
    k=H.k; seg=24; c=H.c+np.array((0,.004,.040))*k; rows=[(1.0,0.0,0),(1.04,.020,0),(1.16,.046,-.012),(1.10,.078,-.016),(.80,.098,-.014),(.40,.104,-.008)]; V=[]
    tl=-.16
    def T(q): return c+np.array((q[0],q[1]*np.cos(tl)-q[2]*np.sin(tl),q[1]*np.sin(tl)+q[2]*np.cos(tl)))*k
    for r,z,dy in rows:
        for j in range(seg): p=2*np.pi*j/seg; V.append(T(np.array((.107*r*np.sin(p),-.117*r*np.cos(p)+dy,z))))
    V.append(T(np.array((0,-.004,.105)))); F=[]
    for i in range(len(rows)-1):
        for j in range(seg): a=i*seg+j;b=i*seg+(j+1)%seg; F.append((a,b,b+seg,a+seg))
    t0=(len(rows)-1)*seg; F+=[(t0+j,t0+(j+1)%seg,len(V)-1) for j in range(seg)]; add(P,V,F,mat,[one('Head')]*len(V),white(len(V)))
    G=[]; n=11
    for i,(r,z) in enumerate(((1.0,.010),(1.02,.012),(1.36,-.012),(1.40,-.020))):
        for a in np.linspace(-1.05,1.05,n): e=np.cos(a/1.05*np.pi/2)**.5; rr=1+(r-1)*e; G.append(T(np.array((.107*rr*np.sin(a),-.117*rr*np.cos(a),z))))
    G=np.array(G).reshape(4,n,3); W=np.array([one('Head')]*(4*n)).reshape(4,n,-1); sheet(P,G,mat,W); sheet(P,G-np.array((0,0,.007*k)),mat,W,flip=True)
def people_body(cfg,fnx=None):
    s=cfg['s']; B,J=base(cfg); S=surf_of(B); hk=cfg['hk']; hc=np.array((0,cfg.get('hy',-.052),cfg['top']-(.118+.013)*hk)); H=Head(hc,.25*hk,**cfg.get('head',{}))
    r=cfg.get('nr',.050); neck(B,(0,-.040*s,1.45*s),(0,hc[1]+.022,hc[2]-.085*hk),r*s,r*s*.88); keys={}; face(B,H,keys,**cfg.get('face',{})); B['_kb']=keys; return B,J,S,H,hc,hk
def hands(V,F,s,g,x0=.60,z=1.445,y=-.093):
    V=V.copy(); x=abs(V[:,0]); ha=smf(x0*s,(x0+.06)*s,x); sg=np.sign(V[:,0]); V[:,0]=np.where(ha>0,sg*(x0*s+(x-x0*s)*(1+g*.6*ha)),V[:,0])
    for k,c in((1,y*s),(2,z*s)): V[:,k]=np.where(ha>0,c+(V[:,k]-c)*(1+g*ha),V[:,k])
    return V
def maya():
    B,J,S,H,hc,hk=heroine_like(dict(s=.912,top=1.69,hk=1.08,head=dict(jaw=.40),face=dict(eye='Eye',es=1.05,brow=1.15,smile=.85)))
    hl=lambda p: np.interp(abs(p),[0,.5,.95,1.25,1.6,2.1,np.pi],[.84,.90,1.10,1.50,1.90,2.20,2.36]); haircap(B,H,hl); o=H.out
    # side fringe + long loose ponytail
    hairlock(B,H,[o(-.35,.45,.018),o(.0,.80,.024),o(.42,1.10,.021),o(.85,1.45,.017),o(1.10,1.85,.012)],.062,.022,idx=1)
    hairlock(B,H,[o(-.45,.45,.018),o(-.55,.85,.022),o(-.90,1.25,.018),o(-1.18,1.75,.014),o(-1.25,2.05,.012)],.055,.020,idx=0)
    hairlock(B,H,[o(-.30,.50,.020),o(.18,.95,.024),o(.62,1.30,.018),o(.92,1.62,.010)],.040,.018,idx=2)
    for sg in(1,-1):
        for i,(a,b) in enumerate(((1.4,1.9),(1.9,2.4),(2.45,2.8))): hairlock(B,H,[o(sg*a*.75,.45,.016),o(sg*a,1.0,.021),o(sg*b,1.5,.018),o(sg*(b+.3),1.85,.018),o(sg*3.05,2.0,.018)],.060,.018,idx=i)
    n0=H.out(np.pi,1.98,.020); wb=lambda p:(lambda u: one('Head')*(1-u)+one('Chest')*u)(float(np.clip((n0[2]-.05-p[2])/.20,0,1))); tube(B,[n0+np.array((0,-.01,0)),n0+np.array((0,.016,-.006))],[.026,.028],'Scarf',[one('Head')]*2,n=8,flat=1)
    for i,(dx,l,w) in enumerate(((0,.42,.075),(-.030,.36,.06),(.030,.38,.06),(-.012,.33,.055),(.014,.40,.055))):
        p=[n0+np.array((dx*.3,.012,0)),n0+np.array((dx*.9,.058+.010*(i%3),-.045)),n0+np.array((dx*1.4,.066+.012*(i%3),-.45*l)),n0+np.array((dx*1.3,.052+.01*(i%2),-.8*l)),n0+np.array((dx*.8+.01,.050,-l))]; hairlock(B,H,p,w,.036,W=wb,idx=i,side=(1,0,.0),k=8,prof=(.45,.9,1.05,.7,.08))
    scarf(B,S,(0,-.046,0),1.358,r=.075); T=part(); hat(T,H,tilt=-.34,z=.056,brim=.195,droop=.0,curl=.045,crown=.112)
    B['keys']=blinkmesh(B); return dict(Maya=B,Hat=T),finish(None,J,hc,hk)[1],S
def skirtw(q,s):  # one smooth weight for skirt and apron, so the layers move together
    lo=one('Hips')*(.13+.87*float(smf(.68*s,1.0*s,q[2]))); r=1-lo.sum(); u=float(smf(-.17*s,.17*s,q[0])); return lo+r*(u*one('UpperLeg.L')+(1-u)*one('UpperLeg.R'))
def vera():
    s=.875
    def fn(key,V,F,M,W):
        c=fcz(V,F); x=abs(V[:,0])
        if key=='Body':
            M=['Dress' if (m=='Skin' and .15*s<abs(q[0])<.40*s) else m for m,q in zip(M,c)]; arm=smf(.12*s,.22*s,x)*(1-smf(.40*s,.42*s,x)); tor=(1-smf(.13*s,.24*s,x)); V=inflate(V,F,arm,.018); V=inflate(V,F,smf(.42*s,.46*s,x)*(1-smf(.58*s,.62*s,x)),.006); V=inflate(V,F,tor*(V[:,2]<1.46*s),.030); V=hands(V,F,s,.10)
        if key=='Legs': 
            sk=np.array([False]*len(V)); sk[np.unique(sum([list(f) for f,m in zip(F,M) if m=='Dress'],[]))]=True; V=inflate(V,F,sk,.026); V[:,2]=np.where(sk&(V[:,2]<.95*s),.95*s-(.95*s-V[:,2])*1.42,V[:,2]); W=np.array(W); W[sk]=[(lambda k:skirtw(q,s)*k+w*(1-k))(float(1-smf(.93*s,1.03*s,q[2]))) for q,w in zip(V[sk],W[sk])]
        return V,F,M,W
    cfg=dict(s=s,top=1.60,hk=1.10,head=dict(jaw=.24,cheek=1.5,wide=1.05,nose=1.05),nr=.056,face=dict(eye='Eye',es=.96,brow=1.0,old=1,smile=1.15),src=[('women/Casual',['Body'],{'White':'Dress','_fn':fn}),('women/Formal',['Legs'],{'LimeGreen':'Dress','_fn':fn}),('women/Worker',['Feet'],{'Black':'Boots','_fn':fn})])
    B,J,S,H,hc,hk=people_body(cfg); armring(B,S,.40*s,'Dress',r=.011,flat=1.7,off=.004,z=(-.066*s,1.443*s),rad=.12); collar(B,(0,-.045,0),1.455*s,.062,'Apron')
    # apron: conforming sheet front, bib + skirt
    ys=[];G=[];W=[]
    zs=np.linspace(1.33*s,.575*s,12); n=11; lastr=[.14]*n
    for i,z in enumerate(zs):
        w=np.interp(z/s,[.47,.95,1.07,1.12,1.33],[.85,1.05,.95,.62,.50])
        for j in range(n):
            a=np.linspace(-1,1,n)[j]*w; o_=np.array((0,-.055*s,z)); d=np.array((np.sin(a),-np.cos(a),0)); h=S.ray(o_+d*.6,-d) or (o_+d*lastr[j],0,0); lastr[j]=np.linalg.norm(h[0]-o_); q=h[0]+d*((.016 if z>1.0*s else .032) if 0<j<n-1 and 0<i<11 else (.003 if z>1.0*s else .014)); G.append(q); W.append((lambda k:skirtw(h[0],s)*k+S.weights(h[0])*(1-k))(float(1-smf(.93*s,1.03*s,z))))
    sheet(B,np.array(G).reshape(12,n,3)[:, ::-1],'Apron',np.array(W).reshape(12,n,-1)[:, ::-1])
    ring(B,S,None,.4,'Apron',lambda p:S.weights(p),r=.009,flat=2.4,n=24,off=.004,c=(0,-.055*s,1.075*s))
    bk=S.ray((0,.6,1.075*s),(0,-1,0))[0]; w=S.weights(bk)
    for sg in(1,-1): lock(B,[bk+np.array((0,.012,0)),bk+np.array((sg*.05,.03,.03)),bk+np.array((sg*.085,.022,-.005)),bk+np.array((sg*.04,.02,-.012)),bk+np.array((0,.012,0))],[.02,.045,.05,.04,.02],[.012]*5,[(0,.2,1)]*5,'Apron',[w]*5); lock(B,[bk+np.array((0,.014,0)),bk+np.array((sg*.03,.034,-.07)),bk+np.array((sg*.045,.045,-.17))],[.02,.04,.03],[.008]*3,[(1,0,0)]*3,'Apron',[w]*3)
    # hair, bun, headscarf
    hl=lambda p: np.interp(abs(p),[0,.5,.95,1.25,1.6,2.1,np.pi],[.90,.95,1.15,1.50,1.80,2.15,2.36]); haircap(B,H,hl); o=H.out
    for sg in(1,-1): hairlock(B,H,[o(sg*.05,.55,.016),o(sg*.45,.95,.021),o(sg*.95,1.30,.017),o(sg*1.35,1.62,.012)],.050,.020,idx=1); hairlock(B,H,[o(sg*1.0,1.2,.014),o(sg*1.14,1.6,.014),o(sg*1.16,1.95,.012)],.022,.014,idx=2)
    K=[(0,.44)]; K=part()
    hs=lambda p: np.interp(abs(p),[0,.5,1.0,1.4,1.8,2.3,np.pi],[.62,.70,1.02,1.45,1.85,2.2,2.45]); haircap(B,H,hs,off=.021,mat='Scarf',rows=8,puff=lambda ph,t:.030*np.exp(-((abs(ph)-np.pi)/.7)**2-((t-1.6)/.45)**2))
    n0=o(np.pi,2.40,.020); tube(B,[n0+np.array((-.018,0,0)),n0+np.array((0,.012,0)),n0+np.array((.018,0,0))],[.011,.019,.011],'Scarf',[one('Head')]*3,n=6)
    for sg in(1,-1): lock(B,[n0,n0+np.array((sg*.03,.03,-.04)),n0+np.array((sg*.05,.045,-.10))],[.018,.045,.02],[.012,.010,.005],[(1,0,0)]*3,'Scarf',[one('Head')*.8+one('Chest')*.2]*3)
    B['keys']=blinkmesh(B); return dict(Vera=B),finish(None,J,hc,hk)[1],S
def arkhip():
    s=.905
    def fn(key,V,F,M,W):
        x=abs(V[:,0]); c=fcz(V,F)
        if key=='Body':
            M=['Shirt' if (m=='Skin' and .15*s<abs(q[0])<.54*s) else m for m,q in zip(M,c)]; V=inflate(V,F,smf(.14*s,.22*s,x)*(1-smf(.53*s,.55*s,x)),.012); V=inflate(V,F,(1-smf(.15*s,.22*s,x))*(V[:,2]<1.44*s),.012); b=np.exp(-((V[:,2]-1.10*s)/(.12*s))**2)*(x<.2*s)*(V[:,1]<-.05); V[:,1]-=.030*b; V=hands(V,F,s,.06,x0=.57,z=1.432,y=-.086)
        if key=='Legs': V=inflate(V,F,np.ones(len(V)),.006)
        return V,F,M,W
    cfg=dict(s=s,top=1.70,hk=1.10,hy=-.060,head=dict(jaw=.22,cheek=1.0,nose=1.6,wide=1.02),nr=.062,face=dict(eye='EyeB',es=.84,brow=2.0,old=1.8,smile=.8,browz=-.004),src=[('men/Worker',['Body'],{'Worker_Yellow':'Vest','Worker_Vest':'Vest','LightBrown':'Shirt','_fn':fn}),('men/Worker',['Legs'],{'Brown2':'Pants','Brown':'Pants','_fn':fn}),('men/Worker',['Feet'],{'Black':'Boots','Grey':'BootsTrim','_fn':fn})])
    B,J,S,H,hc,hk=people_body(cfg); armring(B,S,.535*s,'Shirt',r=.0095,flat=1.9,off=.004,z=(-.080*s,1.432*s),rad=.12); collar(B,(0,-.045,0),1.452*s,.070,'Shirt'); o=H.out
    hl=lambda p: np.interp(abs(p),[0,.5,.95,1.25,1.6,2.1,np.pi],[.70,.80,1.0,1.42,1.80,2.12,2.30]); haircap(B,H,hl,off=.012)
    # beard: layered chunky locks following the jaw
    f=lambda x,z,q:H.at(x,z,q)[0]; k=H.k; C=H.c
    pa=lambda x:(1.38*x,np.pi/2+np.arctan2(.100-.085*abs(x)**1.8,.082))
    for lay,(n,L,off,w,up) in enumerate(((13,.060,.010,.044,.0),(11,.088,.018,.046,.03),(8,.112,.026,.050,.06),(5,.125,.032,.050,.10))):
        for j in range(n):
            x=np.linspace(-1,1,n)[j]*(1-.09*lay); ph,th=pa(x); p0=o(ph,th-.06+up,.002); p1=o(ph*.97,th+.16+up,off); l=L*(.35+.65*np.cos(x*1.45)**1.2)*k; tip=p1+np.array((-np.sin(ph)*.030,.010+.012*np.cos(ph),-l)); hairlock(B,H,[p0,p1,(p1+tip)/2+np.array((np.sin(ph)*.006,-.010*np.cos(ph),0)),tip],w,.026,idx=j+lay,k=6,mat='Beard',prof=(.8,1.1,1.05,.75,.12))
    for sg in(1,-1): hairlock(B,H,[f(sg*.002,-.058,.008),f(sg*.020,-.061,.014),f(sg*.040,-.074,.013),f(sg*.054,-.090,.010)],.020,.016,idx=0,k=6,mat='Beard',prof=(.7,1.1,1,.6,.1))
    T=part(); cap(T,H); B['mat']=['Beard' if m in('Hair','Brow') else m for m in B['mat']]
    B['keys']=blinkmesh(B); return dict(Arkhip=B,Hat=T),finish(None,J,hc,hk)[1],S
def leva():
    s=.655
    def fn(key,V,F,M,W):
        x=abs(V[:,0]); c=fcz(V,F)
        if key=='Body':
            V=inflate(V,F,np.ones(len(V))*(x<.55*s),.003); V[:,0]*=1.0; V=hands(V,F,s,.22,x0=.57,z=1.432,y=-.086)
            M=['Skin' if (m=='Brown' and abs(q[0])>.5*s) else m for m,q in zip(M,c)]; M=['Shirt' if m=='Brown' else m for m in M]
        if key=='Pants': V=inflate(V,F,np.ones(len(V)),.008)
        if key=='Feet': V=inflate(V,F,np.ones(len(V)),.008); V[:,2]-=V[:,2].min()
        return V,F,M,W
    cfg=dict(s=s,top=1.245,hk=1.02,hy=-.040,head=dict(jaw=.26,cheek=1.5,nose=.75,wide=1.04,chin=.95),nr=.052,face=dict(eye='EyeB',es=1.22,brow=.9,smile=1.2,ez=-.014),src=[('men/Farmer',['Body'],{'LightBlue':'Pants','Beige':'Cuff','_fn':fn}),('men/Farmer',['Pants'],{'LightBlue':'Pants','_fn':fn}),('men/Farmer',['Feet'],{'Brown':'Boots','Brown2':'BootsTrim','_fn':fn})])
    B,J,S,H,hc,hk=people_body(cfg); o=H.out; collar(B,(0,-.032,0),1.452*s,.055,'Shirt')
    hl=lambda p: np.interp(abs(p),[0,.5,.95,1.25,1.6,2.1,np.pi],[.74,.82,1.05,1.42,1.76,2.05,2.22]); haircap(B,H,hl,off=.018); rng=np.random.default_rng(4)
    # tousled hair: short chunky locks from the crown swirl
    for i in range(22):
        a=2*np.pi*i/22+.1; fr=abs((a+np.pi)%(2*np.pi)-np.pi); a=(a+np.pi)%(2*np.pi)-np.pi; e=float(hl(a)); tw=.35*np.sin(i*1.7)+.18; p=[o(a-.25,.06,.014),o(a-.05,.55*e,.032),o(a+tw*.4,.88*e,.028),o(a+tw*.8,1.12*e+.05*(i%3),.012+.010*(i%2))]; hairlock(B,H,p,.052,.026,idx=i,k=6,prof=(.5,1.05,1,.7,.08))
    for i in range(0): hairlock(B,H,[o(.3*i-.3,.12,.022),o(.3*i-.2,.25,.045),o(.35*i,.42,.052-.01*i)],.030,.016,idx=i,k=5)
    B['keys']=blinkmesh(B); return dict(Leva=B),finish(None,J,hc,hk)[1],S
CHAR=dict(heroine={},maya=dict(Hair='#2e2326',Shirt='#c23a2e',Hat='#5a3a28',HatBand='#d8b060',Scarf='#f0dcb4',Pants='#4a4640',Brow='#2a1c1c',Eye='#4a5a30',Boots='#3c2a22',BootsTrim='#54392c',Skin='#e9b48a'),
 vera=dict(Hair='#a89a90',Dress='#7c8f6a',Scarf='#d07a4a',Brow='#7a6a60',Eye='#5a4630',Boots='#6a4430',Skin='#f0c4a2'),arkhip=dict(Beard='#efe9dd',Shirt='#d8cbb0',Vest='#5d6b52',Pants='#5a4a3c',Boots='#3a2a20',BootsTrim='#50382a',EyeB='#4a6a86',Skin='#e2ac86',Cap='#6a5a48'),
 leva=dict(Hair='#e8bd62',Shirt='#d88a3c',Cuff='#f0dcb4',Pants='#4a6888',EyeB='#4a7a96',Brow='#b98a48',Boots='#6a4428',BootsTrim='#84583a',Skin='#f6cba8'))
COL['EyeB']='#4a6a86'; COL['Cuff']='#f0dcb4'

# ---------- жители долины у озера: те же приёмы, другие лица ----------
import inspect as _i
def _var(f,name,*subs):
    t=_i.getsource(f).replace('def %s('%f.__name__,'def %s('%name)
    for a,b in subs:
        assert a in t,(name,a[:50]); t=t.replace(a,b)
    exec(t,globals())
def beanie(P,H,mat='Cap',trim='HatBand'):
    f=lambda p: np.interp(abs(p),[0,.6,1.2,1.8,2.4,np.pi],[.72,.78,1.02,1.30,1.55,1.66])
    haircap(P,H,f,off=.024,mat=mat,rows=8,puff=lambda ph,t:.018*np.exp(-(t/.5)**2)); n=26; pts=[H.out(a,f(a)-.05,.030) for a in np.linspace(-np.pi,np.pi,n,endpoint=False)]
    tube(P,pts,.0185,trim,[one('Head')]*n,n=7,flat=1.5,side=[(0,0,1)]*n,closed=True); top=H.out(0,.02,.040); tube(P,[top+np.array((0,0,-.016)),top+np.array((0,0,-.002)),top+np.array((0,0,.018)),top+np.array((0,0,.034))],[.016,.032,.032,.014],trim,[one('Head')]*4,n=9,flat=1)
def souwester(P,H,mat='Hat',trim='HatBand'):
    """рыбацкая зюйдвестка: круглый купол, спереди короткий козырёк, сзади длинный, отогнут вниз"""
    f=lambda p: np.interp(abs(p),[0,.6,1.2,1.8,2.4,np.pi],[.86,.92,1.12,1.36,1.58,1.68])
    haircap(P,H,f,off=.026,mat=mat,rows=8,puff=lambda ph,t:.020*np.exp(-(t/.6)**2)); n=30; k=H.k; G=[]
    an=np.linspace(-np.pi,np.pi,n)
    for u in (0,.35,.72,1.0):
        r=[]
        for a in an:
            b=(1-np.cos(a))/2; p0=H.out(a,f(a)-.06,.030); d=np.array((np.sin(a),-np.cos(a),0)); w=(.052+.075*b**1.3)*k; r.append(p0+d*w*u+np.array((0,0,-1))*((.004+.055*b)*u**1.4+.010*(1-b)*u)*k)
        G.append(r)
    G=np.array(G); W=np.array([one('Head')]*(4*n)).reshape(4,n,-1); sheet(P,G,mat,W); sheet(P,G-np.array((0,0,.008*k)),mat,W,flip=True)
    tube(P,[q for q in G[3][:-1]-np.array((0,0,.004*k))],.0075,mat,[one('Head')]*(n-1),n=6,flat=1.2,side=[(0,0,1)]*(n-1),closed=True)
    pts=[H.out(a,f(a)-.10,.031) for a in np.linspace(-np.pi,np.pi,26,endpoint=False)]; tube(P,pts,.0085,trim,[one('Head')]*26,n=6,flat=1.8,side=[(0,0,1)]*26,closed=True)
def coat(B,S,s,mat='Vest',top=1.03,bot=.66,flare=.050,open_=.10):
    """полы плаща: от пояса вниз, спереди разрез"""
    n=26; an=np.linspace(-np.pi+open_,np.pi-open_,n); zs=np.linspace(top*s,bot*s,7); G=[]; W=[]; last=[.15]*n
    for i,z in enumerate(zs):
        t=i/6
        for j,a in enumerate(an):
            d=np.array((np.sin(a+np.pi),-np.cos(a+np.pi)*-1*-1,0)); o_=np.array((0,-.050*s,z)); h=S.ray(o_+d*.6,-d); r=np.linalg.norm(h[0]-o_) if h else last[j]; r=max(r,last[j]*.985) if i else r; last[j]=r
            q=o_+d*(r+.012+flare*t*(.75+.25*np.cos(5*a))); G.append(q); w0=S.weights(h[0]) if h else skirtw(q,s); k=float(1-smf(.93*s,1.03*s,z)); W.append(skirtw(q,s)*k+w0*(1-k))
    G=np.array(G).reshape(7,n,3); W=np.array(W).reshape(7,n,-1); sheet(B,G,mat,W); sheet(B,G-np.array((0,0,0))+0*G,mat,W,flip=True)
_var(arkhip,'tihon',('s=.905','s=.885'),('top=1.70','top=1.655'),("V[:,1]-=.030*b","V[:,1]-=.088*b; V[:,0]*=1+.13*b"),("nose=1.6","nose=1.9"),("es=.84","es=.88"),("jaw=.22,cheek=1.0","jaw=.34,cheek=1.75"),("wide=1.02","wide=1.10"),("brow=2.0,old=1.8,smile=.8","brow=2.4,old=1.5,smile=1.3"),("(13,.060,.010,.044,.0),(11,.088,.018,.046,.03),(8,.112,.026,.050,.06),(5,.125,.032,.050,.10)",""),
 ("[f(sg*.002,-.058,.008),f(sg*.020,-.061,.014),f(sg*.040,-.074,.013),f(sg*.054,-.090,.010)],.020,.016","[f(sg*.001,-.053,.010),f(sg*.022,-.056,.024),f(sg*.046,-.074,.024),f(sg*.052,-.092,.024)+np.array((sg*.016,0,-.020))],.036,.030"),
 ("collar(B,(0,-.045,0),1.452*s,.070,'Shirt')","collar(B,(0,-.045,0),1.452*s,.074,'Scarf'); collar(B,(0,-.045,0),1.470*s,.070,'Scarf'); coat(B,S,s)"),("cap(T,H)","souwester(T,H)"),("dict(Arkhip=","dict(Tihon="))
_var(arkhip,'gordey',('s=.905','s=.975'),("collar(B,(0,-.045,0),1.452*s,.070,'Shirt')","collar(B,(0,-.045,0),1.452*s,.070,'Shirt'); coat(B,S,s,bot=.80,flare=.026,open_=.34); ring(B,S,None,.4,'BootsTrim',lambda p:S.weights(p),r=.012,flat=2.2,n=26,off=.016,c=(0,-.050*s,1.060*s))"),('top=1.70','top=1.83'),("V[:,1]-=.030*b","V[:,1]-=.004*b"),("nose=1.6","nose=1.25"),("jaw=.22","jaw=.34"),("brow=2.0,old=1.8,smile=.8","brow=1.8,old=.5,smile=.9"),("(13,.060,.010,.044,.0),(11,.088,.018,.046,.03),(8,.112,.026,.050,.06),(5,.125,.032,.050,.10)","(13,.034,.009,.044,.0),(11,.040,.014,.046,.03)"),("cap(T,H)","hat(T,H,tilt=-.22,z=.060,brim=.165,droop=.012,curl=.012,crown=.105)"),("dict(Arkhip=","dict(Gordey="))
_v=_i.getsource(vera); _a=_v.index("    K=[(0,.44)]"); _b=_v.index("    B['keys']")
_var(vera,'marta',('*1.42','*1.98'),('np.linspace(1.33*s,.575*s,12)','np.linspace(1.070*s,.50*s,12)'),('s=.875','s=.865'),("es=.96,brow=1.0,old=1,smile=1.15","es=.94,brow=1.05,old=1.7,smile=1.1"),("jaw=.24,cheek=1.5,wide=1.05,nose=1.05","jaw=.32,cheek=1.15,wide=1.0,nose=1.15"),(_v[_a:_b],"""    for sg in(1,-1):
        for i,(a,b) in enumerate(((1.5,2.0),(2.0,2.5),(2.5,2.85))): hairlock(B,H,[o(sg*a*.75,.45,.016),o(sg*a,1.0,.021),o(sg*b,1.55,.018),o(sg*(b+.28),1.95,.018),o(sg*3.0,2.25,.016)],.060,.018,idx=i)
    nape=H.out(np.pi*.80,2.28,.014); wb=lambda p:(lambda u: one('Head')*(1-u)+one('Chest')*u)(float(np.clip((nape[2]-.02-p[2])/.14,0,1))); fy=lambda x,z:(lambda h:(h[0][1] if h else -.12))(S.ray((x,-.6,z),(0,1,0)))
    path=[nape+np.array((0,-.01,.02)),nape+np.array((.022,-.012,-.050)),np.array((.112,-.040,nape[2]-.095)),np.array((.122,-.085,nape[2]-.120))]+[np.array((x,fy(x,z)-.040,z)) for x,z in((.118,nape[2]-.165),(.108,nape[2]-.255),(.100,nape[2]-.335),(.094,nape[2]-.41))]
    braid(B,path,.066,W=wb); scarf(B,S,(0,-.046,0),1.300,r=.092,mat='Scarf')
"""),("dict(Vera=","dict(Marta="))
def asya():
    B,J,S,H,hc,hk=heroine_like(dict(s=.80,top=1.50,hk=1.08,head=dict(jaw=.28,cheek=1.45,nose=.8),face=dict(eye='Eye',es=1.18,brow=.9,smile=1.2)))
    hl=lambda p: np.interp(abs(p),[0,.5,.95,1.25,1.6,2.1,np.pi],[.80,.88,1.10,1.50,1.92,2.20,2.36]); haircap(B,H,hl); o=H.out
    for i,x in enumerate((-.62,-.36,-.12,.14,.38,.64)): hairlock(B,H,[o(x*.5,.40,.018),o(x*.8,.72,.026),o(x,1.02,.022),o(x*1.05,1.22+.03*(i%2),.012)],.048,.020,idx=i)
    for sg in(1,-1):
        hairlock(B,H,[o(sg*.35,.40,.018),o(sg*.95,.80,.022),o(sg*1.32,1.30,.018),o(sg*1.6,1.85,.016)],.058,.020,idx=1)
        for i,(a,b) in enumerate(((1.7,1.95),(2.2,2.1),(2.75,2.3))): hairlock(B,H,[o(sg*a*.8,.45,.016),o(sg*a,1.0,.021),o(sg*b,1.6,.018),o(sg*2.05,2.0,.018)],.058,.018,idx=i)
        n0=H.out(sg*2.0,2.12,.012); wb=lambda p,n0=n0:(lambda u: one('Head')*(1-u)+one('Chest')*u)(float(np.clip((n0[2]-.03-p[2])/.15,0,1))); fy=lambda x,z:(lambda h:(h[0][1] if h else -.10))(S.ray((x,-.6,z),(0,1,0)))
        path=[n0+np.array((0,0,.02)),n0+np.array((sg*.022,-.004,-.05)),np.array((sg*.102,-.052,n0[2]-.105))]+[np.array((sg*x,fy(sg*x,z)-.038,z)) for x,z in((.092,n0[2]-.17),(.080,n0[2]-.235),(.072,n0[2]-.29))]
        braid(B,path,.050,W=wb)
    scarf(B,S,(0,-.041,0),1.192,r=.069); T=part(); hat(T,H,tilt=-.40,z=.056,brim=.185,droop=-.006,curl=.02); B['keys']=blinkmesh(B); return dict(Asya=B,Hat=T),finish(None,J,hc,hk)[1],S
CHAR.update(tihon=dict(Beard='#efe9dc',Shirt='#e0a83a',Vest='#e0a83a',Scarf='#38567a',Pants='#3f5266',Boots='#5c6b4a',BootsTrim='#78885c',EyeB='#4f8296',Skin='#d9936c',Hat='#e6b045',HatBand='#8a5a2c'),
 gordey=dict(Beard='#5a3c28',Shirt='#d9c08c',Vest='#8a4f2e',Pants='#4a4238',Boots='#3a2a20',BootsTrim='#584030',EyeB='#6a5230',Skin='#e0a880',Hat='#5c6a48',HatBand='#d8a24a',Cap='#5c6a48'),
 marta=dict(Hair='#d9d3ca',Dress='#4a7484',Apron='#b9603f',Scarf='#e2b45c',Brow='#a59a90',Eye='#5d7050',Boots='#5a4234',Skin='#e6b28e'),
 asya=dict(Hair='#d9a551',Shirt='#f3e6c6',Pants='#7f8f5a',Scarf='#5f93a0',Hat='#e6c274',HatBand='#5f93a0',Brow='#a5743a',Eye='#4d7a5a',Boots='#8a5a34',BootsTrim='#a87648',Skin='#f4c9a4'))
