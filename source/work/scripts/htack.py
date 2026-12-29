from hhair import *
def tack(S,bi,nb,hairparts):
    ctr=lambda y:np.array((0,y,1.12))
    def hit(y,th,off):  # th deg from top, + = left(+x)
        a=np.radians(th); d=np.array((np.sin(a),0,np.cos(a))); r=S.ray(ctr(y)+d*1.0,-d); q,n,_=r; n2=nz(n*np.array((1,.4,1))); return q+n2*off
    # belly/legs safe: rays start 1m out, near the elbows the forearm could be hit -> keep y>-.36
    one=lambda b:np.eye(nb)[bi[b]]
    # --- blanket
    B=part(); y0,y1=-.40,.20; bw=.030
    e=.003; f_=[0,bw,bw+e,bw+.020,bw+.020+e,bw+.036,bw+.036+e]; ys=[y0-.004]+[y0+q for q in f_]+list(np.linspace(y0+.12,y1-.12,5))+[y1-q for q in f_[::-1]]+[y1+.004]
    ya={0:0,1:0,2:0,3:1,4:1,5:0}; cy=[1,1,1,0,0,1,1,0]+[0]*5+[0,1,1,0,0,1,1,1]
    tm=66; ts=[-tm-1,-tm,-tm+5,-tm+5.6,*np.linspace(-tm+14,tm-14,13),tm-5.6,tm-5,tm,tm+1]; ct=[1,1,1,0]+[0]*13+[0,1,1,1]
    G=[];C=[];WW=[]
    for i,y in enumerate(ys):
        for j,t in enumerate(ts):
            edge=i in(0,len(ys)-1) or j in(0,len(ts)-1); p=hit(np.clip(y,y0,y1),np.clip(t,-tm,tm),-.004 if edge else .017); G.append(p); C.append((max(cy[i],ct[j]),0,0,1.)); WW.append(S.weights(p))
    r,c=len(ys),len(ts); sheet(B,np.array(G).reshape(r,c,3),'Blanket',np.array(WW).reshape(r,c,-1),np.array(C).reshape(r,c,4))
    # --- saddle
    D=part(); LE='SaddleLeather'; TR='SaddleTrim'
    def patch(ys,ths,offf,mat,rnd=0):
        G=[];WW=[]
        for i,y in enumerate(ys):
            for j,t in enumerate(ths(y) if callable(ths) else ths):
                e=i in(0,len(ys)-1) or j in(0,len(ths(y) if callable(ths) else ths)-1); p=hit(y,t,offf(y,t)-(.016 if e else 0)); G.append(p); WW.append(S.weights(hit(y,t,0)))
        r=len(ys);c=len(G)//r; sheet(D,np.array(G).reshape(r,c,3),mat,np.array(WW).reshape(r,c,-1))
    sk0,sk1=-.345,.145
    def dbl(a): a=list(a); return [a[0]]+a+[a[-1]]
    def skirt_th(y):
        u=(y-sk0)/(sk1-sk0); m=44+9*np.sin(np.pi*np.clip(u,0,1))**.5; return dbl(np.linspace(-m,m,9))
    patch(dbl(np.linspace(sk0,sk1,6)),skirt_th,lambda y,t:.030,LE)
    # seat: heightfield
    prof=[(-.330,.040),(-.305,.105),(-.270,.120),(-.235,.090),(-.17,.062),(-.09,.055),(-.02,.064),(.04,.090),(.085,.128),(.105,.132),(.120,.105),(.130,.040)]
    widt=[(-.330,15),(-.30,22),(-.24,24),(-.15,30),(-.05,34),(.05,35),(.09,33),(.13,27)]
    ysv=[p[0] for p in prof]
    def sth(y): m=np.interp(y,*zip(*widt)); return list(m*np.array([-1.15,-1,-.8,-.5,-.2,.2,.5,.8,1,1.15]))
    def soff(y,t):
        m=np.interp(y,*zip(*widt)); h=np.interp(y,*zip(*prof)); x=min(abs(t)/m,1); f=np.interp(x,[0,.25,.5,.8,1,1.2],[1,.98,.92,.72,.35,0]); return .034+(h-.034)*f
    G=[];WW=[]
    for y in ysv:
        for t in sth(y): G.append(hit(y,t,soff(y,t))); WW.append(S.weights(hit(y,t*.5,0)))
    sheet(D,np.array(G).reshape(len(ysv),10,3),LE,np.array(WW).reshape(len(ysv),10,-1))
    # cantle roll & pommel roll (trim)
    for y,o in ((.098,.004),(-.285,.004)):
        th=np.linspace(-1,1,9)*np.interp(y,*zip(*widt))*1.02; pts=[hit(y,t,soff(y,t)+o) for t in th]; tube(D,pts,.012,TR,[S.weights(hit(y,0,0))*1.0 for t in th],n=5,side=[(0,1,0)]*9)
    # horn
    b=hit(-.292,0,.115); w=S.weights(hit(-.29,0,0)); pts=[b+np.array((0,-.004,-.02)),b+np.array((0,-.012,.035)),b+np.array((0,-.014,.045)),b+np.array((0,-.016,.058)),b+np.array((0,-.016,.066))]; tube(D,pts,[.017,.014,.027,.029,.016],TR,[w]*5,n=8,side=[(1,0,0)]*5)
    # girth
    th=np.linspace(48,312,19); pts=[hit(-.215,t if t<=180 else t-360,.007) for t in th]
    sd=[(0,1,0)]*19; W=[S.weights(p) for p in pts]
    lock(D,pts,[.075]*19,[.016]*19,sd,LE,W)
    # fenders + stirrups
    for s in(1,-1):
        ths=np.array([46,58,70,82]); fp=[hit(-.13,s*t,o) for t,o in zip(ths,[.040,.042,.044,.046])]; x=fp[-1][0]
        fp=fp+[np.array((x+s*.004,-.13,fp[-1][2]-.10)),np.array((x+s*.002,-.13,fp[-1][2]-.17))]; wt=S.weights(hit(-.13,s*70,0)); k=len(fp)
        lock(D,fp,[.13,.145,.14,.12,.075,.035],[.012]*k,[(0,1,0)]*k,LE,[S.weights(hit(-.13,s*46,0))]*2+[wt]*(k-2))
        top=fp[-1]; # stirrup: D ring in the plane facing forward (x-z), foot goes through along y
        a=np.radians(np.array([90,45,5,-35,-62,-118,-145,-185,-225])); pts=[top+np.array((np.cos(q)*.062,0,-.055+np.sin(q)*.068)) for q in a]
        tube(D,pts,.0095,TR,[wt]*len(pts),n=5,flat=2.0,side=[(0,1,0)]*len(pts),closed=True)
        foot=top+np.array((0,0,-.112))
        if s==1: stir=foot
    # --- bridle
    L=part(); hw=one('Head')
    ax0=np.array((0,-1.40,1.56)); 
    def loop(c,nrm,off,w,mat='Leather',a0=0,a1=360,k=14,close=True,ww=None):
        n=nz(nrm); e1=np.array((1.,0,0)); e2=np.cross(n,e1); pts=[];sd=[]
        for a in np.linspace(a0,a1,k,endpoint=not close):
            d=e1*np.cos(np.radians(a))+e2*np.sin(np.radians(a)); r=S.ray(np.array(c)+d*.5,-d); q,nn,_=r; pts.append(q+nz(nn)*off); sd.append(n)
        tube(L,pts,.0055,mat,[hw if ww is None else ww(p) for p in pts],n=4,flat=w/.011,side=sd,closed=close); return pts
    hax=nz(np.array((0,-.62,-.80)))   # poll -> nose direction
    return dict(Blanket=B,Saddle=D),loop,hax,stir,hit
def bridle(S,bi,nb,cr,face):
    """face: dict of head landmarks"""
    L=part(); hw=np.eye(nb)[bi['Head']]; hax=face['axis']; M='Leather'
    def ring(c,n,off,wd,k=16,a0=0,a1=360,close=True,bias=0):
        n=nz(n); e1=np.array((1.,0,0)); e2=nz(np.cross(n,e1)); pts=[]
        for a in np.linspace(a0,a1,k,endpoint=not close):
            d=e1*np.cos(np.radians(a))+e2*np.sin(np.radians(a)); q,nn,_=S.ray(np.array(c)+d*.45,-d); pts.append(q+nz(nn)*off)
        tube(L,pts,.0055,M,[hw]*len(pts),n=4,flat=wd/.011,side=[n]*len(pts),closed=close); return pts
    nose=ring(face['nose'],hax,.006,.024)
    outs={}
    for s in(1,-1):
        def side(p,off): # project from the side
            r=S.ray(np.array(p)+np.array((s*.5,0,0)),(-s,0,0)); return r[0]+nz(r[1])*off
        bit=side(face['bit'],.012); ck=[side(p,.007) for p in face['cheek']]; pts=curve([bit]+ck+[face['ear']*np.array((s,1,1)),face['poll']],14)
        pts=np.array([pts[0]]+[ (lambda q,n:(q+nz(n)*.008))(*S.near(p)[:2]) for p in pts[1:]])
        tube(L,pts,.0055,M,[hw]*len(pts),n=4,flat=2.0,side=[(0,.8,-.6)]*len(pts))
        # bit ring
        a=np.linspace(0,2*np.pi,9)[:-1]; tube(L,[bit+np.array((s*.004,np.cos(q)*.026,np.sin(q)*.026)) for q in a],.0055,'Metal',[hw]*8,n=4,closed=True)
        outs[s]=bit
        # throatlatch half
        tl=[np.array(p)*np.array((s,1,1)) for p in face['throat']]; pts=curve(tl,9); pts=[(lambda q,n:q+nz(n)*.008)(*S.near(p)[:2]) for p in pts]; tube(L,pts,.0045,M,[hw]*2+[S.weights(p)*.5+hw*.5 for p in pts[2:]],n=4,flat=1.6,side=[(0,1,.2)]*9)
        # rein: bit -> along the neck -> over the neck in front of the saddle
        way=[bit+np.array((0,.026,0))]+[np.array(p)*np.array((s,1,1)) for p in face['rein']]; pts=curve(way,18); P2=[pts[0]];
        for i,p in enumerate(pts[1:]):
            q,n,_,d=S.near(p); n=nz(n); h=np.dot(p-q,n); P2.append(q+n*max(h,.05 if s<0 and i>4 else .014))
        P2[-1]=S.near((0,face['rein'][-1][1],1.75))[0]+np.array((0,0,.052)); P2[-2]=S.near((s*.05,face['rein'][-1][1]-.01,1.75))[0]+np.array((s*.012,0,.046)); W=[]
        for i,p in enumerate(P2): u=i/17; W.append(hw*(1-smf(.05,.35,u))+S.weights(p)*smf(.05,.35,u))
        tube(L,P2,.0055,M,W,n=4,flat=1.7,side=[(0,0,1)]*18)
    bb=face['brow']; pts=[]
    for a in np.linspace(-1,1,9):
        o=np.array((bb[0]*a,bb[1],bb[2])); 
        q,n,_,_=S.near(o+np.array((0,-.12*(1-a*a)**.5,.10*(1-a*a)**.5))); pts.append(q+nz(n)*.007)
    tube(L,pts,.0055,M,[hw]*9,n=4,flat=1.8,side=[(0,.6,-.8)]*9)
    return L
def flowers(H,S,cr,bi,nb,seed=5):
    P=part(); rng=np.random.default_rng(seed)
    for j,t in enumerate(np.linspace(.22,.96,8)):
        x=t*(len(cr)-1); i=min(int(x),len(cr)-2); c=cr[i]+(cr[i+1]-cr[i])*(x-i); s=-1 
        p0=c+np.array((s*(.045+.05*(j%2)),-.0,-.012-.06*(j%2))); q,n,_,_=S.near(p0); n=nz(nz(n)+np.array((0,0,.5))); p=q+n*(.062 if j%2==0 else .072); w=S.weights(q); a=nz(np.cross(n,(0,1,.3))); b=np.cross(n,a); R=.033+.006*rng.random(); ph=rng.random()*6
        for k in range(5):
            g=ph+k*2*np.pi/5; d=a*np.cos(g)+b*np.sin(g); e=np.cross(n,d); V=[p+n*.004,p+d*R*.55+e*R*.42+n*.008,p+d*R*1.05+n*.002,p+d*R*.55-e*R*.42+n*.008,p+d*R*.5-n*.006]; add(P,V,[(0,3,2,1),(4,1,2,3),(4,0,1),(4,3,0)],'Petal',[w]*5)
        V=[p+n*.016]+[p+(a*np.cos(g)+b*np.sin(g))*R*.36+n*.006 for g in np.linspace(0,2*np.pi,6)[:-1]]; add(P,V,[(0,1+k,1+(k+1)%5) for k in range(5)],'Leaf',[w]*6)
        for g0 in (ph+.6,ph+3.4):
            d=a*np.cos(g0)+b*np.sin(g0); e=np.cross(n,d); V=[p-n*.006,p+d*R*1.1+e*.012-n*.004,p+d*R*1.9-n*.012,p+d*R*1.1-e*.012-n*.004]; add(P,V,[(0,3,2,1)],'LeafGreen',[w]*4); add(P,[v-n*.001 for v in V],[(0,1,2,3)],'LeafGreen',[w]*4)
    return P
FACE=dict(axis=(0,-.60,-.80),nose=(0,-1.345,1.60),bit=(0,-1.375,1.545),cheek=[(0,-1.30,1.62),(0,-1.18,1.74)],ear=np.array((.075,-1.075,1.80)),poll=np.array((0,-1.045,1.86)),
 throat=[(.02,-1.05,1.86),(.085,-1.05,1.76),(.09,-1.06,1.66),(.05,-1.08,1.575),(0,-1.09,1.56)],rein=[(.10,-1.20,1.52),(.12,-1.0,1.46),(.15,-.80,1.46),(.13,-.60,1.52),(.07,-.50,1.60),(.05,-.48,1.60),(0,-.47,1.62)],brow=(.085,-1.13,1.80))
