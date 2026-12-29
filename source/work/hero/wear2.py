# вторая коллекция: свитер, жилет, юбка/шорты, пончо, плащ, джинсовка, вышитый сарафан/рубаха
from wear import *
def full(c,u1,off,mat,n=14): c.sleeves(np.r_[SL0,np.linspace(0,u1,10)],off,mat,n=n)
def jeans(c,mat='DenimDark',off=.014,tall=True):
    P=c.P; d=c.B.offset(off)
    if tall: trousers(P,d,Pch(*SLIM),ZS,mat,c.R,n=16); return d
    T=trousers(P,d,Pch(*SLIMT),ZS+[.17,.135],mat,c.R,n=16)
    for sg in(1,-1): loft(P,[[T[sg].at(a,z,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for z,o in((.170,-.003),(.175,.005),(.165,.009),(.137,.010),(.128,.006),(.130,-.005))],mat+'L',c.R.leg)
    return d
def seams(c,d,mat):
    for g in(1,-1): strip3(c.P,[d.at(g*q,z,.002) for q,z in((.62,.945),(.80,.925),(1.10,.905),(1.38,.898))],.003,mat,c.R.leg)
def end(c,k=.45):
    weld(c.P); bake_ao(c.P,[((g*.11,.0,1.14),(.03,.09,.05)) for g in(1,-1)],k); return c
def rolled(c,f,mat,u=.200):
    for g in(1,-1): A=Arm(c.J,g,f); loft(c.P,np.array([[A.at(a,q,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for q,o in((u,.001),(u+.003,.007),(u+.02,.009),(u+.036,.006),(u+.036,-.006))]),mat,c.R.arm)
def zigzag(c,sec,z,h,k,mat,r=.0042,off=.004):
    A=np.linspace(-np.pi,np.pi,k*2,endpoint=False); strip3(c.P,[sec.at(a,z+(h if i%2 else -h),off) for i,a in enumerate(A)],r,mat,c.R.torso,closed=True,flat=1.3,side=[(0,0,1)]*len(A))
def dots(c,sec,z,k,mat,r=.0065,ph=0.):
    for i in range(k): q=sec.at(-np.pi+2*np.pi*(i+ph)/k,z,.003); sphere(c.P,q,r,mat,c.R.torso(q),n=6,m=3)
def heart(c,sec,z,s,mat,a0=0.):
    q=[(0,-1.0),(-.62,-.38),(-1,.25),(-.82,.72),(-.42,.84),(0,.50),(.42,.84),(.82,.72),(1,.25),(.62,-.38)]; w=c.R.torso(sec.at(a0,z)); r=sec.at(a0,z); R0=np.hypot(r[0],r[1])
    V=[sec.at(a0,z+.05*s,.0075)]+[sec.at(a0+x*s/R0,z+y*s,.0045) for x,y in q]+[sec.at(a0+x*s*1.04/R0,z+y*s*1.04,-.003) for x,y in q]; n=len(q); F=[]
    for i in range(n): j=(i+1)%n; F+=[(0,1+j,1+i),(1+i,1+j,1+n+j),(1+i,1+n+j,1+n+i)]
    V=np.array(V); f=F[0]
    if np.dot(np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]]),(0,-1,0))<0: F=[g[::-1] for g in F]
    add(c.P,V,F,mat,[w]*len(V),col(len(V)))
def knit(sex):
    c=Ctx(sex); P=c.P; c.neck(); sec=c.B.offset(lambda z:.021+.006*float(smf(1.04,.95,z))); c.top(sec,.925,1.246,'Knit',m=11)
    f=lambda u:.017+.010*float(smf(.05,.34,u))-.006*float(smf(.36,.41,u)); full(c,.405,f,'Knit',16)
    c.ringz(sec,.930,'KnitTrim',r=.0135,flat=1.7,off=.0,n=30,w=lambda p:c.R.torso(np.array((p[0],p[1],.95)))); 
    c.ringz(sec,1.250,'KnitTrim',r=.0135,flat=1.25,off=-.004,n=24,dz=lambda a:-.012*max(0,np.cos(a))**2)
    c.cuff(.405,f,'KnitTrim',r=.0095,flat=2.0)
    zigzag(c,sec,1.178,.010,20,'KnitDot'); dots(c,sec,1.205,20,'KnitDot'); dots(c,sec,1.150,20,'KnitDot',ph=.5); heart(c,sec,1.055,.034,'KnitDot')
    d=jeans(c,tall=False); boots_ankle(c); return end(c)
def vest(sex):
    c=Ctx(sex); P=c.P; c.neck(); sec=c.B.offset(lambda z:.010+.006*float(smf(1.08,.97,z))); c.top(sec,.955,1.246,'Blouse',m=11)
    f=lambda u:.012+.012*float(smf(.02,.18,u)); full(c,.225,f,'Blouse',16); rolled(c,f,'LinenCuff'); c.skinarm(.19)
    lapel_collar(c,sec,1.240,'Blouse'); s2=c.B.offset(lambda z:.021+.005*float(smf(1.05,.95,z)))
    op=lambda z:.035+.50*float(smf(1.09,1.225,z))+.16*float(smf(.975,.925,z)); Z=np.linspace(1.236,.915,12)
    loft(P,[[s2.at(op(z)+(2*np.pi-2*op(z))*j/29,z,-.006*float(smf(1.2,1.24,z))) for j in range(30)] for z in Z],'Vest2',c.R.torso,closed=False,inner=.004)
    for g in(1,-1):
        strip3(P,[s2.at(g*op(z),z,.002) for z in Z],.0042,'Vest2Trim',c.R.torso,flat=1.3)
        pk=lambda u,v,o:s2.at(g*(.42+.55*u),.985+.012*v,o); c.patch(pk,4,2,'Vest2Trim',c.R.torso,th=.005,outward=(0,-1,0))
    for z in(.975,1.015,1.055,1.092): q=s2.at(-.10,z,.004); c.button(q,s2.nrm(-.10,z),.0072,'Brass',c.R.torso(q))
    bandana(c,sec,1.234,'Scarf2',tails=False); d=jeans(c,'Sand',off=.012); seams(c,d,'SandLight'); boot(P,c.J,c.R,rows_tall(.335),'Boots'); legring(c,.332,0,.003,.0630,.0690,'BootsTrim',.0085,flat=2.); return end(c)
def skirt2(sex):
    if sex=='boy': return shorts()
    c=Ctx(sex); P=c.P; c.neck(); sec=c.B.offset(lambda z:.010); c.top(sec,.955,1.246,'Blouse',m=10)
    f=lambda u:.013+.024*float(np.sin(np.pi*np.clip((u+.03)/.20,0,1)))**.8; full(c,.165,f,'Blouse',16); c.cuff(.165,lambda u:.010,'LinenCuff',r=.0075,flat=1.9); c.skinarm(.12)
    lapel_collar(c,sec,1.240,'Blouse',h=.036); k=sec.at(0,1.206,.020); w=one('Chest')
    for g in(1,-1): lock(P,[k,k+np.array((g*.020,-.005,.012)),k+np.array((g*.044,.001,.002)),k+np.array((g*.022,-.004,-.012)),k],[.008,.020,.024,.018,.008],[.007]*5,[(0,.2,1)]*5,'Sash',[w]*5,n=6); lock(P,[k,k+np.array((g*.010,-.002,-.028)),k+np.array((g*.020,.000,-.060))],[.010,.020,.016],[.006,.005,.004],[(1,0,0)]*3,'Sash',[w]*3,n=6)
    sphere(P,k+np.array((0,-.004,0)),.0095,'Sash',w,n=7,m=4)
    for z in(1.06,1.10,1.14): c.button(sec.at(0,z,.002),(0,-1,.1),.0058,'Bone',c.R.torso(sec.at(0,z)))
    base=lambda a:sec.at(a,.985,.002); G=skirt(c,base,.990,.415,.135,'Skirt2',n=44,m=9,folds=11,amp=.018,p=.85); e=G[-1]; ctr=e.mean(0); out=lambda q,k:q+nz((q-ctr)*np.array((1,1,0)))*k
    for t0,t1 in((.30,.62),(.86,.98)): loft(P,[[out(G[-2][j]*(1-t)+q*t,o) for j,q in enumerate(e)] for t,o in((t0,-.001),(t0+.02,.0035),(t1-.02,.0035),(t1,-.001))],'Skirt2Trim',lambda p:c.R.skirt(p))
    belt(c,sec,.978,'Belt',r=.0130,flat=1.8); trousers(P,c.B.offset(.004),Pch([.45,.52,.62,.75,.8],[.076,.077,.080,.086,.088]),[.95,.89,.83,.79,.752,.735,.70,.64,.58,.52],'DressShade',c.R,n=14); legskin(c,.62,.25)
    boot(P,c.J,c.R,rows_tall(.335),'Boots'); legring(c,.332,0,.003,.0630,.0690,'BootsTrim',.0085,flat=2.); return end(c)
def shorts():
    c=Ctx('boy'); P=c.P; sec,S=tee(c,'Tee2','LinenCuff'); d=c.B.offset(.015); rt=Pch([.40,.55,.66,.75,.80],[.084,.088,.091,.093,.093]); T=trousers(P,d,rt,[.995,.95,.91,.87,.83,.79,.752,.735,.70,.64,.58,.52,.485],'Skirt2',c.R,n=18)
    for sg in(1,-1): loft(P,[[T[sg].at(a,z,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for z,o in((.515,-.003),(.520,.005),(.510,.010),(.478,.011),(.470,.006),(.473,-.005))],'Skirt2Trim',c.R.leg)
    belt(c,d,.985,'Belt',r=.009); m=np.array; sx=.072
    for g in(1,-1): strap(P,S,[sec.at(g*.60,1.000,.012),sec.at(g*.60,1.10,0),sec.at(g*.72,1.195,.0),m((g*sx,-.035,1.245)),m((g*sx,.012,1.262)),m((g*sx*.85,.055,1.235)),sec.at(np.pi-g*.36,1.17,0),sec.at(np.pi-g*.10,1.08,0),sec.at(np.pi+g*.35,.995,.010)],.022,'Belt',c.R.torso,off=.008,k=20)
    legskin(c,.60,.10); boots_ankle(c); legring(c,.192,0,.002,.0455,.049,'Linen',.0105,flat=1.7); return end(c)
def poncho(sex):
    c=Ctx(sex); P=c.P; b=c.boy; c.neck(); sec=c.B.offset(lambda z:.011); c.top(sec,.955,1.246,'Blouse',m=9); f=lambda u:.012+.008*float(smf(.1,.36,u))-.005*float(smf(.37,.41,u)); full(c,.405,f,'Blouse'); c.cuff(.405,f,'LinenCuff',r=.007,flat=1.9)
    k=1.07 if b else 1.; e=lambda a:np.array((np.sin(a)*.062,-np.cos(a)*.054,1.262))
    def pw(p):
        x=abs(p[0]); a=float(smf(.10,.21,x))*(.0); sd='.L' if p[0]>0 else '.R'; return c.R.torso(np.array((0,p[1],max(p[2],1.0))))*(1-a)+one('UpperArm'+sd)*a
    hem=lambda a,j:-.050*abs(np.cos(a))**2+.012
    G=skirt(c,e,1.258,.920,.190,'Poncho',n=48,m=12,folds=9,amp=.010,hem=hem,p=.62,ell=(.50*k,.62),w=pw,clear=.034); ctr=lambda q:np.array((0,0,q[2])); out=lambda q,o:q+nz(q-ctr(q))*o
    def band(t0,t1,mat,o=.0035):
        def at(j,t): x=t*11; i=min(int(x),10); u=x-i; return G[i][j]*(1-u)+G[i+1][j]*u
        loft(P,[[out(at(j,t),oo) for j in range(48)] for t,oo in((t0,-.002),(t0+.012,o),((t0+t1)/2,o+.0004),(t1-.012,o),(t1,-.002))],mat,pw)
    band(.34,.41,'PonchoA'); band(.50,.64,'PonchoB'); band(.545,.595,'PonchoA',.0062); band(.73,.80,'PonchoA')
    for j in range(48): q=out(G[-1][j],-.001); w=pw(q); lock(P,[q+np.array((0,0,.006)),q+np.array((0,0,-.016)),q+np.array((0,0,-.036))],[.010,.013,.008],[.007,.007,.004],[np.cross(nz(q-ctr(q)),(0,0,1.))]*3,'PonchoFringe',[w]*3,n=4)
    # накидка на плечах: полотно ложится на руку до локтя
    cp=lambda u:.024+.030*float(np.clip(u/.21,0,1)); full(c,.215,cp,'Poncho',18)
    for g in(1,-1):
        A=Arm(c.J,g,cp); AA=np.linspace(-np.pi,np.pi,18,endpoint=False)
        for u0,u1,mt,oo in((.066,.090,'PonchoA',.0034),(.112,.160,'PonchoB',.0034),(.129,.143,'PonchoA',.0060),(.182,.200,'PonchoA',.0034)): loft(P,np.array([[A.at(a,u,o) for a in AA] for u,o in((u0,-.002),(u0+.004,oo),(u1-.004,oo),(u1,-.002))]),mt,c.R.arm)
        for a in np.linspace(-np.pi,np.pi,26,endpoint=False): q0,q1,q2=[A.at(a,u,-.002) for u in(.208,.230,.250)]; w=c.R.arm(q0); lock(P,[q0,q1,q2],[.010,.013,.008],[.007,.007,.004],[nz(A.at(a,.21,.02)-q0)]*3,'PonchoFringe',[w]*3,n=4)
    tube(P,[e(a)*np.array((1.08,1.10,1))+np.array((0,0,-.004-.010*np.cos(a))) for a in np.linspace(-np.pi,np.pi,20,endpoint=False)],.012,'PonchoB',[one('Chest')*.6+one('Neck')*.4]*20,n=7,closed=True,flat=1.2,side=[(0,0,1)]*20)
    d=jeans(c); seams(c,d,'DenimLight'); belt(c,sec,.968); boot(P,c.J,c.R,rows_tall(.335),'Boots'); legring(c,.332,0,.003,.0630,.0690,'BootsTrim',.0085,flat=2.); return end(c,.35)
def raincoat(sex):
    c=Ctx(sex); P=c.P; c.neck(); sec=c.B.offset(lambda z:.022+.006*float(smf(1.05,.95,z))); c.top(sec,.965,1.246,'Rain',m=11)
    base=lambda a:sec.at(a,.972,.0); G=skirt(c,base,.978,.600,.098,'Rain',n=36,m=7,folds=6,amp=.006,p=.85); e=G[-1]; ct=e.mean(0)
    tube(P,[q for q in e],.0062,'RainDark',[c.R.skirt(q) for q in e],n=5,closed=True)
    f=lambda u:.018+.008*float(smf(.1,.38,u)); full(c,.400,f,'Rain',16)
    for g in(1,-1): A=Arm(c.J,g,f); loft(P,np.array([[A.at(a,u,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for u,o in((.350,.001),(.353,.006),(.38,.008),(.408,.007),(.410,-.006))]),'RainDark',c.R.arm)
    # планка, застёжки, карманы
    pl=lambda u,v,o:(sec.at((u*2-1)*.13,.985+.235*v,o)); c.patch(pl,3,8,'Rain',c.R.torso,th=.005,outward=(0,-1,0)); j=18
    strip3(P,[sec.at(.13,z,.003) for z in np.linspace(1.222,.985,8)]+[(G[i][j]*.55+G[i][j+1]*.45)+np.array((0,-.002,0)) for i in range(1,7)],.0030,'RainDark',lambda p:c.R.torso(p) if p[2]>.93 else c.R.skirt(p))
    for z in(1.02,1.085,1.15,1.21): q=sec.at(.0,z,.007); c.button(q,(0,-1,.05),.0095,'Bone',c.R.torso(q))
    for g in(1,-1):
        def pk(u,v,o,g=g):
            t=.25+.40*(1-v); x=18+g*(5+5*u); i=t*6; i0=int(i); uu=i-i0; x0=int(np.floor(x)); ux=x-x0; q=(G[i0][x0]*(1-ux)+G[i0][x0+1]*ux)*(1-uu)+(G[i0+1][x0]*(1-ux)+G[i0+1][x0+1]*ux)*uu; return q+nz((q-ct)*np.array((1,1,0)))*o
        c.patch(pk,4,4,'Rain',lambda p:c.R.skirt(p),th=.006,outward=(g*.5,-1,0)); c.patch(lambda u,v,o,g=g:pk(u,.72+.34*v,o,g)+0*o,4,3,'RainDark',lambda p:c.R.skirt(p),th=.0095,outward=(g*.5,-1,0))
    # откинутый капюшон
    w=one('Chest')*.8+one('Neck')*.2; rows=[]
    A=np.linspace(-np.pi,np.pi,24,endpoint=False)
    bk=lambda a:.5-.5*np.cos(a)   # 0 спереди, 1 сзади
    for o,dz,b1,z1 in((-.004,.000,0,0),(.010,.016,.012,.014),(.018,.010,.030,.004),(.018,-.012,.046,-.040),(.006,-.024,.034,-.085),(.000,-.026,.006,-.095)):
        rows.append([sec.at(a,1.244-.014*np.cos(a)*(np.cos(a)>0)+dz,o)+np.array((0,b1*bk(a)**2.2,z1*bk(a)**2.2)) for a in A])
    loft(P,rows,'Rain',lambda p:w); tube(P,[np.array(q)+np.array((0,0,.002)) for q in rows[1]],.0045,'RainDark',[w]*24,n=5,closed=True)
    jeans(c,off=.012); boot(P,c.J,c.R,[(.0,.053,-.158,.068),(.024,.058,-.168,.073),(.056,.058,-.160,.071),(.086,.055,-.130,.068),(.112,.052,-.090,.065),(.145,.051,-.068,.064),(.21,.0580,-.065,.071),(.28,.0620,-.066,.074),(.330,.0645,-.067,.075)],'Rubber',sole='RubberTrim'); legring(c,.328,0,.003,.0650,.0710,'RubberTrim',.0070,flat=2.); return end(c)
def jacket(sex):
    c=Ctx(sex); P=c.P; sec,S=tee(c,'Tee2','LinenCuff',u1=.05); s2=c.B.offset(lambda z:.022+.004*float(smf(1.05,.95,z)))
    op=lambda z:.22+.26*float(smf(1.05,1.225,z))+.10*float(smf(1.02,.93,z)); Z=np.linspace(1.240,.945,11)
    loft(P,[[s2.at(op(z)+(2*np.pi-2*op(z))*j/29,z) for j in range(30)] for z in Z],'Denim2',c.R.torso,closed=False,inner=.004)
    f=lambda u:.017+.006*float(smf(.1,.35,u)); full(c,.375,f,'Denim2',16)
    for g in(1,-1): A=Arm(c.J,g,f); loft(P,np.array([[A.at(a,u,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for u,o in((.340,.001),(.343,.007),(.36,.009),(.378,.006),(.379,-.006))]),'Denim2L',c.R.arm)
    n=25; G=[]
    for o,dz,k in((-.002,.002,0),(.004,.020,0),(.014,.018,.3),(.022,-.008,1),(.020,-.034,1.)): G.append([s2.at(op(1.24)-.02+(2*np.pi-2*op(1.24)+.04)*j/(n-1),1.236+dz-.018*k*np.exp(-(min(j,n-1-j)/3.)**2),o) for j in range(n)])
    loft(P,G,'Denim2L',lambda p:one('Chest')*.8+one('Neck')*.2,closed=False,outward=None,inner=.003)
    zb=.950; strip3(P,[s2.at(op(zb)+(2*np.pi-2*op(zb))*j/29,zb,.001) for j in range(30)],.0085,'Denim2L',c.R.torso,flat=1.9,side=[(0,0,1)]*30)
    for g in(1,-1):
        strip3(P,[s2.at(g*op(z),z,.003) for z in Z],.0042,'Denim2L',c.R.torso,flat=1.5)
        c.patch(lambda u,v,o:s2.at(g*(.56+.44*u),1.075+.055*v-(.010*(1-abs(u*2-1)) if v<.08 else 0),o),4,4,'Denim2',c.R.torso,th=.005,outward=(g*.5,-1,0)); strip3(P,[s2.at(g*(.54+.48*u),1.130,.0055) for u in np.linspace(0,1,5)],.0060,'Denim2L',c.R.torso,flat=1.8,side=[(0,0,1)]*5)
        q=s2.at(g*.78,1.129,.010); c.button(q,s2.nrm(g*.78,1.13),.0062,'Brass',c.R.torso(q))
        for z in(.985,1.035,1.085): q=s2.at(-g*0+g*(op(z)+.07),z,.004); c.button(q,s2.nrm(g*(op(z)+.07),z),.0062,'Brass',c.R.torso(q))
    w=c.R.torso(s2.at(-.80,1.18)); daisy(c,s2.at(-.72,1.170,.004),s2.nrm(-.72,1.17),.017,w)
    d=jeans(c,'Sand',tall=False); belt(c,sec,.968); boots_ankle(c); return end(c)
def folk(sex):
    if sex=='boy': return smock()
    c=Ctx(sex); P=c.P; c.neck(); sec=c.B.offset(.009); S=c.top(sec,.955,1.240,'Blouse',m=10); collar_round(c,sec,1.240,'FolkTrim',r=.0060)
    f=lambda u:.013+.026*float(np.sin(np.pi*np.clip((u+.03)/.30,0,1)))**.7; full(c,.262,f,'Blouse',16); c.cuff(.262,lambda u:.010,'FolkTrim',r=.0090,flat=2.0); c.skinarm(.22)
    s2=c.B.offset(.017); zt=lambda a:1.150-.030*(.5+.5*np.cos(a*2)); Z=np.linspace(0,1,7)
    loft(P,[[s2.at(a,.965+(zt(a)-.965)*v) for a in np.linspace(-np.pi,np.pi,28,endpoint=False)] for v in Z],'Folk',c.R.torso,inner=.004)
    strip3(P,[s2.at(a,zt(a),.001) for a in np.linspace(-np.pi,np.pi,28,endpoint=False)],.0075,'FolkTrim',c.R.torso,closed=True,flat=1.6,side=[(0,0,1)]*28); m=np.array; sx=.064
    for g in(1,-1): strap(P,S,[s2.at(g*.55,1.125,.0),sec.at(g*.70,1.195,.0),m((g*sx,-.035,1.245)),m((g*sx,.012,1.262)),m((g*sx,.055,1.235)),sec.at(np.pi-g*.62,1.17,0),s2.at(np.pi-g*.55,1.125,0)],.026,'FolkTrim',c.R.torso,off=.008,k=16)
    base=lambda a:s2.at(a,.968,.0); G=skirt(c,base,.972,.300,.170,'Folk',n=44,m=10,folds=11,amp=.018,p=.85); e=G[-1]; ctr=e.mean(0); out=lambda q,k:q+nz((q-ctr)*np.array((1,1,0)))*k; sk=lambda p:c.R.skirt(p)
    def bnd(i,t0,t1,mat,o=.0035): loft(P,[[out(G[i][j]*(1-t)+G[i+1][j]*t,oo) for j in range(44)] for t,oo in((t0,-.001),(t0+.05,o),(t1-.05,o),(t1,-.001))],mat,sk)
    bnd(8,.45,1.0,'FolkTrim'); bnd(7,.55,.80,'FolkTrim')
    for j in range(0,44,2): q=G[8][j]*.80+G[9][j]*.20; daisy(c,out(q,.003),nz((q-ctr)*np.array((1,1,0))),.0185,c.R.skirt(q),n_=5,eye='Sash')
    for a in(-.42,0,.42): q=s2.at(a,1.075 if a==0 else 1.090,.003); daisy(c,q,s2.nrm(a,1.08),.018,c.R.torso(q),n_=5,eye='Sash')
    c.ringz(s2,.972,'Sash',r=.0125,flat=1.7,off=.002,n=28); q=s2.at(-.75,.966,.014); w=c.R.torso(q)
    for dx,l in((.0,.20),(-.024,.16)): lock(P,[q,q+np.array((dx*1.3-.004,-.020,-l*.5)),q+np.array((dx*1.7-.010,-.048,-l))],[.014,.024,.022],[.008,.006,.005],[(1,0,.3)]*3,'Sash',[w,c.R.skirt(q-np.array((0,0,l*.5))),c.R.skirt(q-np.array((0,0,l)))],n=6)
    trousers(P,c.B.offset(.004),Pch([.45,.52,.62,.75,.8],[.076,.077,.080,.086,.088]),[.95,.89,.83,.79,.752,.735,.70,.64,.58,.52],'DressShade',c.R,n=14); legskin(c,.60,.12); boots_ankle(c); return end(c)
def smock():
    c=Ctx('boy'); P=c.P; sec=c.B.offset(lambda z:.017+.010*float(smf(1.1,.88,z))); c.neck(); sk=lambda p:c.R.torso(p) if p[2]>.93 else c.R.skirt(p,z0=.95,z1=.80,mx=.30)
    c.top(sec,.835,1.244,'Folk',m=14,inner=.004,w=sk); f=lambda u:.014+.018*float(np.sin(np.pi*np.clip((u+.03)/.43,0,1)))**.7; full(c,.395,f,'Folk',16)
    for g in(1,-1):
        A=Arm(c.J,g,f); loft(P,np.array([[A.at(a,u,o) for a in np.linspace(-np.pi,np.pi,16,endpoint=False)] for u,o in((.355,.0),(.358,.004),(.38,.005),(.405,.003),(.406,-.006))]),'FolkTrim',c.R.arm)
    pl=lambda u,v,o:sec.at(.16+(u*2-1)*.12,1.06+.175*v,o); c.patch(pl,3,6,'FolkTrim',c.R.torso,th=.004,outward=(0,-1,0))
    for z in(1.09,1.135,1.18): q=sec.at(.16,z,.005); c.button(q,sec.nrm(.16,z),.0062,'Bone',c.R.torso(q))
    G=[[sec.at(a,1.243+dz,o) for a in np.linspace(-np.pi,np.pi,24,endpoint=False)] for dz,o in((-.004,.004),(.018,.002),(.026,-.002),(.012,-.008))]; loft(P,G,'FolkTrim',lambda p:one('Chest')*.7+one('Neck')*.3)
    loft(P,[[sec.at(a,z,o) for a in np.linspace(-np.pi,np.pi,28,endpoint=False)] for z,o in((.880,-.001),(.876,.0035),(.842,.0035),(.836,-.001))],'FolkTrim',sk)
    for i in range(14): q=sec.at(-np.pi+2*np.pi*i/14,.905,.002); daisy(c,q,sec.nrm(-np.pi+2*np.pi*i/14,.905),.015,sk(q),n_=5,eye='Sash')
    c.ringz(sec,.965,'Sash',r=.0115,flat=1.7,off=.0,n=28); q=sec.at(-.75,.958,.012); w=c.R.torso(q)
    for dx,l in((.0,.16),(-.022,.13)): lock(P,[q,q+np.array((dx*1.3-.004,-.012,-l*.5)),q+np.array((dx*1.7-.010,-.022,-l))],[.014,.022,.020],[.008,.006,.005],[(1,0,.3)]*3,'Sash',[w,c.R.skirt(q-np.array((0,0,l*.5))),c.R.skirt(q-np.array((0,0,l)))],n=6)
    jeans(c,'DenimDark',off=.010); boot(P,c.J,c.R,rows_tall(.335),'Boots'); legring(c,.332,0,.003,.0630,.0690,'BootsTrim',.0085,flat=2.); return end(c)
WEAR2=dict(knit=knit,vest=vest,skirt=skirt2,poncho=poncho,raincoat=raincoat,jacket=jacket,folk=folk)
COL2=dict(SandL='#c9b085',Knit='#c8694f',KnitTrim='#a94f3b',KnitDot='#fbf0dc',DenimDarkL='#7f9ab5',Blouse='#fbf3e2',Vest2='#7a4a2c',Vest2Trim='#55321f',Skirt2='#5f7d55',Skirt2Trim='#efe0bd',Tee2='#f6ecd8',Poncho='#c9553d',PonchoA='#f3e2bd',PonchoB='#3f7480',PonchoFringe='#f3e2bd',Rain='#e9b73c',RainDark='#c48f27',Rubber='#4d7f8a',RubberTrim='#f0e4c8',Denim2='#5d82a8',Denim2L='#87a6c4',Folk='#b8453a',FolkTrim='#f6e7c6')
