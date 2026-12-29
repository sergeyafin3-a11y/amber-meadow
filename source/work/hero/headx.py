# голова героя: профиль сечениями, все ползунки лица это параметры построения
from geo import *
SL=['face','jaw','cheeks','nose','nose_up','eyes','eyes_tilt','mouth','brows']
WT=[(0,.02),(.012,.075),(.03,.112),(.06,.150),(.10,.193),(.15,.238),(.20,.277),(.26,.318),(.33,.357),(.40,.383),(.48,.398),(.56,.402),(.64,.397),(.72,.376),(.80,.332),(.87,.268),(.93,.194),(.97,.122),(.99,.065),(1.,.003)]
FT=[(0,.262),(.012,.290),(.03,.314),(.06,.332),(.10,.337),(.15,.334),(.20,.338),(.26,.345),(.33,.352),(.40,.355),(.48,.362),(.56,.372),(.64,.372),(.72,.354),(.80,.310),(.87,.250),(.93,.180),(.97,.112),(.99,.06),(1.,.003)]
BT=[(0,-.235),(.012,-.205),(.03,-.165),(.06,-.105),(.10,-.03),(.15,.06),(.20,.145),(.26,.235),(.33,.310),(.40,.360),(.48,.396),(.56,.413),(.64,.408),(.72,.382),(.80,.332),(.87,.265),(.93,.190),(.97,.118),(.99,.062),(1.,.003)]
class Headx:
    def __init__(s,c,H,sex='girl',**p):
        """c: точка на оси черепа на уровне середины высоты; H: подбородок-макушка"""
        s.H=H; s.k=H/.25; s.c=np.array(c,float); s.sex=sex; s.p={k:float(p.get(k,0)) for k in SL}; s.p0=p; s.zb=s.c[2]-H*.5
        boy=sex=='boy'; wt=np.array(WT); ft=np.array(FT); 
        if boy: wt[:,1]+=.020*np.exp(-((wt[:,0]-.10)/.09)**2); ft[:,1]+=.008*np.exp(-((ft[:,0]-.05)/.06)**2)
        s.w=Pch(wt[:,0],wt[:,1]); s.f=Pch(ft[:,0],ft[:,1]); s.b=Pch(BT and np.array(BT)[:,0],np.array(BT)[:,1])
        t=np.array([1,.988,.965,.93,.885,.83,.77,.71,.655,.61,.57,.53,.49,.455,.42,.385,.35,.322,.298,.275,.25,.225,.20,.175,.15,.125,.10,.075,.05,.028,.012,0]); n=36
        ph=[np.pi*(.44*u+.56*u**3) for u in (np.arange(n)/n)*2-1]
        V=[];
        for tt in t:
            for q in ph: V.append(s.base(q,tt))
        s.t=t; s.n=n; V=np.array(V); s.V0=V.copy(); V=s.warp(V); r=len(t); F=[]
        for i in range(r-1):
            for j in range(n): F.append((i*n+j,(i+1)*n+j,(i+1)*n+(j+1)%n,i*n+(j+1)%n))
        F.append(tuple(range((r-1)*n+n-1,(r-1)*n-1,-1))) 
        f=F[n*12+n//2]; 
        if np.dot(np.cross(V[f[2]]-V[f[0]],V[f[3]]-V[f[1]]),V[list(f)].mean(0)-np.array((0,0,.5)))<0: F=[f[::-1] for f in F]
        s.F=F; s.L=V; s.V=s.world(V); s.W=[one('Head')]*len(V); N=normals(s.V,F); s.N=N; s.S=Surf(s.V,F,np.array(s.W),N)
        X=s.V0; bl=np.exp(-((abs(X[:,0])-.225)**2/.085**2+(X[:,2]-.275)**2/.060**2))*(X[:,1]<0)*.95+.55*np.exp(-(X[:,0]**2/.045**2+(X[:,2]-.29)**2/.045**2))*(X[:,1]<-.2)
        ao=.55*(1-smf(-.0,.09,X[:,2]))*(X[:,1]>-.30)+.45*np.exp(-((X[:,2]-.02)/.05)**2)*(X[:,1]>-.2)
        s.C=np.c_[np.clip(bl,0,1),np.full(len(X),.5),np.clip(ao,0,1),np.ones(len(X))]
    def world(s,V): V=np.asarray(V,float); return np.c_[V[:,0]*s.H+s.c[0],V[:,1]*s.H+s.c[1],V[:,2]*s.H+s.zb]
    def base(s,phi,t):
        P=s.p; w,f,b=float(s.w(t)),float(s.f(t)),float(s.b(t)); g=float(np.interp(t,[0,.45,.62,.8],[1,1,.45,0])); w*=1+.13*P['face']*g+.24*P['jaw']*np.exp(-((t-.09)/.10)**2); f*=1+.035*P['face']*g*(-1)*0
        sn,cs=np.sin(phi),np.cos(phi); e=2.35 if cs>0 else 2.05; q=2/e
        return np.array((np.sign(sn)*abs(sn)**q*w,(-f if cs>0 else b)*abs(cs)**q,t))
    def warp(s,V):
        V=V.copy(); P=s.p; X=V.copy(); X[:,0]=abs(X[:,0]); sg=np.sign(V[:,0]); 
        def bump(c,r,d,v): g=np.exp(-(((X-np.array(c))/np.array(r))**2).sum(1))*d; V[:]+=np.c_[sg*v[0]*g,v[1]*g,v[2]*g]
        low=1-smf(.0,.34,X[:,2]); V[:,2]+=-(.030*(-P['face'])+.022*P['jaw'])*low+0.0   # вытянуть или укоротить низ
        bump((.0,-.33,.045),(.12,.14,.07),.030+.022*P['jaw'],(0,-1,-.1))           # подбородок
        bump((.235,-.26,.265),(.115,.17,.095),.022+.052*P['cheeks'],(.65,-.75,.05))    # щёки
        if P['cheeks']<0: bump((.24,-.24,.20),(.09,.16,.07),-.030*P['cheeks'],(-.8,.5,0)); bump((.27,-.22,.33),(.09,.15,.05),-.022*P['cheeks'],(.8,-.5,.1)) # скулы
        bump((.158,-.33,.420),(.095,.14,.085),.020,(0,1,0))                          # глазницы
        n=P['nose']; u=P['nose_up']; r=1+.44*n; zc=.288+.026*u
        bump((0,-.36,zc),(.040*r,.20,.040*r),.064*(1+.60*n),(0,-1,.14+.45*u))         # кончик
        bump((.036*r,-.35,zc-.014),(.022*r,.18,.022*r),.020*(1+.7*n),(.55,-.8,.1))     # крылья
        bump((0,-.36,.375),(.034*(1+.2*n),.20,.075),.018*(1+.3*n)-.016*u,(0,-1,0))    # спинка
        bump((0,-.34,.170),(.085,.14,.036),.012+.010*P['mouth'],(0,-1,0))              # губы
        bump((0,-.34,.118),(.09,.14,.022),-.010,(0,-1,0))
        return V
    def pt(s,x,z,off=0):
        """точка лица спереди, в долях высоты: x вбок, z от подбородка"""
        o=np.array((x*s.H+s.c[0],s.c[1]-s.H*1.5,z*s.H+s.zb)); h=s.S.ray(o,(0,1,0)); return h[0]+h[1]*off*s.H,h[1]
    # старый интерфейс для причёсок и шляп: единицы головы .25 м
    def at(s,x,z,off=0): return s.pt(x*4,z*4+.5,off*4)
    def out(s,phi,th,off):
        d=np.array((np.sin(th)*np.sin(phi),-np.sin(th)*np.cos(phi),np.cos(th))); q,n,_=s.S.ray(s.c+d*s.H*1.6,-d); return q+nz(d)*off*s.k
    # ---- черты
    def eyes(s,P):
        p=s.p; es=1+.20*p['eyes']; tl=.02+.17*p['eyes_tilt']; b=s.sex=='boy'; cx,cz=.168,.405; ex,ez=.088*es,.096*es*(.93 if b else 1); nu,nv=11,10
        for sg in(1,-1):
            G=[];C=[]
            for v in np.linspace(-1,1,nv):
                for u in np.linspace(-1,1,nu):
                    lx,lz=u*1.42*ex,(v*1.3+.12)*ez; x=cx+lx*np.cos(tl)-lz*np.sin(tl); z=cz+lx*np.sin(tl)+lz*np.cos(tl); e2=max(0,1-max(abs(u),abs(v))**4); G.append(s.pt(sg*x,z,.0035+.006*(1-u*u)*(1-v*v))[0]); C.append((u*.5+.5,v*.5+.5,1. if sg>0 else 0.,1.))
            loft(P,np.array(G).reshape(nv,nu,3),'EyePaint',[one('Head')]*(nu*nv),C=[np.array(c) for c in C],closed=False,outward=(0,-1,0))
    def fstrip(s,P,pts,w,off,mat,ctr=0.):
        """лента по лицу; 3 вершины поперёк"""
        G=[];n=len(pts)
        for i in range(n):
            a=np.array(pts[max(i-1,0)]);b=np.array(pts[min(i+1,n-1)]); t=(b-a)/max(np.linalg.norm(b-a),1e-9); nn=np.array((-t[1],t[0]))
            for q,o in((-.5,.2),(0,1),(.5,.2)): x,z=np.array(pts[i])+nn*w[i]*(q+ctr); G.append(s.pt(x,z,off*o)[0])
        loft(P,np.array(G).reshape(n,3,3),mat,[one('Head')]*(n*3),closed=False,outward=(0,-1,0))
    def brows(s,P):
        p=s.p; b=s.sex=='boy'; m=(1.25 if b else .92)*(1+.55*p['brows']); up=.010*p['brows']*0+.6*.086*.20*p['eyes']; a=np.linspace(0,1,8)
        for sg in(1,-1):
            pts=[(sg*(.075+.170*q),.560+up+(.024 if not b else .014)*np.sin(np.pi*(q*.78+.10))-(.012 if b else .016)*q+.02*p['eyes_tilt']*(q-.4)) for q in a]
            s.fstrip(P,pts,np.array([.014,.0215,.0235,.0225,.020,.0165,.0115,.0035])*m,.0055,'Brow')
    def mouth(s,P):
        p=s.p; w=.082*(1+.16*p['mouth']); L=1+.62*p['mouth']; a=np.linspace(-1,1,13); zc=.170; cv=lambda x:-.016*(1-x*x)+.006*abs(x)**2.5
        # губы мягким цветом, поверх линия улыбки
        up=np.array([.018*L*(1-x*x)**.7*(1-.35*np.exp(-(x/.16)**2)) for x in a]); lo=np.array([.026*L*(1-x*x)**.6 for x in a]); G=[]
        for k in(-1,-.5,0,.5,1):
            for x,u,l in zip(a,up,lo): G.append(s.pt(x*w*.90,zc+cv(x)+(k*u if k>0 else k*l),.0022+.004*(1-abs(k)))[0])
        loft(P,np.array(G).reshape(5,13,3),'Lips',[one('Head')]*65,closed=False,outward=(0,-1,0))
        s.fstrip(P,[(x*w,zc+cv(x)) for x in a],np.array([.004,.0075,.0085,.0085,.0088,.0095,.010,.0095,.0088,.0085,.0085,.0075,.004]),.0085,'Mouth')
    def nose(s,P):
        p=s.p; r=1+.44*p['nose']; zc=.288+.026*p['nose_up']; a=np.linspace(-1,1,7); s.fstrip(P,[(x*.028*r,zc-.034*r+.006*abs(x)**2) for x in a],np.array([.002,.006,.0075,.008,.0075,.006,.002])*r,.003,'NoseLine')
    def ears(s,P):
        z0=.365
        for sg in(1,-1):
            a=s.base(np.pi*.53,z0); c=np.array((a[0]-.014,.050,z0)); G=[];C=[];n=12
            prof=[(.35,-.02,.0),(.88,.020,.1),(1.02,.050,.35),(.96,.066,.25),(.74,.058,.55),(.52,.038,.75),(.15,.034,.55)]
            for r,o,bl in prof:
                for q in np.linspace(0,2*np.pi,n,endpoint=False):
                    cy,cz=np.cos(q),np.sin(q); sh=1+.22*max(0,cz)*1; y=.062*r*cy*sh; z=.092*r*cz-(.0 if cz>0 else .01*r); G.append(np.array((sg*(c[0]+o+.028*y/.062*max(r,.3)),c[1]+y,c[2]+z))); C.append(np.array((bl*.8,.5,.35*(r<.8),1)))
            loft(P,s.world(G).reshape(len(prof),n,3),'Skin',[one('Head')]*(n*len(prof)),C=C,cap=(False,True))
    def freckles(s,P):
        for x,z,r in((.085,.318,.0072),(.130,.335,.0060),(.155,.298,.0075),(.195,.322,.0062),(.225,.292,.0068),(.115,.285,.0060),(.185,.268,.0058),(.030,.345,.0055),(.262,.325,.0054),(.0,.362,.0046)):
            for sg in(1,-1) if x>0 else(1,):
                jz=.006*np.sin(x*90+sg); V=[s.pt(sg*x,z+jz,.0034)[0]]+[s.pt(sg*x+r*np.cos(q)*1.1,z+jz+r*np.sin(q),.0028)[0] for q in np.linspace(0,2*np.pi,6,endpoint=False)]
                F=[(0,1+j,1+(j+1)%6) for j in range(6)]; n=np.cross(V[1]-V[0],V[2]-V[0]); F=F if n[1]<0 else [f[::-1] for f in F]; add(P,V,F,'Freckle',[one('Head')]*7,col(7))
    def build(s):
        P=part(); add(P,s.V,s.F,'Skin',s.W,s.C); s.ears(P); s.eyes(P); s.brows(P); s.mouth(P); s.nose(P); Q=part(); s.freckles(Q); return P,Q
def head_parts(c,H,sex):
    h=Headx(c,H,sex); P,Q=h.build(); P['keys']={};Q['keys']={}
    for k in SL:
        for v,sf in((1,'_p'),(-1,'_n')):
            a,b=Headx(c,H,sex,**{k:v}).build(); assert len(a['V'])==len(P['V']); P['keys'][k+sf]=np.array(a['V'])
            if k in('face','jaw','cheeks','nose','nose_up'): Q['keys'][k+sf]=np.array(b['V'])
    # нормали лица мягче, чем форма: тень на лице чище
    N=normals(np.array(P['V']),P['F']); n0=len(h.V); X=h.V0; E=nz_rows(np.c_[X[:,0]/.40**2,X[:,1]/.42**2,(X[:,2]-.48)/.62**2]); fr=(1-smf(-.05,.12,X[:,1]))*smf(.03,.14,X[:,2]); m=(fr*.62)[:,None]; N[:n0]=nz_rows(N[:n0]*(1-m)+E*m); P['N']=N
    return h,P,Q
def nz_rows(a): return a/np.maximum(np.linalg.norm(a,axis=1),1e-9)[:,None]
