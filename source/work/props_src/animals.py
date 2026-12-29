from race import *
def loft(m,mat,sec,n=9,col=None,colfn=None,power=1.0):
    # тело вдоль Z: [(z,y,rx,ry)]
    P=[];k=len(sec)
    for z,y,rx,ry in sec:
        for q in range(n): a=2*math.pi*q/n; P.append((math.sin(a)*rx,y+math.cos(a)*ry,z))
    T=[]
    for i in range(k-1):
        for q in range(n): a=i*n+q;b=i*n+(q+1)%n; T+=[(a,a+n,b+n),(a,b+n,b)] 
    P=np.array(P); T=np.array(T); N=vnorm(P,T); c=np.array([sum(s[1] for s in sec)/k]); 
    # проверить направление
    mid=P[n*(k//2):n*(k//2)+n]; o=mid-mid.mean(0)
    if np.sum(N[n*(k//2):n*(k//2)+n]*o)<0: T=T[:,::-1]; N=-N
    C=np.tile(np.asarray((1,1,1) if col is None else col,float),(len(P),1)) if colfn is None else np.array([colfn(p,nn) for p,nn in zip(P,N)]); m.add(mat,P,N,C,P[:,[2,1]],(0,0),T)
def grab(m): g=m.g; m.g={}; return g
def eye(m,x,y,z,r,mat='RoundEye'):
    m.mat(mat,'#1d1614')
    for s in(-1,1): m.ball(mat,(s*x,y,z),r,6,(1,1,1),1,1.6)
def leg(m,mat,h,r0,r1,col=(1,1,1),hoof=None,fwd=.0):
    m.tube(mat,[(0,.02,0),(0,-h*.5,fwd),(0,-h*(.86 if hoof else 1),0)],[r0,(r0+r1)/2,r1],6,caps=(False,False),col=col)
    if hoof: m.mat('RoundHoof',hoof); m.tube('RoundHoof',[(0,-h*.84,0),(0,-h,.012)],[r1*1.15,r1*1.35],6,col=(1,1,1))
def swing(L,a,ph,n=8): return [(L*i/n,(a*math.sin(2*math.pi*(i/n+ph)),0,0),(0,0,0)) for i in range(n+1)]
def birdfeet(m,h,c='#d79a3e'):
    m.mat('RoundFeet',c); m.tube('RoundFeet',[(0,.01,0),(0,-h,0)],.011,5,caps=(False,False),col=(1,1,1)); [m.beam('RoundFeet',(0,-h+.008,0),(math.sin(a)*.06,-h+.006,math.cos(a)*.06),.018,.012,col=(1,1,1)) for a in(-.6,0,.6)]; m.beam('RoundFeet',(0,-h+.008,0),(0,-h+.006,-.035),.016,.012,col=(1,1,1))
def wing(m,mat,L,W,s,cols=((1.05,1.05,1.05),(.75,.72,.72)),flat=False):
    # сложенное крыло: сплющенная капля вдоль -Z
    m.blob(mat,(s*.012,0,-L*.18),(.035,W,L),1,.03,col=cols[0]); 
    for k in range(4): m.leaf(mat+'F' if 0 else mat,(s*.02,-W*.05-.012*k,-L*.35+.03*k),(s*.012,-W*.12-.02*k,-L*.82+.05*k),.035,cols[1],(0,0),0,1,tip=.4) if 0 else None
    m.box(mat,(s*.018,-W*.12,-L*.5),(.018,W*.42,L*.55),RX(-.12),col=cols[1],taper=(1,.7))
def chicken():
    m=M('chicken',130); m.mat('FurHen','#e9d6b2'); m.mat('RoundRed','#c4432f'); m.mat('RoundBeak','#dba03c'); br=lambda p,n:(np.array([1,.98,.95])*(1.0+.12*n[1]) if p[2]>-.05 else np.array([.92,.74,.55]))
    loft(m,'FurHen',[(.16,.02,.01,.01),(.14,.03,.06,.07),(.06,.01,.105,.115),(-.05,.0,.11,.115),(-.14,.05,.075,.085),(-.2,.11,.03,.05),(-.215,.13,.005,.01)],10,colfn=br)
    for i in range(5): a=(i-2)*.16; m.leaf('FurHen',(a*.12,.07,-.14),(a*.45,.2-.03*abs(i-2),-.27),.075,(.62,.42,.32) if i%2 else (.75,.5,.36),(0,0),0,2,tip=.5,nrm=(0,.5,.8))
    B=grab(m); wing(m,'FurHen',.24,.13,1,((.98,.85,.68),(.8,.58,.42))); WR=grab(m); wing(m,'FurHen',.24,.13,-1,((.98,.85,.68),(.8,.58,.42))); WL=grab(m)
    loft(m,'FurHen',[(-.03,-.04,.05,.06),(.01,.03,.045,.05),(.03,.09,.042,.045),(.035,.13,.045,.045),(.04,.165,.025,.025),(.04,.18,.004,.004)],8) if 0 else m.tube('FurHen',[(0,-.06,-.03),(0,.02,.01),(0,.09,.03),(0,.135,.035),(0,.165,.035)],[.07,.055,.045,.046,.012],8,caps=(False,False),col=(1.05,1.03,1),ends=False)
    m.tube('RoundBeak',[(0,.115,.07),(0,.105,.125)],[.02,.003],5,col=(1,1,1)); eye(m,.04,.128,.055,.0095)
    for i in range(3): m.ball('RoundRed',(0,.18+.008*(i==1),.055-i*.026),.02,6,(1,1,1),1.2)
    m.ball('RoundRed',(0,.078,.082),.016,6,(1,1,1),1.5); H=grab(m); birdfeet(m,.13); FT=grab(m)
    import copy
    m.parts=[('Body',B,(0,.22,0)),('Head',H,(0,.09,.12),'Body'),('WingR',WR,(.098,.03,.05),'Body'),('WingL',WL,(-.098,.03,.05),'Body'),('LegR',FT,(.045,.13,0)),('LegL',copy.deepcopy(FT),(-.045,.13,0))]
    Z=(0,0,0); m.clips=dict(idle=(3.,dict(Head=[(0,Z,Z),(.5,Z,Z),(.6,(0,28,0),Z),(1.4,(0,28,0),Z),(1.5,(6,-25,0),Z),(2.4,(6,-25,0),Z),(2.5,Z,Z),(3,Z,Z)],Body=[(0,Z,Z),(1.5,(1.5,0,0),(0,-.004,0)),(3,Z,Z)])),
        walk=(.56,dict(LegR=swing(.56,32,0),LegL=swing(.56,32,.5),Head=[(0,Z,(0,0,.02)),(.14,Z,(0,0,-.015)),(.28,Z,(0,0,.02)),(.42,Z,(0,0,-.015)),(.56,Z,(0,0,.02))],Body=[(0,(0,0,4),Z),(.28,(0,0,-4),Z),(.56,(0,0,4),Z)])),
        eat=(1.6,dict(Body=[(0,(28,0,0),Z),(.8,(30,0,0),Z),(1.6,(28,0,0),Z)],Head=[(0,(55,0,0),Z),(.2,(80,0,0),(0,-.04,.03)),(.4,(55,0,0),Z),(.6,(80,0,0),(0,-.04,.03)),(.8,(50,0,0),Z),(1.6,(55,0,0),Z)])))
    m.save(dist=.1,power=.5)
def duck():
    import copy; m=M('duck',131); m.mat('FurDuck','#cdbb9a'); m.mat('FurHead','#55704f'); m.mat('RoundBeak','#dba03c'); f=lambda p,n:(np.array([.75,.58,.48]) if p[2]>.1 else np.array([1,.97,.93])*(1.05+.1*n[1]))
    loft(m,'FurDuck',[(.2,.05,.01,.01),(.18,.04,.06,.065),(.09,.0,.105,.1),(-.05,-.01,.115,.1),(-.17,.02,.08,.07),(-.25,.07,.03,.025),(-.28,.09,.004,.004)],10,colfn=f); B=grab(m)
    wing(m,'FurDuck',.3,.12,1,((.85,.78,.72),(.55,.52,.55))); R=grab(m); wing(m,'FurDuck',.3,.12,-1,((.85,.78,.72),(.55,.52,.55))); L=grab(m)
    m.tube('FurHead',[(0,-.05,-.02),(0,.04,.0),(0,.1,.005)],[.05,.036,.038],8,caps=(False,False),col=(1,1,1),ends=False); m.tube('FurHead',[(0,.0,.0),(0,.02,.002)],[.045,.043],8,caps=(False,False),col=(3,2.6,2.5),ends=False); m.ball('FurHead',(0,.125,.02),.055,9,(1.05,1.05,1.05)); m.box('RoundBeak',(0,.112,.1),(.045,.018,.075),j=.002,taper=(.8,.9)); eye(m,.044,.14,.045,.009); H=grab(m); birdfeet(m,.08); F=grab(m)
    m.parts=[('Body',B,(0,.15,0)),('Head',H,(0,.07,.16),'Body'),('WingR',R,(.1,.02,.07),'Body'),('WingL',L,(-.1,.02,.07),'Body'),('LegR',F,(.05,.08,0)),('LegL',copy.deepcopy(F),(-.05,.08,0))]; Z=(0,0,0)
    m.clips=dict(idle=(3.2,dict(Head=[(0,Z,Z),(.8,(0,20,0),Z),(1.6,Z,Z),(2.4,(5,-22,0),Z),(3.2,Z,Z)],Body=[(0,Z,Z),(1.6,(1,0,2),(0,-.006,0)),(3.2,Z,Z)])),walk=(.6,dict(LegR=swing(.6,28,0),LegL=swing(.6,28,.5),Body=[(0,(0,0,7),Z),(.3,(0,0,-7),Z),(.6,(0,0,7),Z)])),eat=(1.6,dict(Body=[(0,(22,0,0),Z),(1.6,(22,0,0),Z)],Head=[(0,(70,0,0),Z),(.4,(95,0,0),(0,-.03,.02)),(.8,(70,0,0),Z),(1.2,(95,0,0),(0,-.03,.02)),(1.6,(70,0,0),Z)])))
    m.save(dist=.1,power=.5)
def crow():
    import copy; m=M('crow',132); m.mat('FurCrow','#4b4a58'); m.mat('RoundBeak','#3a3434'); loft(m,'FurCrow',[(.13,.04,.01,.01),(.11,.035,.045,.05),(.04,.01,.07,.075),(-.05,.0,.068,.068),(-.13,.0,.04,.035),(-.17,.0,.02,.015)],9,colfn=lambda p,n:np.array([1,1,1.05])*(1+.25*n[1])); m.box('FurCrow',(0,-.005,-.22),(.075,.018,.16),RX(.08),col=(.75,.75,.85),taper=(.8,.8)); B=grab(m)
    def w(s): 
        for k in range(5): a=k*.16; m.leaf('FurCrow',(0,0,.03-.035*k),(s*(.32-.03*k),.0,-.02-.075*k),.085,(1.0-.08*k,1.0-.08*k,1.1-.08*k),(0,0),0,2,tip=.45,nrm=(0,1,0)); 
        P=[(0,.0,.05),(s*.18,.012,.06),(s*.3,.0,.0),(s*.16,.0,-.1),(0,0,-.12)]; t=[(0,1,3),(0,3,4),(1,2,3)]; 
        for sg in(1,-1): tt=[x if (s*sg>0)==False else x[::-1] for x in t]; tt=[x[::-1] for x in t] if (s>0)==(sg>0) else t; m.add('FurCrow',np.array(P)+V(0,.004*sg,0),[(0,sg,0)]*5,(.9,.9,1.0),[(0,0)]*5,(0,0),tt)
        return grab(m)
    R,L=w(1),w(-1); m.ball('FurCrow',(0,.03,.02),.05,9,(1.05,1.05,1.12)); m.tube('FurCrow',[(0,-.03,-.03),(0,.02,.01)],[.045,.045],8,caps=(False,False),ends=False,col=(1,1,1.05)); m.tube('RoundBeak',[(0,.025,.06),(0,.015,.13)],[.02,.004],5,col=(1,1,1)); m.mat('RoundEyeL','#e8d9b0'); eye(m,.04,.045,.045,.011,'RoundEye'); H=grab(m); birdfeet(m,.09,'#3f3a3c'); F=grab(m)
    m.parts=[('Body',B,(0,.15,0)),('Head',H,(0,.06,.1),'Body'),('WingR',R,(.045,.045,.05),'Body'),('WingL',L,(-.045,.045,.05),'Body'),('LegR',F,(.03,.09,0)),('LegL',copy.deepcopy(F),(-.03,.09,0))]; Z=(0,0,0)
    # сложенные крылья: повернуть вдоль тела
    fr,fl=(-70,80,0),(-70,-80,0); W=lambda T:dict(WingR=[(0,fr,Z),(T,fr,Z)],WingL=[(0,fl,Z),(T,fl,Z)])
    m.clips=dict(idle=(3.,dict(W(3.),Head=[(0,Z,Z),(.7,Z,Z),(.8,(0,35,0),Z),(1.5,(0,35,0),Z),(1.6,(8,-30,10),Z),(2.5,(8,-30,10),Z),(2.6,Z,Z),(3,Z,Z)])),eat=(1.4,dict(W(1.4),Body=[(0,(35,0,0),Z),(.3,(48,0,0),Z),(.6,(35,0,0),Z),(.9,(48,0,0),Z),(1.4,(35,0,0),Z)],Head=[(0,(20,0,0),Z),(.3,(35,0,0),Z),(1.4,(20,0,0),Z)])),walk=(.5,dict(W(.5),LegR=swing(.5,30,0),LegL=swing(.5,30,.5),Body=[(0,(0,0,5),Z),(.25,(0,0,-5),Z),(.5,(0,0,5),Z)])),
        fly=(.5,dict(WingR=[(0,(0,0,48),Z),(.14,(0,0,0),Z),(.26,(0,-8,-38),Z),(.4,(0,0,10),Z),(.5,(0,0,48),Z)],WingL=[(0,(0,0,-48),Z),(.14,(0,0,0),Z),(.26,(0,8,38),Z),(.4,(0,0,-10),Z),(.5,(0,0,-48),Z)],Body=[(0,(-8,0,0),Z),(.25,(-8,0,0),(0,.03,0)),(.5,(-8,0,0),Z)],LegR=[(0,(70,0,0),Z),(.5,(70,0,0),Z)],LegL=[(0,(70,0,0),Z),(.5,(70,0,0),Z)])))
    m.save(dist=.1,power=.4)
def butterfly():
    m=M('butterfly',133); m.mat('RoundBug','#4a3a30'); m.mat('FoliageWing','#ffffff'); m.tube('RoundBug',[(0,0,.04),(0,0,-.04)],[.007,.004],5); [m.tube('RoundBug',[(0,.003,.04),(s*.015,.02,.06)],.0015,3,caps=(False,False)) for s in(-1,1)]; B=grab(m)
    def w(s):
        c1,c2=srgb('#eda63c'),srgb('#6b4028'); 
        for P in([(0,0,.015),(.045,0,.075),(.09,0,.07),(.085,0,.02),(.03,0,-.005)],[(0,0,.0),(.05,0,.0),(.07,0,-.03),(.05,0,-.065),(.02,0,-.05)]):
            P=[V(s*x,y,z) for x,y,z in P]; ce=np.mean(P,0); m.add('FoliageWing',[ce]+P,[(0,1,.2)]*6,np.vstack([np.append(c1*1.1,0)]+[np.append(c1 if i==0 else c2 if i in(2,3) else c1*.8,0) for i in range(5)]),[(.5,.5)]*6,(1,0),[(0,1+i,1+(i+1)%5) for i in range(5)],True)
        return grab(m)
    m.parts=[('Body',B,(0,0,0)),('WingR',w(1),(.003,.003,0),'Body'),('WingL',w(-1),(-.003,.003,0),'Body')]; Z=(0,0,0); fl=lambda L,a,b:dict(WingR=[(0,(0,0,a),Z),(L/2,(0,0,b),Z),(L,(0,0,a),Z)],WingL=[(0,(0,0,-a),Z),(L/2,(0,0,-b),Z),(L,(0,0,-a),Z)]); m.clips=dict(fly=(.22,dict(fl(.22,75,-25),Body=[(0,Z,Z),(.11,Z,(0,.015,0)),(.22,Z,Z)])),idle=(1.6,fl(1.6,80,35))); m.save(ao=False)
def sheep():
    import copy; m=M('sheep',134); m.mat('FurWool','#eadfc8'); m.mat('FurFace','#5a4a42'); 
    P,T=ico(3); Q=[]; K=70
    for i in range(K): y=1-(i+.5)*2/K; r=math.sqrt(1-y*y); q=i*2.39996+m.r.uniform(-.2,.2); Q.append(nz((math.cos(q)*r,y,math.sin(q)*r)))
    d=np.sqrt(np.maximum(0,1-(np.min(np.linalg.norm(P[:,None]-np.array(Q)[None],axis=2),axis=1)/.30)**2)); P=P*(.90+.17*d)[:,None]*np.array([.30,.31,.46]); N=vnorm(P,T); C=(.70+.40*d)[:,None]*np.array([1,.99,.96])*(1+.08*N[:,[1]]); m.add('FurWool',P,N,C,P[:,[2,1]],(0,0),T); m.blob('FurWool',(0,.06,-.47),(.14,.17,.15),1,.12); B=grab(m)
    loft(m,'FurFace',[(-.06,.03,.05,.07),(.02,.03,.075,.085),(.1,.005,.068,.075),(.19,-.05,.05,.055),(.235,-.07,.035,.035),(.25,-.075,.005,.005)],9,colfn=lambda p,n:np.array([1,1,1.])*(1+.2*n[1])); m.blob('FurWool',(0,.1,-.005),(.18,.12,.17),2,.16,3,(1,1,.97))
    for s in(-1,1): m.leaf('FurFace',(s*.06,.05,.0),(s*.18,.02,-.01),.065,(1.1,1.05,1.05),(0,0),0,2,.03,tip=.3,nrm=(0,.7,.7))
    m.mat('RoundEye','#1d1614'); eye(m,.062,.035,.09,.013); H=grab(m); leg(m,'FurFace',.36,.05,.032,hoof='#2c2522'); LG=grab(m)
    m.parts=[('Body',B,(0,.6,0)),('Head',H,(0,.17,.46),'Body')]+[(n,copy.deepcopy(LG),(x,.36,z)) for n,x,z in(('LegFR',.13,.24),('LegFL',-.13,.24),('LegBR',.13,-.26),('LegBL',-.13,-.26))]; Z=(0,0,0)
    leg4=lambda L,a:dict(LegFR=swing(L,a,0),LegBL=swing(L,a,.08),LegFL=swing(L,a,.5),LegBR=swing(L,a,.58))
    m.clips=dict(idle=(4.,dict(Head=[(0,Z,Z),(1,(0,14,0),Z),(2,(4,0,0),Z),(3,(0,-14,0),Z),(4,Z,Z)],Body=[(0,Z,Z),(2,(0,0,0),(0,-.008,0)),(4,Z,Z)])),walk=(1.0,dict(leg4(1.,22),Head=[(0,Z,Z),(.5,(5,0,0),Z),(1,Z,Z)],Body=[(0,(0,0,2),Z),(.5,(0,0,-2),Z),(1,(0,0,2),Z)])),eat=(2.4,dict(Head=[(0,(62,0,0),(0,-.12,.02)),(.6,(66,8,0),(0,-.13,.02)),(1.2,(62,0,0),(0,-.12,.02)),(1.8,(66,-8,0),(0,-.13,.02)),(2.4,(62,0,0),(0,-.12,.02))],Body=[(0,(4,0,0),Z),(2.4,(4,0,0),Z)])))
    m.save(dist=.25,power=.5)
