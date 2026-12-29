# лошадь: тело из h5.pkl, гривы четырёх видов с хвостами, рожки, подковы, праздничная попона
import sys,os,pickle; sys.path.insert(0,'/root/work/scripts')
import bpy
from geo import *
from hhair import crest_line
from rig import *
from prev import srgb
parts,rig,C,info,ec=pickle.load(open('/root/work/out/h5.pkl','rb')); bi={b:i for i,b in enumerate(rig.names)}; nb=len(rig.names); one_=lambda b:np.eye(nb)[bi[b]]
B=parts['Horse']; V=np.array(B['V'],float); keep=[i for i,m in enumerate(B['mat']) if m!='Hair']; F=[B['F'][i] for i in keep]; used=np.unique(np.concatenate([list(f) for f in F])); mp=-np.ones(len(V),int); mp[used]=np.arange(len(used))
N=np.array(B['N'],float); N=N[used] if len(N)==len(V) else normals(V[used],[tuple(mp[i] for i in f) for f in F])
body=dict(V=V[used],F=[tuple(int(mp[i]) for i in f) for f in F],mat=[B['mat'][i] for i in keep],W=np.array(B['W'],float)[used],C=np.array(B['C'],float)[used],N=N,keys={k:np.array(v)[used] for k,v in B['keys'].items()})
W=body['W']/body['W'].sum(1)[:,None]; S=Surf(body['V'],body['F'],W,N); J={b:np.array(rig.rest[b]) if np.array(rig.rest[b]).shape==(3,) else np.array(rig.rest[b])[:3,3] for b in rig.names}
cr=crest_line(S); hw=one_('Head'); LOW=0.
def crp(t): x=np.clip(t,0,1)*(len(cr)-1); i=min(int(x),len(cr)-2); return cr[i]+(cr[i+1]-cr[i])*(x-i)
def onS(p,off): q,n,_,_=S.near(p); return q+nz(n)*off
def strand(P,pts,w,th,side,Ws,tone=.5,k=None,n=6,prof=(.7,1,1.05,.75,.06),mat='Hair',ao=.35,shine=(.35,.16,.7),tip=True,spread=.24):
    """прядь-линза, линии прядей идут вдоль"""
    pts=np.asarray(pts,float); k=len(pts); u=np.linspace(0,1,k); wd=w*np.interp(u,[0,.2,.55,.83,1],prof); tk=th*np.interp(u,[0,.3,.8,1],[.85,1,.7,.12]); G=[];Cc=[]
    for i,p in enumerate(pts):
        t=nz(pts[min(i+1,k-1)]-pts[max(i-1,0)]); sd=np.asarray(side[i] if np.ndim(side)==2 else side,float); s=nz(sd-t*np.dot(sd,t)); up=np.cross(t,s); q=onS_n(p); 
        if np.dot(up,q)<0: up=-up
        row=[]
        for j in range(n):
            a=2*np.pi*j/n; c_,s_=np.cos(a),np.sin(a); row.append(p+s*c_*wd[i]/2+up*s_*tk[i]/2); Cc.append(np.array((u[i]**2,np.clip(tone+spread*c_,0,1),max(ao*(s_<-.1),0),1-shine[2]*np.exp(-((u[i]-shine[0])/shine[1])**2)*(s_>.1))))
        G.append(row)
    loft(P,np.array(G),mat,[w_ for w_ in Ws for _ in range(n)],C=Cc,cap=(True,True))
_c=None
def onS_n(p): q,n,_,_=S.near(p); d=np.asarray(p)-q; return nz(n)
def neck_path(t,L,off,sweep,sd,k=8,wav=0.,wave=(0,0,0)):
    """стекает по шее от гребня"""
    c=crp(t); tan=nz(crp(min(t+.05,1))-crp(max(t-.05,0))); dn=nz(np.array((0,tan[2],-tan[1]))); dn=-dn if dn[2]>0 else dn
    dn=nz(dn*.55+np.array((0,0,-1))*.45-tan*sweep); step=L/(k-1)/2; cur=c+np.array((sd*.012,0,-.004)); pts=[onS(c+np.array((-sd*.010,0,0)),off*.9)]
    for i in range(1,k):
        for _ in range(2):
            d=dn+tan*wav*np.cos(i/(k-1)*3.1)*2; q,n,_,_=S.near(cur); n=nz(n); d=d-n*np.dot(d,n)
            if np.linalg.norm(d)<.3: d=np.array((sd,0,0))-n*n[0]*sd
            cur=onS(q+nz(d)*step,0)
        u=i/(k-1); A,fq,ph=wave; pts.append(onS(cur,off*(1+.5*np.sin(u*np.pi))+A*.35*np.sin(u*fq+ph+1.6)*u)+tan*A*np.sin(u*fq+ph)*min(1,u*1.8))
    pts=curve(pts,k); rt=S.weights(c); Ws=[S.weights(p)*(.35+.4*i/(k-1))+rt*(.65-.4*i/(k-1)) for i,p in enumerate(pts)]; return pts,[tan]*k,Ws
def crest(P,r=.030,h=.004,t0=.06,rough=0.,rng=None):
    k=18; ts=np.linspace(t0,1,k); up=nz(np.array((0,.55,.83))); pts=[crp(t)+up*h for t in ts]; rr=r*np.interp(np.linspace(0,1,k),[0,.18,.9,1],[.18,1,1,.8]); G=[];Cc=[]
    for i,p in enumerate(pts):
        t=nz(pts[min(i+1,k-1)]-pts[max(i-1,0)]); x=np.array((1.,0,0)); u=np.cross(t,x); u=u if u[2]>0 else -u
        for j in range(8):
            a=2*np.pi*(j+.5)/8; G.append(p+x*np.cos(a)*rr[i]*1.05+u*np.sin(a)*rr[i]*(1+rough*((i%2)-.5))); Cc.append(np.array((0,.5+.10*np.cos(a)+.13*((i%2)-.5),.3*(np.sin(a)<0),1-.35*max(0,np.sin(a)))))
    loft(P,np.array(G).reshape(k,8,3),'Hair',[S.weights(p) for p in pts for _ in range(8)],C=Cc,cap=(True,True))
def face_path(x0,x1,L,off,k=8,A=0.,fq=0.,ph=0.):
    start=cr[-1]+np.array((x0,.012,.004)); pts=[]
    for u in np.linspace(0,1,k):
        x=x0+(x1-x0)*u+A*np.sin(u*fq+ph)*min(1,2*u); q=start+np.array((x-x0,-.62*L*u-.03*u,-.8*L*u)); r=S.ray(q+np.array((0,-.5,.42)),(0,.5,-.42)); q=r[0] if r else q; pts.append(onS(q,off*(1-.30*u)+.010*np.sin(u*np.pi)))
    return curve(pts,k)
def forelock(P,L=(.25,.22,.30,.18,.21),w=.066,A=0.,fq=0.,k=8):
    for i,(x0,x1,ln,off) in enumerate(((-.030,-.058,L[0],.016),(.030,.045,L[1],.018),(.0,-.012,L[2],.028),(-.034,-.095,L[3],.016),(.034,.090,L[4],.015))):
        p=face_path(x0,x1,ln,off,k,A,fq,i*1.3); strand(P,p,w,.030,np.array((1.,0,0)),[hw]*k,tone=[.40,.60,.52,.34,.64][i])
TJ=[J['Tail%d'%i] for i in range(1,8)]
def tw(p):
    best=None
    for i in range(6):
        a,b=TJ[i],TJ[i+1]; u=np.clip(np.dot(p-a,b-a)/np.dot(b-a,b-a),0,1); d=np.linalg.norm(a+(b-a)*u-p)
        if best is None or d<best[0]: best=(d,i+u)
    x=best[1]; w=np.zeros(nb); i=int(min(x,5)); f=float(smf(.25,1.0,x-i)); w[bi['Tail%d'%(i+1)]]=1-f; w[bi['Tail%d'%(i+2)]]=f; return w
def tail_ctr():
    t=TJ; r=t[0]; y=lambda a,b=0.:np.array((0,a,b)); return curve([r+y(-.03,-.012),r+y(.045,.012),t[1]+(t[2]-t[1])*.1+y(-.035),t[2]+y(-.045),t[3]+y(-.05),t[4]+y(-.045),t[5]+y(-.03),t[6]+y(-.02,-.02),t[6]+y(0,-.16),t[6]+y(.03,-.27)],40)
def tail(P,end=1.,R=.064,w=.092,K=10,A=0.,fq=0.,blunt=False,m=(9,4)):
    ctr=tail_ctr()
    for j in range(sum(m)):
        inner=j>=m[0]; a=2*np.pi*(j/m[0] if not inner else (j-m[0])/m[1]+.1); r0=R if not inner else R*.45; e=end*[1,.93,.98,.88,.96,.90,1,.86,.94,1,.97,.9,.95][j%13]; pts=[];sd=[]
        for u in np.linspace(0,1,K):
            x=u*e*(len(ctr)-1); i=min(int(x),len(ctr)-2); c=ctr[i]+(ctr[i+1]-ctr[i])*(x-i); t=nz(ctr[min(i+2,len(ctr)-1)]-ctr[max(i-1,0)]); s=np.array((1.,0,0)); v=np.cross(t,s); r=r0*np.interp(u,[0,.12,.45,.75,1],[.25,.5,1.15,1.0,.55 if not blunt else .8]); aa=a+u*.35
            wv=A*np.sin(u*fq+j*.35)*u**.7; pts.append(c+s*(np.cos(aa)*r*1.05+wv)+v*(np.sin(aa)*r*.95+wv*.5*np.cos(j))); sd.append(-s*np.sin(aa)+v*np.cos(aa))
        cen=[None]*K; G=pts; strand_t(P,pts,w if not inner else w*.8,.045,sd,[tw(p) for p in pts],[.36,.60,.48][j%3],ctr,blunt)
def strand_t(P,pts,w,th,sd,Ws,tone,ctr,blunt):
    global onS_n; o=onS_n; onS_n=lambda p:nz(np.asarray(p)-ctr[np.argmin(((ctr-p)**2).sum(1))]+1e-6); strand(P,pts,w,th,np.array(sd),Ws,tone=tone,prof=(.45,.85,1.1,.78,.06) if not blunt else (.45,.85,1.1,1.0,.45),shine=(.30,.13,.75)); onS_n=o
def plait(P,path,w0,Wf,n=6,back=None,tie='Ribbon',tuft=.05):
    """косичка: чередующиеся петли; back(p) наружная нормаль"""
    global onS_n; o=onS_n; c=curve(path,n*4+1)
    for i in range(n):
        u=i/(n-1); s=1 if i%2 else -1; a=c[i*4]; b=c[min(i*4+5,len(c)-1)]; t=nz(b-a); bk=back((a+b)/2); bk=nz(bk-t*np.dot(bk,t)); x=np.cross(t,bk); w=w0*(1-.38*u); onS_n=lambda p,bk=bk:bk
        pts=curve([a+x*s*w*.42-t*w*.25,a+x*s*w*.42+bk*w*.12+t*w*.05,(a+b)/2+x*s*w*.12+bk*w*.20+t*w*.05,b-x*s*w*.24+t*w*.30-bk*w*.06],6); strand(P,pts,w*.86,w*.66,nz(x*.8+t*.6*s),[Wf(p) for p in pts],tone=.38+.24*(i%2),prof=(.5,1,1.05,.85,.35),spread=.16,shine=(.5,.25,.5))
    e=c[-1]; t=nz(c[-1]-c[-4]); bk=nz(back(e)-t*np.dot(back(e),t)); x=np.cross(t,bk); w=w0*.60; onS_n=lambda p:bk
    if tie: tube(P,[e-t*w*.22,e+t*w*.0,e+t*w*.24],[w*.40,w*.50,w*.40],tie,[Wf(e)]*3,n=7)
    pts=curve([e+t*w*.1,e+t*(tuft*.5)+bk*w*.05,e+t*tuft],4); strand(P,pts,w*1.05,w*.7,x,[Wf(e)]*4,tone=.5,prof=(.6,1.1,1.05,.7,.10)); onS_n=o
def mane_long():
    P=part(); r=np.random.default_rng(3); crest(P,.036,.006)
    for sd,ts,L0,L1,w,off in((-1,np.linspace(.13,.97,14),.22,.13,.094,.018),(-1,np.linspace(.18,.94,9),.17,.04,.078,.038),(1,np.linspace(.16,.96,12),.150,.050,.090,.018)):
        for j,t in enumerate(ts):
            L=L0+L1*np.sin(min(t*1.35,1)*np.pi/2)+r.uniform(-.025,.025); k=8 if sd<0 else 6; p,s,Ws=neck_path(t,L,off,.14+r.uniform(-.10,.12),sd,k,wav=r.uniform(-.05,.08)); strand(P,p,w,.034,s,Ws,tone=[.38,.60,.48][(j*2)%3 if off>.03 else j%3])
    forelock(P); tail(P); return P
def mane_short():
    P=part(); r=np.random.default_rng(4); crest(P,.040,.012,rough=.16)
    for sd,ts,L0,w,off in((-1,np.linspace(.13,.97,16),.115,.078,.018),(-1,np.linspace(.17,.95,11),.080,.066,.036),(1,np.linspace(.14,.96,14),.095,.074,.018)):
        for j,t in enumerate(ts):
            p,s,Ws=neck_path(t,L0+r.uniform(-.008,.008),off,.05+r.uniform(-.06,.06),sd,5); strand(P,p,w,.034,s,Ws,tone=[.38,.60,.48][j%3],prof=(.75,1,1.05,.95,.45),shine=(.3,.2,.6))
    forelock(P,L=(.13,.12,.15,.10,.11),w=.058,k=6); tail(P,end=.66,R=.058,w=.088,K=8,blunt=True,m=(9,3)); return P
def mane_waves():
    P=part(); r=np.random.default_rng(6); crest(P,.040,.008)
    for sd,ts,L0,L1,w,off,A in((-1,np.linspace(.13,.97,13),.27,.16,.105,.020,.022),(-1,np.linspace(.18,.94,8),.21,.07,.090,.044,.024),(1,np.linspace(.16,.96,11),.200,.07,.096,.020,.018)):
        for j,t in enumerate(ts):
            L=L0+L1*np.sin(min(t*1.35,1)*np.pi/2)+r.uniform(-.02,.02); k=11 if sd<0 else 8; p,s,Ws=neck_path(t,L,off,.10+r.uniform(-.06,.08),sd,k,wave=(A,10.5 if sd<0 else 7.5,j*.55)); strand(P,p,w,.040,s,Ws,tone=[.38,.60,.48][j%3],prof=(.7,1,1.1,.9,.08))
    forelock(P,L=(.30,.27,.34,.22,.24),w=.070,A=.013,fq=9.,k=10); tail(P,end=1.02,R=.078,w=.104,K=13,A=.030,fq=13.,m=(9,3)); return P
def mane_braids():
    P=part(); r=np.random.default_rng(7); crest(P,.031,.008)
    for sd,ts,L0,off in((1,np.linspace(.13,.97,13),.066,.013),(-1,np.linspace(.13,.97,13),.062,.013)):   # гладко зачёсано
        for j,t in enumerate(ts): p,s,Ws=neck_path(t,L0,off,.0,sd,4); strand(P,p,.080,.020,s,Ws,tone=[.40,.58][j%2],prof=(.9,1,1,.8,.35))
    for j,t in enumerate(np.linspace(.13,.93,9)):
        p,s,Ws=neck_path(t,.185+.05*np.sin(t*2.4),.030,.06,-1,7); rt=S.weights(crp(t)); Wf=lambda q,rt=rt:S.weights(q)*.55+rt*.45; plait(P,p,.062,Wf,n=5,back=lambda q:onS_n0(q),tie='Ribbon' if j%2==0 else 'Ribbon2',tuft=.052)
    p=face_path(0,-.01,.17,.030,7); strand(P,face_path(-.030,-.05,.09,.016,5),.056,.026,np.array((1.,0,0)),[hw]*5,tone=.4); strand(P,face_path(.030,.05,.09,.016,5),.056,.026,np.array((1.,0,0)),[hw]*5,tone=.6); plait(P,p,.056,lambda q:hw,n=5,back=lambda q:onS_n0(q),tuft=.05)
    # хвост: у репицы распущен веером, дальше толстая коса
    c=tail_ctr(); strandR=[]
    for j in range(7):
        a=2*np.pi*j/7; pts=[];sd=[]
        for u in np.linspace(0,1,6):
            x=u*11; i=int(min(x,10)); q=c[i]+(c[i+1]-c[i])*(x-i); t=nz(c[i+2]-c[max(i-1,0)]); s=np.array((1.,0,0)); v=np.cross(t,s); rr=.050*np.interp(u,[0,.3,.7,1],[.3,.8,.9,.55]); pts.append(q+s*np.cos(a)*rr+v*np.sin(a)*rr); sd.append(-s*np.sin(a)+v*np.cos(a))
        strand_t(P,pts,.066,.036,sd,[tw(p) for p in pts],[.38,.60,.48][j%3],c,True)
    plait(P,c[9:36],.118,tw,n=8,back=lambda q:nz(np.array((0,1.,.25))),tuft=.15); tube(P,[c[9]-np.array((0,0,-.012)),c[9],c[10]],[.040,.050,.042],'Ribbon',[tw(c[9])]*3,n=8); return P
onS_n0=onS_n
def bell(P,c,r,w,down=(0,0,-1.)):
    d=nz(down); x=nz(np.cross(d,(0,1,.1))); y=np.cross(d,x); G=[]; rings=[(-1,.02),(-.75,.62),(-.25,.96),(.12,1.04),(.20,1.04),(.55,.86),(.85,.50),(1,.02)]
    for h,q in rings: G.append([c+d*h*r+(x*np.cos(a)+y*np.sin(a))*q*r for a in np.linspace(0,2*np.pi,8,endpoint=False)])
    loft(P,np.array(G),'Bell',[w]*64); s=[c+d*r*.62+x*r*.62*u+d*r*.33*(1-u*u) for u in(-1,-.5,0,.5,1)]; strip3(P,s,r*.13,'BellDark',lambda p:w,n=4); tube(P,[c-d*r*.9,c-d*r*1.35],[r*.22,r*.16],'Bell',[w]*2,n=5)
def antlers():
    P=part(); e=J['Ear1_L']; b0=np.array((.040,e[1]+.010,cr[-1][2]-.004)); print('ear',e,'poll',cr[-1])
    for g in(1,-1):
        m=np.array((g,1,1)); pt=lambda *q:(b0+np.array(q))*m
        main=curve([pt(0,0,-.02),pt(.030,.030,.07),pt(.085,.075,.16),pt(.150,.075,.255),pt(.165,.020,.350),pt(.140,-.035,.410)],14); tube(P,main,np.interp(np.linspace(0,1,14),[0,.06,.12,.6,1],[.026,.024,.017,.013,.005]),'Antler',[hw]*14,n=7)
        for i,ln in((2,(.030,-.100,.075)),(6,(.060,-.075,.085)),(8,(.080,.055,.075)),(10,(-.055,-.030,.085))):
            a=main[i]; l=np.array(ln)*np.array((g,1,1)); tube(P,curve([a,a+l*np.array((.55,.6,.35)),a+l],6),[.012,.011,.010,.008,.006,.003],'Antler',[hw]*6,n=6)
        q=main[7]+np.array((0,0,-.034)); bell(P,q,.021,hw); tube(P,[main[7]+np.array((np.cos(a)*.015,np.sin(a)*.015,.0)) for a in np.linspace(0,2*np.pi,7)[:-1]],.005,'Ribbon',[hw]*6,n=4,closed=True)
        q=pt(.030,.030,-.045); 
    # красная лента через лоб и затылок
    pts=[]; c=np.array((0,e[1]+.004,1.80)); n=16
    for a in np.linspace(-1.9,1.9,n):
        d=np.array((np.sin(a),-.10*np.cos(a),np.cos(a))); r=S.ray(c+d*.5,-d); pts.append(r[0]+nz(r[1])*.012)
    lock(P,pts,[.030]*n,[.010]*n,[(0,1,.1)]*n,'Ribbon',[hw]*n)
    for i in(2,-3): bell(P,np.array(pts[i])+np.array((np.sign(pts[i][0])*.018,-.012,-.026)),.020,hw)
    # бантик с бубенцом посередине
    o=np.array(pts[n//2])*np.array((0,1,1))+np.array((0,-.022,.040))
    return P
def shoes():
    P=part()
    for b,ys in(('FrontHoof',-1),('BackHoof',1)):
        for s,g in(('_L',1),('_R',-1)):
            hv=np.array([v for v in S.V[np.unique(np.concatenate([list(f) for f,m in zip(body['F'],body['mat']) if m=='Hoof']))] if np.sign(v[0])==g and np.sign(v[1])==ys]); lo=hv[hv[:,2]<.030]; c=(lo.min(0)+lo.max(0))/2; w=one_(b+s); k=17; A=np.linspace(-2.55,2.55,k); R=[]
            for a in A:
                d=np.array((np.sin(a),-np.cos(a),0)); rr=max(((lo-c)@d).max()*.965,.02); R.append((d,rr))
            G=[]
            for (d,rr) in R:
                o=np.array((c[0],c[1],0)); G.append([o+d*(rr-.022)+np.array((0,0,-.001)),o+d*(rr+.008)+np.array((0,0,-.001)),o+d*(rr+.013)+np.array((0,0,.010)),o+d*(rr+.010)+np.array((0,0,.024)),o+d*(rr-.008)+np.array((0,0,.027))])
            loft(P,np.array(G),'Shoe',[w]*(k*5),C=[np.array((i/(k-1),.5,0,1)) for i in range(k) for _ in range(5)],cap=(True,True))
            for i in(3,5,11,13): d,rr=R[i]; o=np.array((c[0],c[1],.017)); sphere(P,o+d*(rr+.012),.0042,'ShoeNail',w,4,5)
    return P
def blanket_winter():
    B=parts['Blanket']; P=part(); c=21; V=np.array(B['V']).reshape(-1,c,3); r=len(V); Wb=np.array(B['W']).reshape(r,c,-1); m=V[r//2]; arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(m,axis=0),axis=1))]; arc-=arc[-1]/2; print('arc',arc[-1])
    C0=np.array(B['C']).reshape(r,c,4)
    Cc=[np.array((C0[i,j,0],np.clip(.5+arc[j]/1.4,0,1),np.clip(V[i,c//2,1]+.6,0,1),1.)) for i in range(r) for j in range(c)]
    add(P,V.reshape(-1,3),B['F'],'BlanketWinter',list(Wb.reshape(r*c,-1)),Cc)
    nr=normals(np.array(B['V']),B['F']).reshape(r,c,3)
    for j,g in((1,-1),(c-2,1)):
        ys_=V[:,j,1]
        for y in np.linspace(ys_.min()+.02,ys_.max()-.02,7):
            i=int(np.clip(np.searchsorted(ys_,y)-1,0,r-2)); f=float(np.clip((y-ys_[i])/max(ys_[i+1]-ys_[i],1e-6),0,1)); p=V[i,j]*(1-f)+V[min(i+1,r-1),j]*f; w=Wb[i,j]; bell(P,p+np.array((np.sign(p[0])*.012,0,-.024)),.0165,w/w.sum())
    return P
def flowers2():
    import inspect,htack; q=inspect.getsource(htack.flowers).replace("s=-1 ","s=[-1,1,-1,1,0][j%5]").replace("np.linspace(.22,.96,8)","np.linspace(.20,.97,13)").replace(".062 if j%2==0 else .072",".060 if j%5==4 else .082 if s<0 else .062").replace("(.045+.05*(j%2))","(.050+.05*(j%2))"); ns=dict(vars(htack)); exec(q,ns); return ns['flowers'](None,S,cr,bi,nb)
exec(open('/root/work/hero/bridles.py').read())
def out(path):
    global parts
    Q=dict(Horse=body,Mane_long=mane_long(),Mane_short=mane_short(),Mane_braids=mane_braids(),Mane_waves=mane_waves(),Blanket=parts['Blanket'],BlanketWinter=blanket_winter(),Saddle=parts['Saddle'],Mane_balls=mane_balls(),Bridle_rope=bridle_rope(),Bridle_simple=bridle_simple(),Bridle_field=bridle_field(),Bridle_dress=bridle_dress(),Bridle_cap=bridle_cap(),FlowersMane=flowers2(),Antlers=antlers(),Shoes=shoes())
    r=rig.rest; tails={}
    for b in rig.names:
        k=[c for c in rig.names if rig.parent[c]==b]; pref=[c for c in k if c.split('_')[0][:4]==b.split('_')[0][:4]] or k
        tails[b]=r[pref[0]] if pref else r[b]+(np.array((0,-.05,0)) if 'Hoof' in b else np.array((0,0,-.06)) if b.startswith('Tail') else np.array((0,-.1,-.12)) if b=='Head' else np.array((0,0,.04)))
    tails['SaddlePoint']=r['SaddlePoint']+np.array((0,0,.1)); tails['Body']=r['Body']+np.array((0,0,.1)); tails['Torso2']=r['Torso3']; tails['Head']=r['Head']+np.array((0,-.2,-.25))
    col_=dict(Accent='#c8402f',Trim='#e0ad48',Cap='#7a5a9a',Coat='#9a5230',Hair='#2c333c',Hoof='#9a8064',EyeBlack='#0a0808',EyeWhite='#ffffff',SaddleLeather='#8a4f28',SaddleTrim='#5a3018',Blanket='#b8452e',BlanketWinter='#b8352e',Leather='#6a3c20',Metal='#b0a890',Petal='#fff4e0',Leaf='#e8b030',LeafGreen='#6a8a3c',Ribbon='#c8402f',Ribbon2='#e0ad48',Bell='#e9b83f',BellDark='#6a4418',Antler='#a9794c',Shoe='#a9b4bf',ShoeNail='#7a828c')
    for k,p in Q.items(): p['W']=np.array(p['W'],float); print(k,count(p),len(p['V']))
    write_glb(path,rig,tails,Q,C,30,{k:(srgb(v),.9) for k,v in col_.items()})
if __name__=='__main__': out(sys.argv[1]); os.system('python3 /root/work/scripts/looptag.py '+sys.argv[1]+' >/dev/null'); print(os.path.getsize(sys.argv[1])//1024,'KB')
