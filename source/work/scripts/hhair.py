from parts import *
def smf(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def crest_line(S,n=24):
    # midline points from withers to poll: rays toward the neck axis
    a0=np.array((0,-.50,1.25)); a1=np.array((0,-1.06,1.72)); d=np.array((0,.55,.83)); out=[]
    for t in np.linspace(0,1,n):
        o=a0+(a1-a0)*t; r=S.ray(o+d*.8,-d); out.append(r[0])
    return np.array(out)
def hair(S,joint,bi,nb,seed=3):
    rng=np.random.default_rng(seed); H=part(); cr=crest_line(S); 
    def onS(p,off):
        q,n,i,d=S.near(p); n=nz(n); return q+n*off
    side=-1.0  # falls to the horse's right
    def crp(t): x=t*(len(cr)-1); i=min(int(x),len(cr)-2); return cr[i]+(cr[i+1]-cr[i])*(x-i)
    def neck_lock(t,L,w,th,off,sweep,sd=side,k=7,wav=.0):
        c=crp(t); tan=nz(crp(min(t+.05,1))-crp(max(t-.05,0))); dn=nz(np.array((0,tan[2],-tan[1]))*1.0)  # perpendicular to crest inside the plane, pointing down/forward
        if dn[2]>0: dn=-dn
        dn=nz(dn*.55+np.array((0,0,-1))*.45-tan*sweep); pts=[];ww=[]
        q,nn,_,_=S.near(c); p=c+np.array((-sd*.012,0,0)); step=L/(k-1)/2; cur=c+np.array((sd*.012,0,-.004)); nn=np.array((sd*.5,0,.85))
        pts.append(onS(p,off*.8))
        for i in range(1,k):
            for _ in range(2):
                d=dn+tan*wav*np.cos(i/(k-1)*3.1)*2; q,n_,_,_=S.near(cur); n_=nz(n_); d=d-n_*np.dot(d,n_); 
                if np.linalg.norm(d)<.3: d=np.array((sd,0,0))-n_*n_[0]*sd
                cur=onS(q+nz(d)*step,0)
            u=i/(k-1); pts.append(onS(cur,off*(1+.5*np.sin(u*np.pi))))
        pts=curve(pts,k); rt=S.weights(c)
        for i,p in enumerate(pts): u=i/(k-1); ww.append(S.weights(p)*(.35+.4*u)+rt*(.65-.4*u))
        u=np.linspace(0,1,k); wd=w*np.interp(u,[0,.15,.5,.8,1],[.75,.95,1,.7,.08]); tk=th*np.interp(u,[0,.3,.8,1],[1,1,.7,.15])
        lock(H,pts,wd,tk,[tan]*k,'Hair',ww,[np.array((x*x,rng.random()*.0+(j%3)/2,0,1)) for j,x in [(int(t*100),q) for q in u]])
    ts=np.linspace(.10,.97,15)
    for j,t in enumerate(ts):
        neck_lock(t,.22+.12*np.sin(min(t*1.35,1)*np.pi/2)+rng.uniform(-.03,.03),.092,.034,.018,.12+rng.uniform(-.10,.12),wav=rng.uniform(-.05,.09))
    for j,t in enumerate(np.linspace(.15,.94,9)):
        neck_lock(t,.17+rng.uniform(-.03,.05),.075,.034,.036,.25+rng.uniform(-.15,.15),wav=rng.uniform(-.08,.08),k=6)
    # crest cap: rounded roll
    pts=[c+nz(np.array((0,.55,.83)))*.004 for c in cr[2::2]]; W=[S.weights(p) for p in pts]; tube(H,pts,[.018]+[.030]*(len(pts)-2)+[.028],'Hair',W,n=6)
    # forelock
    poll=cr[-1]; 
    for (x0,x1,L,w,off) in ((-.012,-.045,.25,.062,.014),(.018,.020,.22,.060,.018),(.0,-.012,.29,.058,.026),(-.03,-.085,.17,.05,.016)):
        pts=[];k=7
        start=poll+np.array((x0,.01,.0))
        for u in np.linspace(0,1,k):
            q=start+np.array(((x1-x0)*u,-.62*L*u-.03*u,-.8*L*u)); r=S.ray(q+np.array((0,-.5,.42)),(0,.5,-.42)); q=r[0] if r else q; pts.append(onS(q,off*(1-.35*u)))
        pts=curve(pts,k); u=np.linspace(0,1,k); lock(H,pts,w*np.interp(u,[0,.4,.75,1],[.8,1,.7,.08]),.026*np.interp(u,[0,.6,1],[1.1,.9,.15]),[(1,0,0)]*k,'Hair',[S.weights(poll) if False else np.eye(nb)[bi['Head']]]*k,[np.array((x*x,.5,0,1)) for x in u])
    # tail
    tj=[joint['Tail%d'%i] for i in range(1,8)]; root=tj[0]+np.array((0,.0,.0)); 
    ctr=curve([root+np.array((0,-.03,-.012)),root+np.array((0,.045,.012)),tj[1]+(tj[2]-tj[1])*.1+np.array((0,-.035,.0)),tj[2]+np.array((0,-.045,0)),tj[3]+np.array((0,-.05,0)),tj[4]+np.array((0,-.045,0)),tj[5]+np.array((0,-.03,0)),tj[6]+np.array((0,-.02,-.02)),tj[6]+np.array((0,.0,-.16)),tj[6]+np.array((0,.03,-.27))],40)
    J=np.array(tj)
    def tw(p):
        # chain weights by projection on the polyline
        best=None
        for i in range(6):
            a,b=J[i],J[i+1]; u=np.clip(np.dot(p-a,b-a)/np.dot(b-a,b-a),0,1); d=np.linalg.norm(a+(b-a)*u-p)
            if best is None or d<best[0]: best=(d,i+u)
        x=best[1]; w=np.zeros(nb); i=int(min(x,5)); f=x-i; f=smf(.25,1.0,f) if i<6 else 1
        w[bi['Tail%d'%(i+1)]]=1-f; w[bi['Tail%d'%(i+2)]]=f; return w
    K=9
    for j in range(12):
        inner=j>=8; a=2*np.pi*(j/8 if not inner else (j-8)/4+.1); R=(.064 if not inner else .03); end=[1,.93,.98,.88,.96,.90,1,.86,.94,1,.97,.9][j]
        pts=[];sd=[]
        for u in np.linspace(0,1,K):
            x=u*end*(len(ctr)-1); i=min(int(x),len(ctr)-2); c=ctr[i]+(ctr[i+1]-ctr[i])*(x-i); t=nz(ctr[min(i+2,len(ctr)-1)]-ctr[max(i-1,0)]); s=np.array((1.,0,0)); v=np.cross(t,s)
            r=R*np.interp(u,[0,.12,.45,.75,1],[.25,.5,1.15,1.0,.55]); aa=a+u*.35
            pts.append(c+s*np.cos(aa)*r*1.05+v*np.sin(aa)*r*.95); sd.append(-s*np.sin(aa)+v*np.cos(aa))
        u=np.linspace(0,1,K); w=(.088 if not inner else .07)*np.interp(u,[0,.12,.45,.8,1],[.45,.7,1.1,.75,.06]); th=.045*np.interp(u,[0,.3,.8,1],[.9,1,.7,.1])
        lock(H,pts,w,th,sd,'Hair',[tw(p) for p in pts],[np.array((x*x,(j%3)/2,0,1)) for x in u])
    return H,cr
