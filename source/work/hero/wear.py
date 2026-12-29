# наряды: каждый это полный слой тела ниже подбородка (кожа, где видно, тоже здесь)
from headx import *
class Ctx:
    def __init__(s,sex):
        s.sex=sex; s.boy=sex=='boy'; s.J=joints(sex); s.R=Rigw(s.J); s.B=body(sex); s.P=part(); s.W=s.R
    def neck(s,z1=None,mat='Skin'):
        """шея одним куском: внизу повторяет плечи (в вороте не видно пустоты), вверху расширяется и заходит под челюсть и затылок"""
        b=s.boy; r=.047 if b else .0420; n=18; A=np.linspace(-np.pi,np.pi,n,endpoint=False); up=.006 if b else 0.
        if z1 is not None: Z=[1.215,1.245,1.27,z1]; T=[0]*4; K=[None,None,1.12,1.03]
        else: Z=[1.205,1.228,1.246,1.262,1.284,1.310+up,1.332+up,1.350+up,1.372+up]; T=[0,0,0,0,.004,.012,.024,.034,.046]; K=[None,None,None,1.13,1.02,1.0,1.06,1.17,1.24]
        G=[];C=[]
        for z,t,k in zip(Z,T,K):
            for a in A:
                cs=np.cos(a)
                if k is None: p=s.B.at(a,z,-.001)
                else: p=np.array((np.sin(a)*r*k,-cs*r*k*.95+.003,z-t*cs))   # спереди ниже, сзади выше: идёт по челюсти
                G.append(p); C.append(np.array((0,.5,.80*float(smf(1.292+up,1.345+up,p[2]+.02*cs)),1)))
        w=lambda p:s.R.torso(p) if p[2]<1.275 else one('Neck')*(1-float(smf(1.295,1.365,p[2]+.0)))+one('Head')*float(smf(1.295,1.365,p[2]))
        loft(s.P,np.array(G).reshape(len(Z),n,3),mat,w,C=C)
    def skinarm(s,u0,u1=.436):
        for g in(1,-1): sleeve(s.P,Arm(s.J,g),np.linspace(u0,u1,8),'Skin',s.R,n=12)
    def hands(s,*a,**k): pass   # кисти общей сеткой Hands
    def sleeves(s,us,off,mat,inner=.004,n=14,C=None):
        for g in(1,-1):
            sleeve(s.P,Arm(s.J,g,off),us,mat,s.R,n=n,C=C,cap=(True,False))
            if inner and C is None: # изнанка только у края: у плеча она пробивалась тёмными пятнами
                q=np.asarray(us)[-3:]; sleeve(s.P,Arm(s.J,g,lambda u:off(u)-inner),q[::-1],mat,s.R,n=n)
    def cuff(s,u,off,mat,r=.008,flat=1.8,n=14):
        for g in(1,-1):
            A=Arm(s.J,g,off); strip3(s.P,[A.at(a,u,r*.35) for a in np.linspace(0,2*np.pi,n,endpoint=False)],r,mat,s.R.arm,closed=True,flat=flat,side=[(1,0,0)]*n)
    def top(s,sec,z0,z1,mat,n=24,m=9,inner=0,w=None,C=None):
        Z=np.linspace(z0,z1,m); G=ringG(lambda a,z:sec.at(a,z),Z,n); loft(s.P,G,mat,w or s.R.torso,inner=inner,C=C); return Surf(np.array(s.P['V'][-n*m*(2 if inner else 1):])[:n*m],[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(m-1) for j in range(n)],np.array([s.R.torso(p) for p in G.reshape(-1,3)]),nn_out(G))
    def ringz(s,sec,z,mat,r=.006,flat=1.,off=.003,n=24,w=None,dz=None):
        strip3(s.P,[sec.at(a,z+(dz(a) if dz else 0),off) for a in np.linspace(-np.pi,np.pi,n,endpoint=False)],r,mat,w or s.R.torso,closed=True,flat=flat,side=[(0,0,1)]*n)
    def patch(s,fn,nu,nv,mat,Wf,th=.006,C=None,outward=None):
        """накладка: fn(u,v,off), u,v в 0..1; край утоплен"""
        U=np.r_[0,np.linspace(0,1,nu),1]; Vv=np.r_[0,np.linspace(0,1,nv),1]; G=[]
        for i,v in enumerate(Vv):
            for j,u in enumerate(U): e=i in(0,nv+1) or j in(0,nu+1); G.append(fn(u,v,-.004 if e else th))
        G=np.array(G); c=G.mean(0); o=np.asarray(outward) if outward is not None else (c-np.array((0,0,c[2]))); loft(s.P,G.reshape(nv+2,nu+2,3),mat,Wf,closed=False,outward=nz(o),C=C)
    def button(s,p,n,r,mat,w):
        n=nz(n); a=nz(np.cross(n,(0,0,1.))); b=np.cross(n,a); G=[[p+n*o+(a*np.cos(q)+b*np.sin(q))*r*k for q in np.linspace(0,2*np.pi,8,endpoint=False)] for k,o in((1.,-.001),(1.,.004),(.62,.0065))]; loft(s.P,G,mat,[w]*24,cap=(False,True),outward=None)
def nn_out(G):
    r,c=G.shape[:2]; ctr=G.mean(1); return nz_rows((G-ctr[:,None,:]).reshape(-1,3)*np.array((1,1,.3)))
def proj(S,p,off):
    q,n,i,d=S.near(p); n=nz(n); return q+n*off
def strap(P,S,pts,w,mat,Wf,off=.006,k=14,th=.007):
    q=curve(pts,k); q=np.array([proj(S,p,off) for p in q]); q[1:-1]=.25*q[:-2]+.5*q[1:-1]+.25*q[2:]; sd=[]
    for i,p in enumerate(q): t=nz(q[min(i+1,k-1)]-q[max(i-1,0)]); n=nz(S.near(p)[1]); sd.append(np.cross(t,n))
    lock(P,q,[w]*k,[th]*k,sd,mat,[Wf(p) for p in q],n=6)
BOOT_ANKLE=[(.0,.050,-.162,.066),(.022,.0545,-.171,.071),(.050,.0545,-.163,.068),(.076,.0520,-.132,.064),(.096,.0485,-.088,.060),(.118,.0455,-.057,.057),(.145,.0455,-.051,.057),(.175,.0480,-.054,.059)]
def boots_ankle(c,mat='Boots',trim='BootsTrim',low=False):
    boot(c.P,c.J,c.R,BOOT_ANKLE[:-2] if low else BOOT_ANKLE,mat)
    if low: return
    for s,g in(('.L',1),('.R',-1)):
        o=c.J['Foot'+s]; w=lambda p,s=s:one('LowerLeg'+s); strip3(c.P,[o*np.array((1,1,0))+np.array((np.sin(a)*.0465,-(.052 if np.cos(a)>0 else .057)*np.cos(a),.172)) for a in np.linspace(0,2*np.pi,14,endpoint=False)],.0062,trim,w,closed=True,flat=1.5,side=[(0,0,1)]*14)
def collar_round(c,sec,z,mat,r=.0065,dip=.012):
    c.ringz(sec,z,mat,r=r,flat=1.3,off=.001,n=20,dz=lambda a:-dip*max(0,np.cos(a))**2)
def tee(c,mat='Shirt',trim='Trim',off=.009,u1=.120,z0=.93,neckz=1.250):
    sec=c.B.offset(off); S=c.top(sec,z0,neckz,mat,m=11); c.neck(); collar_round(c,sec,neckz-.004,trim)
    f=lambda u:.0085+.014*float(smf(0,u1,u)); c.sleeves(np.r_[-.052,-.048,-.040,-.028,-.014,np.linspace(0,u1,5)],f,mat); c.cuff(u1-.004,f,trim,r=.0065,flat=1.9); c.skinarm(u1-.05); c.hands(); return sec,S
def daisy(c,p,n,r,w,n_=9,mat='Petal',eye='Leaf'):
    n=nz(n); a=nz(np.cross(n,(.1,.2,1.))); b=np.cross(n,a)
    for i in range(n_):
        q=2*np.pi*i/n_; d=a*np.cos(q)+b*np.sin(q); s=np.cross(n,d); lock(c.P,[p+d*r*.25,p+d*r*.7+n*r*.10,p+d*r*1.05],[r*.30,r*.52,r*.22],[r*.12]*3,[s]*3,mat,[w]*3,n=4)
    sphere(c.P,p+n*r*.10,r*.36,eye,w,n=7,m=4)
def overalls(sex):
    c=Ctx(sex); P=c.P; sec,S=tee(c); D='Denim'; L='DenimLight'; b=c.boy
    d=c.B.offset(lambda z:.017+.004*float(smf(1.0,.85,z))); rt=Pch([.03,.12,.25,.435,.55,.66,.75,.80],[.066,.0655,.066,.070,.078,.087,.093,.092]) if not b else Pch([.03,.12,.25,.435,.55,.66,.75,.80],[.069,.0685,.069,.073,.080,.087,.091,.091])
    zs=[1.006,.985,.95,.91,.87,.83,.79,.752,.735,.70,.64,.57,.50,.46,.42,.37,.29,.21,.14]; T=trousers(P,d,rt,zs,D,c.R,n=18)
    # подвёрнутый край, видна светлая изнанка
    for sg in(1,-1):
        G=[[T[sg].at(a,z,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for z,o in((.150,-.004),(.156,.006),(.150,.011),(.118,.013),(.108,.010),(.106,.0),(.125,-.006))]; loft(P,G,L,c.R.leg)
    # нагрудник и спинка: лист поверх футболки, книзу уходит под пояс
    def bib(phi0,phi1,z0,z1,mat=D,nu=9,nv=8,sgn=0,back=0):
        def fn(u,v,o):
            z=z0+(z1-z0)*v; w=phi0+(phi1-phi0)*float(smf(0,1,v))**.8; a=(u*2-1)*w; zz=z+(.010*np.cos(a/w*np.pi/2) if v>.9 else 0)*(-1 if not back else 0); return sec.at(a+(np.pi if back else 0),zz,o+.004)
        c.patch(fn,nu,nv,mat,c.R.torso,th=.0075,outward=(0,1 if back else -1,0))
    bib(1.45,.80,.985,1.172); bib(1.45,.62,.985,1.085,back=1)
    c.ringz(d,1.000,L,r=.0052,flat=2.6,off=.0035,n=28)
    # лямки: от пуговиц через плечи, крест на спине
    sx=.066 if not b else .072
    for g in(1,-1):
        a=sec.at(g*.66,1.160,.012); e=sec.at(np.pi+g*.38,1.075,.010); m=np.array
        strap(P,S,[a-m((0,0,.012)),sec.at(g*.72,1.195,.0),m((g*sx,-.035,1.245)),m((g*sx,.012,1.262)),m((g*sx*.85,.055,1.235)),sec.at(np.pi-g*.36,1.17,0),sec.at(np.pi-g*.02,1.115,0),e],.030,D,c.R.torso,off=.0105,k=18)
        n=sec.nrm(g*.66,1.155); c.button(sec.at(g*.67,1.153,.0195),n,.0115,'Brass',c.R.torso(a))
    # карман на груди со строчкой
    pk=lambda u,v,o:sec.at((u*2-1)*(.40-.03*v),1.052+.066*v-(.012*(1-abs(u*2-1)) if v<.08 else 0),o+.0105)
    c.patch(pk,5,4,D,c.R.torso,th=.0055,outward=(0,-1,0)); strip3(P,[sec.at(a,1.1155,.0178) for a in np.linspace(-.385,.385,7)],.0034,L,c.R.torso,flat=1.8,side=[(0,0,1)]*7)
    # в кармане: у неё ромашки, у него морковка для лошади
    w0=c.R.torso(sec.at(0,1.10)); f0=np.array((0,-1.,0))
    if not b:
        for a0,h,r in((-.17,.040,.017),(.12,.052,.019),(.29,.030,.014)): q=sec.at(a0,1.108,.016); t=sec.at(a0*1.15,1.108+h,.024); tube(P,[q,(q+t)/2+f0*.002,t],.0022,'Stem',[w0]*3,n=4); daisy(c,t,nz(sec.nrm(a0,1.15)+np.array((0,0,.45))),r,w0)
    else:
        q=sec.at(.06,1.100,.014); t=sec.at(.10,1.134,.021); tube(P,[q,(q+t)/2,t,t+(t-q)*.12],[.012,.0135,.0125,.004],'Carrot',[w0]*4,n=8)
        for k,(dx,h) in enumerate(((-.022,.034),(.0,.044),(.021,.033))): lock(P,[t-np.array((0,0,.003)),t+np.array((dx*.5,-.004,h*.55)),t+np.array((dx,-.003,h))],[.006,.014,.003],[.005,.007,.003],[(1,0,0)]*3,'Stem',[w0]*3,n=5)
    # заплатка на колене
    T1=T[1]; kp=lambda u,v,o:T1.at(np.pi*.46+(u*2-1)*.62,.395+.095*v,o); c.patch(kp,5,4,'Patch',c.R.leg,th=.0045,outward=(0,-1,0))
    for u in np.linspace(.08,.92,5):
        for v0,v1 in((-.07,.09),(.91,1.07)): strip3(P,[kp(u,v0,.004),kp(u,(v0+v1)/2,.0075),kp(u,v1,.004)],.0017,'Shirt',c.R.leg,n=4)
    # боковые карманы и задние
    for g in(1,-1):
        strip3(P,[d.at(g*q,z,.0025) for q,z in((.62,.978),(.80,.950),(1.10,.925),(1.38,.915))],.0036,L,c.R.torso if False else c.R.leg,flat=1.7)
        bp=lambda u,v,o:d.at(np.pi+g*(.24+.44*u),.852+.075*v-(.012*(1-abs(u*2-1)) if v<.08 else 0),o); c.patch(bp,4,4,D,c.R.leg,th=.0055,outward=(0,1,0)); strip3(P,[d.at(np.pi+g*(.24+.44*u),.925,.0068) for u in np.linspace(0,1,5)],.0032,L,c.R.leg,flat=1.8,side=[(0,0,1)]*5)
        q=d.at(g*1.52,.988,.004); c.button(q,(g,0,0),.0085,'Brass',c.R.torso(q))
    boots_ankle(c,low=True); weld(P); bake_ao(P,[((g*.10,.0,1.15),(.03,.09,.05)) for g in(1,-1)],.45); return c

# ---- общие детали
SL0=[-.052,-.048,-.040,-.028,-.014]
def rows_tall(z1,r=.052,w=1.0): return [(.0,.050,-.162,.066),(.022,.0545,-.171,.071),(.050,.0545,-.163,.068),(.076,.0515,-.130,.064),(.098,.047,-.086,.060),(.122,.0445,-.058,.057),(.16,.0480*w,-.054*w,.060*w),(.22,.0545*w,-.057*w,.069*w),(.29,.0600*w,-.061*w,.073*w),(z1,.0625*w,-.065*w,.071*w)]
def legring(c,z,x,y,rx,ry,mat,r,flat=1.6,n=14,noise=0):
    for s,g in(('.L',1),('.R',-1)):
        o=c.J['Foot'+s]; w=lambda p:c.R.leg(p); A=np.linspace(0,2*np.pi,n,endpoint=False); tube(c.P,[(o[0]+np.sin(a)*rx,o[1]+y-np.cos(a)*ry,z) for a in A],r*(1+noise*np.sin(A*5+1)) if noise else r,mat,[c.R.leg(np.array((o[0],0,z)))]*n,n=6,closed=True,flat=flat,side=[(0,0,1)]*n)
def legskin(c,z0,z1=.09,mat='Skin',off=0.):
    f=Pch(*np.array(LEG).T)
    for g in(1,-1):
        G=[[(g*(.081+.003*float(smf(.8,.1,z)))+np.sin(a)*(f(z)+off),(-.014*float(np.exp(-((z-.435)/.15)**2))+.010*float(np.exp(-((z-.30)/.09)**2)))-np.cos(a)*(f(z)+off)*1.04,z) for a in np.linspace(0,2*np.pi,12,endpoint=False)] for z in np.linspace(z0,z1,11)]; loft(c.P,G,mat,c.R.leg)
def belt(c,sec,z,mat='Belt',off=.004,buckle=True,r=.0085,flat=1.9):
    c.ringz(sec,z,mat,r=r,flat=flat,off=off,n=28,w=lambda p:c.R.torso(np.array((p[0],p[1],z))))
    if buckle:
        q=sec.at(0,z,off+.007); w=c.R.torso(q); G=[(q[0]+x*.021,q[1]-.002,q[2]+y*.017) for x,y in((-1,-1),(0,-1.1),(1,-1),(1.05,0),(1,1),(0,1.1),(-1,1),(-1.05,0))]; tube(c.P,G,.0042,'Brass',[w]*8,n=5,closed=True); tube(c.P,[q+np.array((-.002,-.004,0)),q+np.array((.017,-.005,0))],.0028,'Brass',[w]*2,n=4)
def lapel_collar(c,sec,z,mat,spread=.40,drop=.060,h=.030,off=.012,wd=1.):
    """отложной воротник: полоса вокруг шеи, концы уголками вниз"""
    n=19; A=np.linspace(-np.pi+.0,np.pi,n); G=[]; g0=.09
    for k,(o,dz) in enumerate(((.001,.006),(.005,.020),(.012,.018),(.020,-.006),(.022,-h))):
        for a in A:
            f=abs(a)/np.pi  # 0 спереди
            b=np.sign(a)*(g0+(np.pi-g0)*f) if a!=0 else g0; fr=np.exp(-(f/.20)**2); zz=z+dz-.020*fr*(k>=0)-(drop-h)*fr*(k==4)-.010*fr*(k==3); q=sec.at(b,zz,o+.004*(k>=3)); G.append(q)
    G=np.array(G).reshape(5,n,3); half=n//2
    for sl in(slice(0,half),slice(half+1,n)): loft(c.P,G[:,sl],mat,lambda p:one('Chest')*.75+one('Neck')*.25,closed=False,outward=None,inner=.003)
def skirt(c,base,z0,z1,flare,mat,n=36,m=7,folds=9,amp=.016,hem=None,inner=.004,w=None,p=1.0,a0=None,ell=(1.,1.),C=None,ph=0.,clear=.014):
    """колокол: base(phi)->точка пояса; a0(u) раскрытие спереди (None = замкнут)"""
    G=[];ctr=np.mean([base(a) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)],0)
    for i in range(m):
        u=i/(m-1); row=[]
        for j in range(n):
            if a0 is None: a=-np.pi+2*np.pi*j/n
            else: e=a0(u); a=e+(2*np.pi-2*e)*j/(n-1)
            b=base(a); d=(b-ctr)*np.array((1,1,0)); r=np.linalg.norm(d); d=d/max(r,1e-6); rr=r+flare*u**p*(ell[0]*d[0]**2+ell[1]*d[1]**2)+amp*u*np.cos(folds*a+ph); z=z0+(z1-z0)*u; bz=c.B.at(np.arctan2(d[0],-d[1]),max(z,.80)); rr=max(rr,np.linalg.norm((bz-ctr)[:2])+clear)
            if hem: z+=hem(a,j)*u**3
            row.append((ctr[0]+d[0]*rr,ctr[1]+d[1]*rr,z))
        G.append(row)
    G=np.array(G); c_=C if C is not None else [np.array((0,.5,.42*max(0,-np.cos(folds*(-np.pi+2*np.pi*j/n)+ph))*(i/(m-1)) if amp>.004 else 0,1)) for i in range(m) for j in range(n)]
    loft(c.P,G,mat,w or (lambda p_:c.R.skirt(p_)),closed=a0 is None,inner=inner,C=c_,outward=None); return G
def fur(c,pts,r,Wf,mat='Fluff',closed=True,n=7,seed=0,flat=1.15,side=None):
    k=len(pts); rng=np.random.default_rng(seed); tube(c.P,pts,r*(1+.16*np.sin(np.arange(k)*2.4)+rng.uniform(-.06,.06,k)),mat,[Wf(np.array(p)) for p in pts],n=n,closed=closed,flat=flat,side=side)
SLIM=[.03,.12,.25,.33,.39,.435,.55,.66,.75,.80],[.036,.036,.040,.046,.058,.062,.072,.084,.0915,.092]
SLIMT=[.03,.12,.25,.33,.435,.55,.66,.75,.80],[.044,.044,.054,.058,.061,.071,.084,.0915,.092]
ZS=[.985,.95,.91,.87,.83,.79,.752,.735,.70,.64,.57,.50,.46,.42,.37,.30,.22]
def plaid(sex):
    c=Ctx(sex); P=c.P; b=c.boy; c.neck(); sec=c.B.offset(lambda z:.013+.006*float(smf(1.08,.97,z))); S=c.top(sec,.955,1.246,'Plaid',m=11)
    f=lambda u:.011+.007*float(smf(.02,.20,u)); c.sleeves(np.r_[SL0,np.linspace(0,.225,8)],f,'Plaid'); 
    for g in(1,-1):
        A=Arm(c.J,g,f); loft(P,ringG(A.at,[.205],14).repeat(5,0)*0+np.array([[A.at(a,u,o) for a in np.linspace(-np.pi,np.pi,14,endpoint=False)] for u,o in((.200,.001),(.203,.008),(.222,.0105),(.240,.007),(.240,-.005))]),'PlaidCuff',c.R.arm)
    c.skinarm(.19); c.hands()
    # планка и пуговицы, воротник, платок на шее
    pl=lambda u,v,o:sec.at((u*2-1)*.105,.985+.225*v,o); c.patch(pl,3,9,'PlaidCuff',c.R.torso,th=.0035,outward=(0,-1,0))
    for z in(1.02,1.075,1.13): c.button(sec.at(0,z,.0040),(0,-1,.1),.0068,'Bone',c.R.torso(sec.at(0,z)))
    lapel_collar(c,sec,1.240,'Plaid'); bandana(c,sec,1.232,'Scarf2')
    for g in(1,-1): pk=lambda u,v,o:sec.at(g*(.34+.40*u),1.085+.052*v-(.009*(1-abs(u*2-1)) if v<.08 else 0),o); c.patch(pk,4,3,'Plaid',c.R.torso,th=.0050,outward=(0,-1,0))
    d=c.B.offset(lambda z:.014); T=trousers(P,d,Pch(*SLIM),ZS,'DenimDark',c.R,n=16); belt(c,sec,.968)
    for g in(1,-1): strip3(P,[d.at(g*q,z,.002) for q,z in((.62,.945),(.80,.925),(1.10,.905),(1.38,.898))],.003,'DenimLight',c.R.leg)
    boot(P,c.J,c.R,rows_tall(.335),'Boots'); legring(c,.332,0,.003,.0630,.0690,'BootsTrim',.0085,flat=2.); weld(P); bake_ao(P,[((g*.11,.0,1.14),(.03,.09,.05)) for g in(1,-1)],.45); return c
def bandana(c,sec,z,mat,tails=True):
    n=18; w=lambda p:one('Neck')*.35+one('Chest')*.65; tube(c.P,[sec.at(a,z-.016*np.cos(a)-.004,.010+.003*np.sin(a*5)) for a in np.linspace(-np.pi,np.pi,n,endpoint=False)],.0135*(1+.10*np.sin(np.arange(n)*1.9)),mat,[w(0)]*n,n=7,closed=True,flat=1.25,side=[(0,0,1)]*n)
    k=sec.at(0,z-.024,.018); sphere(c.P,k,.0125,mat,one('Chest'),n=7,m=4)
    if tails:
        for g,l in((1,.062),(-1,.075)): lock(c.P,[k,k+np.array((g*.016,-.004,-l*.45)),sec.at(g*.30,z-.030-l,.014)],[.012,.036,.010],[.010,.009,.004],[(1,0,g*.5)]*3,mat,[one('Chest')]*3,n=6)
def dress(sex):
    if sex=='boy': return linen()
    c=Ctx(sex); P=c.P; sec=c.B.offset(lambda z:.009); c.neck(); S=c.top(sec,.96,1.225,'Dress',m=9)
    f=lambda u:.012+.026*float(np.sin(np.pi*np.clip((u+.03)/.115,0,1)))**.8; c.sleeves(np.r_[SL0,np.linspace(0,.080,6)],f,'Dress',n=16); c.cuff(.080,lambda u:.009,'Linen',r=.0065,flat=1.7); c.skinarm(.04); c.hands()
    # отложной круглый воротничок
    for g in(1,-1):
        G=[[sec.at(g*(.10+q*2.93),1.226+dz-(.030*np.sin(np.pi*min(1,q*1.0+.12))**.5 if k==2 else 0),o) for q in np.linspace(0,1,11)] for k,(dz,o) in enumerate(((.010,.0),(.012,.008),(-.006,.013)))]; loft(P,G,'Linen',lambda p:one('Chest'),closed=False,outward=None,inner=.003)
    c.button(sec.at(0,1.196,.004),(0,-1,.2),.008,'Brass',one('Chest'))
    # юбка: складки, белая кайма
    base=lambda a:sec.at(a,.968,.001); hz=.500; G=skirt(c,base,.972,hz,.150,'Dress',n=40,m=8,folds=10,amp=.017,p=.80)
    e=G[-1]; ctr=e.mean(0); out=lambda q,k:q+nz((q-ctr)*np.array((1,1,0)))*k
    loft(P,[[out(G[-2][j]*(1-t)+q*t,.0035) for j,q in enumerate(e)] for t in(.62,.70,.86,1.0)]+[[out(q,-.004) for q in e]],'Linen',lambda p:c.R.skirt(p))
    # пояс с бантом сзади
    c.ringz(sec,.972,'Sash',r=.0125,flat=1.7,off=.002,n=26); k=sec.at(np.pi,.972,.016); w=c.R.torso(k)
    for g in(1,-1): lock(P,[k,k+np.array((g*.035,.016,.022)),k+np.array((g*.075,.012,.006)),k+np.array((g*.040,.016,-.014)),k],[.014,.034,.036,.030,.012],[.010]*5,[(0,.3,1)]*5,'Sash',[w]*5,n=6); lock(P,[k,k+np.array((g*.022,.030,-.070)),k+np.array((g*.045,.060,-.165))],[.016,.036,.030],[.008,.007,.005],[(1,0,0)]*3,'Sash',[w,c.R.skirt(k+np.array((0,0,-.07))),c.R.skirt(k+np.array((0,0,-.165)))],n=6)
    sphere(P,k+np.array((0,.004,0)),.014,'Sash',w,n=7,m=4)
    # ромашки по всему платью, как на картинке в лавке
    for i,(row,k,sh) in enumerate(((1,8,0),(2,9,.5),(3,10,0),(4,11,.5),(5,12,0))):
        for j in range(k):
            x=((j+sh)/k*40+(i*1.7))%40; j0=int(x); t=x-j0; q=G[row][j0]*(1-t)+G[row][(j0+1)%40]*t; daisy(c,out(q,.003),nz((q-ctr)*np.array((1,1,0))),.0225,c.R.skirt(q),n_=5,eye='Sash')
    for ph,z in((.35,1.13),(-.45,1.09),(.0,1.045),(.75,1.05),(-.95,1.15),(-.9,1.02),(np.pi-.5,1.13),(np.pi+.45,1.09),(np.pi,1.03),(np.pi+.9,1.04),(np.pi-.95,1.05)):
        q=sec.at(ph,z,.002); daisy(c,q,sec.nrm(ph,z),.0185,c.R.torso(q),n_=5,eye='Sash')
    for g in(1,-1):
        for a_,u in((-.5,.030),(.7,.045),(1.9,.02),(-1.7,.04)):
            A=Arm(c.J,g,f); q=A.at(a_,u,.001); daisy(c,q,nz(A.at(a_,u,.02)-q),.017,c.R.arm(q),n_=5,eye='Sash')
    # панталончики, ноги, носочки, башмачки
    trousers(P,c.B.offset(.004),Pch([.45,.52,.62,.75,.8],[.076,.077,.080,.086,.088]),[.95,.89,.83,.79,.752,.735,.70,.64,.58,.52],'DressShade',c.R,n=14); legskin(c,.66,.12)
    boots_ankle(c); legring(c,.186,0,.002,.0445,.048,'Linen',.0085,flat=1.7); weld(P); bake_ao(P,[((g*.081,-.0,.60),(.09,.09,.10)) for g in(1,-1)],.5); return c
def linen():
    c=Ctx('boy'); P=c.P; sec=c.B.offset(lambda z:.016+.008*float(smf(1.1,.93,z))); c.neck(); C=None
    S=c.top(sec,.868,1.244,'Linen',m=13,inner=.004,w=lambda p:c.R.torso(p) if p[2]>.93 else c.R.skirt(p,z0=.95,z1=.80,mx=.30))
    f=lambda u:.013+.013*float(smf(0,.17,u)); c.sleeves(np.r_[SL0,np.linspace(0,.180,7)],f,'Linen',n=16)
    for g in(1,-1): A=Arm(c.J,g,f); loft(P,np.array([[A.at(a,u,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for u,o in((.160,.001),(.163,.007),(.180,.009),(.196,.006),(.196,-.006))]),'LinenCuff',c.R.arm)
    c.skinarm(.13); c.hands()
    # разрез со шнуровкой, стойка
    v=lambda u,vv,o:sec.at((u*2-1)*(.03+.20*vv),1.135+.105*vv,o); c.patch(v,4,5,'Skin',c.R.torso,th=.0022,outward=(0,-1,0))
    for g in(1,-1): strip3(P,[sec.at(g*(.05+.20*t),1.133+.108*t,.004) for t in np.linspace(0,1,6)],.0055,'LinenCuff',c.R.torso,flat=1.6)
    for z in(1.150,1.172,1.194):
        k=.06+.20*(z-1.133)/.108
        for g in(1,-1): strip3(P,[sec.at(-g*k,z,.008),sec.at(0,z+.010,.011),sec.at(g*k,z+.020,.008)],.0024,'Rope',c.R.torso,n=4)
    G=[[sec.at(a,1.243+dz,o) for a in np.linspace(.27,2*np.pi-.27,20)] for dz,o in((-.004,.004),(.020,.001),(.026,-.002),(.010,-.007))]; loft(P,G,'LinenCuff',lambda p:one('Chest')*.7+one('Neck')*.3,closed=False,outward=None)
    d=c.B.offset(.016); T=trousers(P,d,Pch([.1,.25,.435,.55,.66,.75,.80],[.070,.071,.074,.081,.088,.091,.091]),[.98,.95,.91,.87,.83,.79,.752,.735,.70,.64,.57,.50,.46,.42,.37,.31,.275],'Sand',c.R,n=16)
    for sg in(1,-1): loft(P,[[T[sg].at(a,z,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for z,o in((.300,-.003),(.305,.006),(.295,.0105),(.265,.011),(.255,.007),(.257,-.004),(.28,-.008))],'SandLight',c.R.leg)
    for g in(1,-1): strip3(P,[sec.at(a,z,.0045) for a,z in((g*.50,.935),(g*.50,1.0),(g*.54,1.10),(g*.66,1.18))],.0085,'Sash',c.R.torso,flat=1.6,side=[(1,0,0)]*4) if False else None
    legskin(c,.40,.08); boot(P,c.J,c.R,[(.0,.049,-.158,.063),(.022,.053,-.166,.067),(.048,.052,-.156,.064),(.070,.049,-.118,.060),(.086,.045,-.070,.057)],'Canvas'); legring(c,.086,0,-.004,.0445,.062,'LinenCuff',.005,flat=1.4)
    weld(P); bake_ao(P,[((g*.12,.0,1.14),(.03,.09,.05)) for g in(1,-1)]+[((g*.081,0,.255),(.07,.07,.03)) for g in(1,-1)],.45); return c
def rider(sex):
    c=Ctx(sex); P=c.P; b=c.boy; c.neck(mat='Linen',z1=1.300); c.neck(); sec=c.B.offset(lambda z:.019 if b else .018); shirt=c.B.offset(.008)
    c.top(shirt,1.06,1.250,'Linen',m=7)
    # полы: от плеч до пояса с вырезом, ниже раскрываются
    op=lambda z:.09+.62*float(smf(1.10,1.235,z)); Z=np.linspace(1.250,.965,11); G=[[sec.at(op(z)*np.sign(1)+(2*np.pi-2*op(z))*j/27,z) for j in range(28)] for z in Z]; loft(P,G,'Coat_',c.R.torso,closed=False,inner=.004)
    # перекрытие спереди
    ov=lambda u,v,o:sec.at(-.13+.30*u-.0*v,.968+.140*v,o+.001); c.patch(ov,4,5,'Coat_',c.R.torso,th=.0045,outward=(0,-1,0))
    a0=lambda u:.10+1.05*u**1.3; base=lambda a:sec.at(a,.972,.001); skirt(c,base,.975,.665,.062,'Coat_',n=34,m=7,folds=6,amp=.007,p=.85,a0=a0,inner=.006,w=lambda p:c.R.skirt(p,z0=.95,z1=.72,mx=.72))
    c.ringz(sec,.974,'CoatDark',r=.0045,flat=2.2,off=.0035,n=28)
    f=lambda u:.012+.004*float(smf(.0,.3,u)); c.sleeves(np.r_[SL0,np.linspace(0,.415,11)],f,'Coat_'); 
    for g in(1,-1): A=Arm(c.J,g,f); loft(P,np.array([[A.at(a,u,o) for a in np.linspace(-np.pi,np.pi,14,endpoint=False)] for u,o in((.365,.001),(.367,.006),(.395,.008),(.424,.009),(.426,-.004))]),'CoatDark',c.R.arm)
    c.hands('Glove',scale=1.12)
    # лацканы, шейный платок, пуговицы
    for g in(1,-1):
        L=[[sec.at(g*(op(z)+(0 if k==0 else (.44*np.sin(np.pi*min(1,(z-1.085)/.150))**.8 if k==2 else .22*np.sin(np.pi*min(1,(z-1.085)/.150))**.8))),z,o) for z in np.linspace(1.086,1.234,9)] for k,o in((0,.001),(1,.009),(2,.004))]; loft(P,L,'CoatDark',c.R.torso,closed=False,outward=(0,-1,0),inner=.002)
        for z in(.995,1.035,1.075): q=sec.at(g*.20,z,.0065); c.button(q,sec.nrm(g*.20,z),.0085,'Brass',c.R.torso(q))
    G=[[sec.at(a,1.248+dz,o) for a in np.linspace(.55,2*np.pi-.55,20)] for dz,o in((-.004,.002),(.018,.001),(.020,.008),(-.010,.012))]; loft(P,G,'CoatDark',lambda p:one('Chest')*.8+one('Neck')*.2,closed=False,outward=None)
    k=shirt.at(0,1.232,.012); tube(P,[shirt.at(a,1.262-.012*np.cos(a),.004) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)],.011,'Linen',[one('Neck')*.5+one('Chest')*.5]*16,n=6,closed=True,flat=1.4,side=[(0,0,1)]*16)
    for g,l in((1,.075),(-1,.092)): lock(P,[k,k+np.array((g*.012,-.007,-l*.45)),k+np.array((g*.014,-.004,-l))],[.016,.038,.026],[.014,.012,.006],[(1,0,0)]*3,'Linen',[one('Chest')]*3,n=6)
    sphere(P,k+np.array((0,-.008,-.003)),.012,'Brass',one('Chest'),n=8,m=5)
    trousers(P,c.B.offset(.011),Pch(*SLIM),ZS,'Breeches',c.R,n=16); boot(P,c.J,c.R,rows_tall(.375),'BootsBlack'); legring(c,.352,0,.003,.0635,.0690,'BootsTrim',.0120,flat=2.6)
    weld(P); bake_ao(P,[((g*.11,.0,1.14),(.03,.09,.05)) for g in(1,-1)]+[((0,0,.70),(.12,.12,.10))],.4); return c
def tree(sex):
    c=Ctx(sex); P=c.P; b=c.boy; c.neck(); sec=c.B.offset(.013); c.top(sec,.93,1.250,'PineDark',m=8)
    f=lambda u:.011+.006*float(smf(.1,.4,u)); c.sleeves(np.r_[SL0,np.linspace(0,.405,10)],f,'PineDark'); c.hands()
    for g in(1,-1): A=Arm(c.J,g,f); fur(c,[A.at(a,.405,.002) for a in np.linspace(0,2*np.pi,14,endpoint=False)],.0125,c.R.arm,seed=3)
    k=1.06 if b else 1.; zig=lambda a,j,d=.030:(-d if j%4==0 else (d*.55 if j%4==2 else -d*.15)); n=44; m1='Pine'; tiers=[]
    def capew(p):
        x=abs(p[0]); a=float(smf(.10,.20,x))*.42; sd='.L' if p[0]>0 else '.R'; return one('Chest')*(1-a)+one('UpperArm'+sd)*a
    e=lambda rx,ry,z,y=0.:(lambda a:np.array((np.sin(a)*rx,y-np.cos(a)*ry,z)))
    tiers.append(skirt(c,e(.158*k,.128,.925),.925,.560,.150,'Pine',n=n,m=6,folds=11,amp=.012,hem=zig,p=.75,ell=(1.05,.95)))
    tiers.append(skirt(c,e(.130*k,.112,1.135),1.120,.835,.118,'PineMid',n=n,m=6,folds=11,amp=.010,hem=zig,p=.8,ell=(1.1,.9),w=lambda p:c.R.skirt(p,z0=.95,z1=.75,mx=.55)))
    tiers.append(skirt(c,e(.058,.050,1.262),1.262,1.075,.150,'Pine',n=n,m=6,folds=11,amp=.008,hem=lambda a,j:zig(a,j,.024),p=.62,ell=(1.16*k,.62),w=capew))
    wf=[lambda p:c.R.skirt(p),lambda p:c.R.skirt(p,z0=.95,z1=.75,mx=.55),capew]; B=['BallRed','Brass','BallBlue','BallRed','BallCream']
    for t,(G,w) in enumerate(zip(tiers,wf)):
        ctr=G[-1].mean(0)
        for q,j in enumerate(range(2*(t%2),n,8 if t<2 else 8)):  # шарики под зубцами
            jj=(j-j%4)%n; p=G[-1][jj]; d=nz((p-ctr)*np.array((1,1,0))); r=[.024,.022,.018][t]; s=p+d*.006+np.array((0,0,-.012)); sphere(P,s,r,B[(q+t*2)%5],w(p),n=10,m=6); 
        # гирлянда волной
        i0=3 if t<2 else 3; pts=[]; 
        for j in range(0,n):
            q=G[i0][j]*(.5+.5*np.cos(j*2*np.pi/11))+G[i0-1][j]*(.5-.5*np.cos(j*2*np.pi/11)); d=nz((q-ctr)*np.array((1,1,0))); pts.append(q+d*.009+np.array((0,0,.004)))
        tube(P,pts,.0068*(1+.22*np.cos(np.arange(n)*np.pi)),'Brass_',[w(p) for p in pts],n=5,closed=True)
    d=c.B.offset(.010); trousers(P,d,Pch(*SLIMT),ZS+[.16,.125],'Trunk',c.R,n=14); boots_ankle(c,'Trunk2','Trunk'); weld(P); bake_ao(P,[((0,0,.62),(.13,.13,.12))],.5); return c
def winter(sex):
    c=Ctx(sex); P=c.P; b=c.boy; c.neck(); sec=c.B.offset(lambda z:.024+.004*float(smf(1.0,1.1,z))); c.top(sec,.965,1.246,'CoatRed',m=11)
    base=lambda a:sec.at(a,.972,.0); G=skirt(c,base,.978,.565,.118,'CoatRed',n=36,m=7,folds=8,amp=.012,p=.85)
    f=lambda u:.017+.006*float(smf(.1,.35,u)); c.sleeves(np.r_[SL0,np.linspace(0,.390,10)],f,'CoatRed',n=16)
    for g in(1,-1): A=Arm(c.J,g,f); fur(c,[A.at(a,.392,.004) for a in np.linspace(0,2*np.pi,14,endpoint=False)],.0185,c.R.arm,seed=1,flat=1.25,side=[(1,0,0)]*14)
    e=G[-1]; fur(c,[p+np.array((0,0,.012)) for p in e],.0235,lambda p:c.R.skirt(p),seed=2,flat=1.2,side=[(0,0,1)]*36)
    # опушка по борту
    fr=[sec.at(.0,z,.004) for z in np.linspace(1.225,.985,9)]; j0=18; fr+=[G[i][j0]+np.array((0,-.004,0)) for i in range(1,7)]
    fur(c,fr,.0155,lambda p:c.R.torso(p) if p[2]>.93 else c.R.skirt(p),closed=False,flat=1.35,side=[(1,0,0)]*len(fr),seed=5)
    fur(c,[sec.at(a,1.248-.016*np.cos(a),.010) for a in np.linspace(-np.pi,np.pi,20,endpoint=False)],.0235,lambda p:one('Chest')*.75+one('Neck')*.25,seed=6,flat=1.1)
    # узор на поясе, кушак
    c.ringz(sec,.976,'Sash_',r=.0135,flat=1.8,off=.003,n=28); q=sec.at(.55,.970,.018); w=c.R.torso(q)
    for dx,l in((.0,.15),(.022,.12)): lock(P,[q+np.array((dx,0,0)),q+np.array((dx*1.5+.006,-.018,-l*.5)),q+np.array((dx*1.8+.010,-.044,-l))],[.016,.024,.026],[.008,.006,.005],[(1,0,0)]*3,'Sash_',[w,c.R.skirt(q-np.array((0,0,l*.5))),c.R.skirt(q-np.array((0,0,l)))],n=6)
    for g in(1,-1):
        for z in(1.03,1.09,1.15): q=[sec.at(g*t,z+.004*np.sin(t*20),.003) for t in np.linspace(.14,.42,4)]; strip3(P,q,.0045,'Sash_',c.R.torso,flat=1.2); sphere(P,q[-1],.0085,'Brass',c.R.torso(q[-1]),n=7,m=4)
    c.hands('Mitten',scale=1.20,x0=-.03); trousers(P,c.B.offset(.012),Pch(*SLIM),ZS,'DenimDark',c.R,n=14)
    boot(P,c.J,c.R,[(.0,.053,-.158,.068),(.024,.058,-.168,.073),(.056,.058,-.160,.071),(.086,.055,-.130,.068),(.112,.052,-.090,.065),(.145,.051,-.068,.064),(.21,.0560,-.063,.070),(.28,.0610,-.065,.074),(.345,.0640,-.067,.075)],'Felt',sole='BootsTrim'); 
    weld(P); bake_ao(P,[((0,0,.60),(.13,.13,.10))]+[((g*.12,.0,1.13),(.03,.09,.05)) for g in(1,-1)],.45); return c
WEAR=dict(overalls=overalls,plaid=plaid,dress=dress,rider=rider,tree=tree,winter=winter)
