# гривы «Шарики» и пять уздечек. exec после horse2 (берёт его имена)
from htack import FACE
def _side(p,s,off): r=S.ray(np.array(p)+np.array((s*.5,0,0)),(-s,0,0)); return r[0]+nz(r[1])*off
def _on(p,off): q,n,_,_=S.near(p); return q+nz(n)*off
def _ring(c,n,off,k=20):
    n=nz(np.array(n,float)); e1=np.array((1.,0,0)); e2=nz(np.cross(n,e1)); out=[]
    for a in np.linspace(0,360,k,endpoint=False):
        d=e1*np.cos(np.radians(a))+e2*np.sin(np.radians(a)); q,nn,_=S.ray(np.array(c)+d*.45,-d); out.append(q+nz(nn)*off)
    return np.array(out),n
def _paths(off=.008,n=14):
    """ход ремней: нос, щёки, горло, лоб"""
    P={}; P['nose'],P['nax']=_ring(FACE['nose'],FACE['axis'],off)
    for s in(1,-1):
        bit=_side(FACE['bit'],s,.012); ck=[_side(p,s,.007) for p in FACE['cheek']]; pts=curve([bit]+ck+[FACE['ear']*np.array((s,1,1)),FACE['poll']],n); P['cheek',s]=np.array([pts[0]]+[_on(p,off) for p in pts[1:]]); P['bit',s]=bit
        P['throat',s]=np.array([_on(p,off) for p in curve([np.array(p)*np.array((s,1,1)) for p in FACE['throat']],10)])
    bb=FACE['brow']; P['brow']=np.array([_on(np.array((bb[0]*a,bb[1],bb[2]))+np.array((0,-.12*(1-a*a)**.5,.10*(1-a*a)**.5)),off) for a in np.linspace(-1,1,13)]); return P
def _tw(p): return S.weights(p)*.5+hw*.5
def _strap(L,pts,r,flat,side,mat='Leather',W=None,closed=False,n=4): k=len(pts); tube(L,pts,r,mat,W or [hw]*k,n=n,flat=flat,side=[side]*k if np.ndim(side)==1 else side,closed=closed)
def _rope(L,pts,r,mat='Leather',W=None,closed=False,pitch=.030):
    """витая верёвка: три пряди вокруг оси"""
    pts=np.asarray(pts,float); q=np.r_[pts,[pts[0]]] if closed else pts; ln=np.linalg.norm(np.diff(q,axis=0),axis=1).sum(); k=max(int(ln/pitch*3),8); c=curve(q,k+1); c=c[:-1] if closed else c; k=len(c); turns=round(ln/pitch/2) if closed else ln/pitch/2
    for j in range(2):
        G=[];Ws=[]
        for i in range(k):
            a,b=(c[(i-1)%k],c[(i+1)%k]) if closed else (c[max(i-1,0)],c[min(i+1,k-1)]); t=nz(b-a); n=onS_n0(c[i]); n=nz(n-t*np.dot(n,t)); x=np.cross(t,n); an=2*np.pi*turns*i/k+np.pi*j; G.append(c[i]+(n*np.sin(an)+x*np.cos(an))*r*.55); Ws.append(hw if W is None else W(c[i]))
        tube(L,G,r*.72,mat,Ws,n=5,closed=closed)
def _ringm(L,c,s,R=.026,r=.0055,mat='Metal'): a=np.linspace(0,2*np.pi,11)[:-1]; tube(L,[c+np.array((s*.004,np.cos(q)*R,np.sin(q)*R)) for q in a],r,mat,[hw]*10,n=4,closed=True)
def _reins(L,bitp,kind,mat='Leather'):
    for s in(1,-1):
        way=[bitp[s]+np.array((0,.026,0))]+[np.array(p)*np.array((s,1,1)) for p in FACE['rein']]; pts=curve(way,18); P2=[pts[0]]
        for i,p in enumerate(pts[1:]): q,n,_,d=S.near(p); n=nz(n); h=np.dot(p-q,n); P2.append(q+n*max(h,.05 if s<0 and i>4 else .014))
        yy=FACE['rein'][-1][1]; P2[-1]=S.near((0,yy,1.75))[0]+np.array((0,0,.052)); P2[-2]=S.near((s*.05,yy-.01,1.75))[0]+np.array((s*.012,0,.046)); Wr=[hw*(1-smf(.05,.35,i/17))+S.weights(p)*smf(.05,.35,i/17) for i,p in enumerate(P2)]
        if kind=='flat': tube(L,P2,.0055,mat,Wr,n=4,flat=1.7,side=[(0,0,1)]*18)
        else:
            tube(L,P2,.0062,mat,Wr,n=5)
            for i in range(3,17,2): c=P2[i]; t=nz(P2[i+1]-P2[i-1]) if i<17 else nz(P2[i]-P2[i-1]); tube(L,[c-t*.006,c+t*.006],.0088,'Accent',[Wr[i]]*2,n=6)
def daisy(L,p,n,R,w,petal='Petal',mid='Leaf',k=7,ph=0.):
    n=nz(n); a=nz(np.cross(n,(0,1,.3))); b=np.cross(n,a)
    for i in range(k):
        g=ph+i*2*np.pi/k; d=a*np.cos(g)+b*np.sin(g); e=np.cross(n,d); h=.42*np.sin(np.pi/k)*2.3; V=[p+d*R*.20+n*.004,p+d*R*.62+e*R*h*.62+n*.010,p+d*R*1.02+n*.005,p+d*R*.62-e*R*h*.62+n*.010,p+d*R*.55-n*.002]; add(L,V,[(0,3,2,1),(4,1,2,3),(4,0,1),(4,3,0)],petal,[w]*5)
    sphere(L,p+n*.010,R*.30,mid,w,7,4,(1,1,1))
def tassel(L,p,ln,r,w,mat='Accent',down=(0,0,-1.),bead='Metal',back=(0,1.,0)):
    d=nz(np.array(down,float)); sphere(L,p+d*r*.6,r*.80,bead,w,7,4); tube(L,[p+d*r*1.2,p+d*r*1.7,p+d*(r*1.7+ln*.35),p+d*(r*1.7+ln)],[r*.55,r*.95,r*1.05,r*1.35],mat,[w]*4,n=8); tube(L,[p+d*r*1.75,p+d*r*2.15],[r*1.10,r*1.10],'Trim',[w]*2,n=8)
def bridle_rope():
    """верёвочный недоуздок, без повода"""
    L=part(); Q=_paths(.011); _rope(L,Q['nose'],.0085,closed=True)
    for s in(1,-1):
        c=Q['cheek',s]; _rope(L,c[4:],.0080); _rope(L,Q['throat',s],.0070,W=lambda p:_tw(p)*.6+hw*.4); q=np.argmin(np.linalg.norm(Q['nose']-c[4],axis=1)); k=(Q['nose'][q]+c[4])/2; sphere(L,k,.0165,'Leather',hw,8,5); _rope(L,[Q['nose'][q],c[4]],.0080)
    k=Q['nose'][np.argmin(Q['nose'][:,2])]; sphere(L,k-np.array((0,0,.006)),.016,'Leather',hw,8,5); _rope(L,[k-np.array((0,0,.012)),k+np.array((.006,.012,-.045)),k+np.array((.004,.020,-.080))],.0085); sphere(L,k+np.array((.004,.021,-.085)),.0135,'Accent',hw,8,5); return L
def _leather(L,Q,brow=True,r=.0055,mat='Leather'):
    _strap(L,Q['nose'],r,2.1,Q['nax'],mat,closed=True)
    for s in(1,-1):
        _strap(L,Q['cheek',s],r,2.0,(0,.8,-.6),mat); _ringm(L,Q['bit',s],s); t=Q['throat',s]; _strap(L,t,r*.85,1.6,(0,1,.2),mat,W=[hw]*2+[_tw(p) for p in t[2:]])
        b=Q['cheek',s][6]; n=onS_n0(b); a=np.linspace(0,2*np.pi,9)[:-1]+.4; x=nz(np.cross(n,(0,.6,.8))); y=np.cross(n,x); tube(L,[b+n*.006+x*np.cos(q)*.0125+y*np.sin(q)*.0145 for q in a],.0032,'Metal',[hw]*8,n=4,closed=True)
    if brow: _strap(L,Q['brow'],r,1.8,(0,.6,-.8),mat)
def bridle_simple(): L=part(); Q=_paths(); _leather(L,Q); _reins(L,{s:Q['bit',s] for s in(1,-1)},'flat'); return L
def bridle_field():
    """полевая: плетёный налобник и ромашка"""
    L=part(); Q=_paths(); _leather(L,Q,brow=False); b=curve(_paths(.013)['brow'],25)
    for j in range(3):                     # косичка в три пряди
        G=[]
        for i,p in enumerate(b): t=nz(b[min(i+1,24)]-b[max(i-1,0)]); n=onS_n0(p); n=nz(n-t*np.dot(n,t)); x=np.cross(t,n); a=i*.85+j*2*np.pi/3; G.append(p+x*np.sin(a)*.0115+n*np.sin(2*a)*.0045)
        tube(L,G,.0072,['Leather','Accent','Leather'][j],[hw]*25,n=5)
    nb_=[]; no=_ring(FACE['nose'],FACE['axis'],.012,k=30)[0]; ax=nz(np.array(FACE['axis']))
    for s in(1,-1):
        p=b[2 if s<0 else 22]; daisy(L,p+onS_n0(p)*.010,onS_n0(p),.036,hw,k=8,ph=.3*s); q=b[4 if s<0 else 20]; daisy(L,q+onS_n0(q)*.010+np.array((0,0,-.004)),onS_n0(q),.021,hw,'Accent',k=6)
        for g in(-.5,.6): n=onS_n0(p); d=nz(np.array((0,.35*g,-1.))); d=nz(d-n*np.dot(d,n)); e=np.cross(n,d); V=[p+d*.022+n*.006,p+d*.045+e*.012+n*.010,p+d*.066+n*.005,p+d*.045-e*.012+n*.010]; add(L,V+[v-n*.0015 for v in V],[(0,1,2,3),(7,6,5,4)],'LeafGreen',[hw]*8)
    _reins(L,{s:Q['bit',s] for s in(1,-1)},'flat'); return L
def bridle_dress():
    """нарядная: бусины по налобнику и кисточки"""
    L=part(); Q=_paths(); _leather(L,Q,mat='Leather'); b=curve(_paths(.0165)['brow'],19); t=Q['nose']
    for i,p in enumerate(b): sphere(L,p,.0105 if i%3 else .0135,'Accent' if i%3 else 'Metal',hw,8,5)
    c=b[9]; n=onS_n0(c); f=nz(np.array((0,-.62,-.78))); d=nz(f-n*np.dot(f,n)); e=np.cross(n,d); V=[c+n*.004-d*.004]+[c+n*z+d*u*.052+e*v*.026 for u,v,z in((.15,.9,.004),(.62,.62,.006),(1.,0,.004),(.62,-.62,.006),(.15,-.9,.004))]+[c+n*.016+d*.024]; add(L,V,[(6,0,1),(6,1,2),(6,2,3),(6,3,4),(6,4,5),(6,5,0),(1,0,5,4,3,2)],'Metal',[hw]*7); sphere(L,c+n*.012+d*.022,.0125,'Accent',hw,8,5)
    for s in(1,-1):
        p=b[1 if s<0 else 17]; n=onS_n0(p); tassel(L,p+n*.012+np.array((0,0,-.006)),.050,.0105,hw,down=(s*.10,-.12,-1.)); p=Q['cheek',s][3]; tassel(L,p+onS_n0(p)*.006,.034,.0085,hw,down=(s*.10,.10,-1.))
        for i in range(5,11): q=Q['cheek',s][i]; sphere(L,q+onS_n0(q)*.006,.0062,'Metal',hw,6,4)
    _reins(L,{s:Q['bit',s] for s in(1,-1)},'beads'); return L
def bridle_cap():
    """мягкая шапочка: ткань рисует шейдер cap по исходным координатам, здесь только оболочка головы и нижние ремни"""
    L=part(); V_=body['V']; We=np.asarray(W); names=rig.names; hd=sum(We[:,i] for i,b in enumerate(names) if b.startswith(('Head','Ear'))); F_=[f for f,m in zip(body['F'],body['mat']) if m=='Coat' and all(hd[i]>.02 and V_[i,1]<-.86 for i in f)]; u=np.unique(np.concatenate([list(f) for f in F_])); mp=-np.ones(len(V_),int); mp[u]=np.arange(len(u)); ear=sum(We[:,i] for i,b in enumerate(names) if b.startswith('Ear'))
    off=.0095-.0045*np.clip(ear[u]*1.5,0,1); add(L,V_[u]+N_[u]*off[:,None],[tuple(int(mp[i]) for i in f) for f in F_],'Cap',list(We[u]),[np.array((ear[i],0,0,1.)) for i in u]); R=[V_[i] for i in u]
    k=len(L['V']); Q=_paths(); _strap(L,Q['nose'],.0055,2.1,Q['nax'],closed=True)
    for s in(1,-1): _strap(L,Q['cheek',s][:11],.0055,2.0,(0,.8,-.6)); _ringm(L,Q['bit',s],s)
    _reins(L,{s:Q['bit',s] for s in(1,-1)},'flat'); L['R']=np.array(R+list(L['V'][k:])); return L
N_=body['N']
def mane_balls():
    """гладко зачёсанная шея и ряд пушистых шариков по гребню"""
    P=part(); crest(P,.030,.006)
    for sd in(1,-1):
        for j,t in enumerate(np.linspace(.13,.97,13)): p,s,Ws=neck_path(t,.060,.013,.0,sd,4); strand(P,p,.080,.020,s,Ws,tone=[.40,.58][j%2],prof=(.9,1,1,.8,.35))
    up0=nz(np.array((0,.55,.83)))
    def ball(c,up,r,w,ph):
        up=nz(up); x=nz(np.cross(up,(0,1,.2))); y=np.cross(up,x); tube(P,[c-up*r*1.10,c-up*r*.72],[r*.50,r*.62],'Ribbon',[w]*2,n=8)
        for ring,(m,a0,a1,rr,wd) in enumerate(((8,-1.15,.62,1.0,.80),(6,.05,1.15,.96,.72),(3,.85,1.56,.98,.80))):   # лепестки снизу вверх, как у пиона
            for j in range(m):
                g=ph+2*np.pi*(j+.5*(ring%2))/m; d=x*np.cos(g)+y*np.sin(g); e=np.cross(up,d); pts=[c+(d*np.cos(a)+up*np.sin(a))*r*rr*(1+.07*ring) for a in np.linspace(a0,a1,5)]
                global onS_n; o=onS_n; onS_n=lambda q:nz(q-c); strand(P,pts,r*wd,r*.34,e,[w]*5,tone=[.40,.60,.50][(j+ring)%3],prof=(.55,1.,1.1,1.,.62),shine=(.75,.22,.6),ao=.5); onS_n=o
        sphere(P,c,r*.86,'Hair',w,8,6,colr=[np.array((.5,.35,.35,1.))]*48)
    ts=np.linspace(.10,.93,6)
    for j,t in enumerate(ts): r=.050*(1-.14*abs(2*j/5-1)); c=crp(t); tan=nz(crp(min(t+.05,1))-crp(max(t-.05,0))); up=nz(up0-tan*np.dot(up0,tan)); ball(c+up*(r*1.20+.026),up,r,S.weights(c),j*.7)
    strand(P,face_path(-.030,-.05,.09,.016,5),.056,.026,np.array((1.,0,0)),[hw]*5,tone=.4); strand(P,face_path(.030,.05,.09,.016,5),.056,.026,np.array((1.,0,0)),[hw]*5,tone=.6)
    q=face_path(0,0,.12,.020,6)[3]; n=onS_n0(q); ball(q+n*.046,n,.040,hw,.3); tail(P); return P
