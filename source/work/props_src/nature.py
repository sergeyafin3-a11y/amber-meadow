from parts import *
GREENS=['#7f9440','#8d9a44','#6f8a3e']
def trunk(m,H,r,lean=(0,0),mat='BarkTree',hexc='#7d5f48',n=8,roots=True,top=None):
    m.mat(mat,hexc); pts=[V(0,-.1,0)]; k=5; rad=[r*1.5]
    for i in range(1,k+1): t=i/k; pts.append(V(lean[0]*t*t+m.r.uniform(-.05,.05)*r*4,H*t,lean[1]*t*t+m.r.uniform(-.05,.05)*r*4)); rad.append(r*(1.08-.5*t))
    m.tube(mat,pts,rad,n,caps=(False,False),col=(1,1,1),j=.09,ends=False if 0 else True)
    if roots:
        for i in range(4): a=i*1.57+m.r.uniform(-.3,.3); m.tube(mat,[(math.cos(a)*r*.6,.28*r/.2,math.sin(a)*r*.6),(math.cos(a)*r*1.7,.05,math.sin(a)*r*1.7),(math.cos(a)*r*2.6,-.06,math.sin(a)*r*2.6)],[r*.5,r*.35,r*.12],5,caps=(False,False),col=(.92,.92,.92))
    return pts
def branch(m,mat,a,b,r,n=5): a,b=np.asarray(a,float),np.asarray(b,float); m.tube(mat,[a,(a+b)/2+V(0,.08*np.linalg.norm(b-a),0),b],[r,r*.75,r*.35],n,caps=(False,False),col=(.95,.95,.95))
def crown(m,mat,lobes,n,size,cells=(0,1,3),core=True,light=(1.12,1.1,.95),dark=(.62,.68,.7),cc=None,face=.55,sway=.8,var=.1,corecol=.62,low=-.35):
    # lobes [(центр, радиусы)]; карточки по поверхности комков, нормаль смесь: от комка и от центра кроны
    C=np.mean([l[0] for l in lobes],0) if cc is None else np.asarray(cc,float); ys=[l[0][1]-l[1][1] for l in lobes]+[l[0][1]+l[1][1] for l in lobes]; y0,y1=min(ys),max(ys)
    area=[l[1][0]*l[1][2]+l[1][1]*(l[1][0]+l[1][2]) for l in lobes]; tot=sum(area)
    if core:
        for c,s in lobes: m.blob(mat,c,(s[0]*1.5,s[1]*1.45,s[2]*1.5),1,.13,1.6,np.array(dark)*corecol*1.1)
        g=m.g[mat]
        for i in range(len(g)-len(lobes),len(g)): P,N,CC,U,U2,T,na=g[i]; CC[:,3]=.35; g[i]=(P,N,CC,U*0+.5,np.tile([1.,0.],(len(P),1)),T,True)
    for (c,s),ar in zip(lobes,area):
        c=np.asarray(c,float);s=np.asarray(s,float); k=max(4,round(n*ar/tot)); ph=m.r.random()*6
        for i in range(k):
            y=1-(i+.5)/k*(1-low); r=math.sqrt(max(0,1-y*y)); a=ph+i*2.39996+m.r.uniform(-.25,.25); d=V(math.cos(a)*r,y,math.sin(a)*r); p=c+d*s*m.r.uniform(.82,1.0)
            # не прятать карточки глубоко в соседнем комке
            if any(np.sum(((p-np.asarray(c2))/np.asarray(s2))**2)<.45 for c2,s2 in lobes if c2 is not c and not np.allclose(c2,c)): continue
            nl=nz(d/s); ng=nz((p-C)/np.array([1,1.0,1])); N=nz(nl*.75+ng*.55+V(0,.15,0)); f=nz(nl*face+V(m.r.uniform(-.5,.5),m.r.uniform(-.1,.7),m.r.uniform(-.2,.8))*.75)
            up=nz(V(m.r.uniform(-1,1),m.r.uniform(-1,1),m.r.uniform(-1,1))); h=np.clip((p[1]-y0)/(y1-y0),0,1)*.6+np.clip(N[1]*.5+.5,0,1)*.4; col=(np.array(dark)*(1-h)+np.array(light)*h)*m.r.uniform(1-var,1+var)*np.array([m.r.uniform(.94,1.07),1,m.r.uniform(.94,1.05)]); w=size*m.r.uniform(.8,1.2)
            # лёгкий поворот нормалей к углам карточки: объём пучка
            m.card(mat,p,w,w*.95,f,up,m.r.choice(cells),N,col,(sway*.7,sway),flip=m.r.random()<.5)
def tree_a():
    m=M('tree_a',51); m.mat('FoliageA',GREENS[0]); p=trunk(m,2.6,.23,(.15,0))
    for b in[(-1.1,3.2,.3),(1.1,3.3,.2),(.2,3.6,-.9),(.2,3.0,1.0)]: branch(m,'BarkTree',p[3+(b[1]>3.1)],b,.12)
    crown(m,'FoliageA',[((-.95,3.35,.25),(1.15,.95,1.1)),((1.05,3.45,.1),(1.15,1.0,1.1)),((.1,4.35,-.1),(1.3,1.05,1.2)),((.1,3.2,.95),(1.05,.8,.85)),((.05,3.35,-1.0),(1.1,.9,.9))],210,1.15); m.save(dist=1.5)
def tree_b():
    m=M('tree_b',52); m.mat('FoliageB',GREENS[1]); p=trunk(m,3.2,.21,(-.2,.1))
    for b in[(-.9,3.6,.3),(.9,3.9,.1),(.0,4.5,-.4)]: branch(m,'BarkTree',p[4],b,.11)
    crown(m,'FoliageB',[((-.75,3.7,.25),(1.0,.95,1.0)),((.75,3.95,.2),(1.0,1.0,1.0)),((-.1,4.9,0),(1.1,1.15,1.05)),((-.05,3.6,-.7),(1.0,.85,.8)),((-.15,5.75,0),(.75,.8,.75))],200,1.08); m.save(dist=1.5)
def tree_c():
    m=M('tree_c',53); m.mat('FoliageC',GREENS[2]); p=trunk(m,2.0,.32,(.1,0),n=9)
    for b in[(-1.6,2.9,.3),(1.6,2.9,.3),(.3,3.4,-1.1),(.0,2.9,1.2)]: branch(m,'BarkTree',p[4],b,.16)
    crown(m,'FoliageC',[((-1.6,3.0,.2),(1.3,.95,1.2)),((1.6,3.1,.2),(1.3,.95,1.2)),((0,3.9,-.1),(1.7,1.15,1.5)),((.1,2.95,1.3),(1.35,.8,.95)),((-.1,3.0,-1.3),(1.4,.9,1.0))],240,1.3); m.save(dist=1.6)
def tree_autumn():
    m=M('tree_autumn',54); m.mat('FoliageAutumn','#cf8436'); p=trunk(m,2.5,.22,(-.15,0),hexc='#775848')
    for b in[(-1.0,3.1,.3),(1.0,3.3,.2),(.0,3.8,-.7)]: branch(m,'BarkTree',p[4],b,.12)
    crown(m,'FoliageAutumn',[((-.95,3.2,.2),(1.05,.9,1.0)),((.95,3.35,.15),(1.1,.95,1.05)),((0,4.25,-.05),(1.2,1.05,1.1)),((.05,3.1,.85),(1.0,.75,.8)),((0,3.2,-.9),(1.0,.85,.8))],200,1.1,cells=(2,1,15),light=(1.12,1.12,.95),dark=(.72,.55,.55),var=.17); m.save(dist=1.5)
def birch():
    m=M('birch',55); m.mat('FoliageBirch','#a3a64a'); m.mat('BarkBirch','#ded6c6'); m.mat('BarkDark','#4a3f3a'); H=4.6; pts=[V(0,-.1,0)]+[V(.12*math.sin(t*2.6),H*t,.1*t) for t in(.2,.4,.6,.8,1)]; R=[.15,.13,.115,.095,.07,.035]; m.tube('BarkBirch',pts,R,8,caps=(False,False),col=(1,1,1),j=.05)
    for i in range(16):
        t=m.r.uniform(.05,.72); y=H*t; a=m.r.uniform(-.4,2.4); r=.15-.09*t; c=V(.12*math.sin(t*2.6),y,.1*t); d=lambda q:V(math.cos(q),0,math.sin(q)); w=m.r.uniform(.25,.7); hh=m.r.uniform(.012,.03); r*=1.05
        P=[c+d(a+w)*r-V(0,hh*.2,0),c+d(a)*r*1.05-V(0,hh,0),c+d(a-w)*r,c+d(a)*r*1.05+V(0,hh,0)]; m.quad('BarkDark',P[0],P[1],P[2],P[3],(1,1,1),lines=False,noao=True,n=d(a)); m.quad('BarkDark',P[3],P[2],P[1],P[0],(1,1,1),lines=False,noao=True,n=d(a))
    lob=[]
    for y,r,a in((2.5,.95,.3),(3.0,.95,2.4),(3.5,.85,4.4),(4.0,.8,1.2),(4.6,.75,3.4),(5.1,.55,0)): c=V(math.cos(a)*r*.5,y,math.sin(a)*r*.5); lob.append((c,(r*.8,.62,r*.8))); branch(m,'BarkBirch',(.08,y-.5,.05),c,.04,4)
    crown(m,'FoliageBirch',lob,140,.95,cells=(3,3,6),core=True,light=(1.15,1.12,.9),dark=(.72,.75,.68),cc=(0,3.6,0),corecol=.8)
    for c,s in lob:
        for i in range(4): a=m.r.uniform(0,6.3); d=V(math.cos(a),0,math.sin(a)); m.card('FoliageBirch',c+d*s[0]*.85-V(0,.35,0),.8,1.1,d+V(0,.35,.2),(0,1,0),m.r.choice([6,7]),d+V(0,.5,0),np.array([1,1,.9])*m.r.uniform(.8,1.1),(1,.4))
    m.save(dist=1.2)
def pine():
    m=M('pine',56); m.mat('FoliagePine','#5f7f45'); trunk(m,5.6,.2,(0,0),hexc='#6f5142'); 
    for y,r in((1.5,1.75),(2.35,1.5),(3.15,1.22),(3.9,.95),(4.6,.68),(5.25,.42)):
        # тёмное ядро яруса
        m.lathe('FoliagePine',[(r*.72,y-.28),(r*.12,y+.62)],9,cols=[(.6,.66,.6),(.85,.9,.8)]); g=m.g['FoliagePine'][-1]; m.g['FoliagePine'][-1]=(g[0],g[1],np.hstack([g[2][:,:3],np.full((len(g[2]),1),.3)]),g[3]*0+.5,np.tile([1.,0.],(len(g[0]),1)),g[5],True)
        n=max(5,round(r*8.5))
        for i in range(n):
            a=2*math.pi*(i+m.r.uniform(-.2,.2))/n+y; d=V(math.cos(a),0,math.sin(a)); L=r*m.r.uniform(.85,1.12); b=d*r*.12+V(0,y+.42,0); ax=nz(d*1.0+V(0,-.52,0)); c=np.array([1,1,1.])*m.r.uniform(.85,1.12); 
            nn=nz(d*.8+V(0,.65,0)); lo=c*.62;hi=c*np.array([1.18,1.15,.98]); f=nz(d*.52+V(0,1,0)); m.card('FoliagePine',b,L*1.0,L*1.1,f,ax,4+(i%2),nn,np.array([lo,lo,hi,hi]),(.1,.8),base=True)
            if i%2==0: s=nz(np.cross(d,(0,1,0))); m.card('FoliagePine',b-V(0,.1,0),L*.9,L*1.0,s+V(0,.5,0),ax,4,nn,np.array([lo,lo,hi,hi]),(.1,.8),base=True)
    for a in(0,1.05,2.1): d=V(math.cos(a),0,math.sin(a)); m.card('FoliagePine',(0,5.35,0),.55,.95,d,(0,1,0),4,(0,1,0),(1.1,1.1,1),(.6,1),base=True)
    m.save(dist=1.5)
def apple_tree():
    m=M('apple_tree',57); m.mat('FoliageApple','#86a04a'); m.mat('RoundApple','#c8402c'); p=trunk(m,1.6,.2,(.12,0),hexc='#83654e')
    for b in[(-.9,2.2,.2),(.95,2.3,.2),(.1,2.6,-.6)]: branch(m,'BarkTree',p[4],b,.11)
    L=[((-.8,2.4,.15),(.95,.8,.95)),((.85,2.5,.1),(.95,.82,.95)),((.05,3.1,-.1),(1.1,.85,1.05)),((.05,2.3,.75),(.95,.7,.75)),((.05,2.4,-.8),(.95,.75,.75))]; crown(m,'FoliageApple',L,170,.95,cells=(0,1))
    k=0
    while k<18:
        c,s=m.r.choice(L); y=m.r.uniform(-.35,.75); a=m.r.uniform(-.6,3.7); r=math.sqrt(1-y*y); p=np.array(c)+V(math.cos(a)*r,y,math.sin(a)*r)*np.array(s)*1.08
        if any(np.sum(((p-np.array(c2))/np.array(s2))**2)<.98 for c2,s2 in L): continue
        m.ball('RoundApple',p,.1,7,col=m.tone(.12,.03)*(np.array([1.05,1.6,1]) if m.r.random()<.2 else 1)); k+=1
    m.save(dist=1.2)
def bush(name='bush',col='#76903f',fl=None):
    m=M(name,58); m.mat('FoliageBush',col); crown(m,'FoliageBush',[((-.35,.42,.05),(.52,.48,.5)),((.35,.5,0),(.55,.55,.52)),((0,.38,.35),(.5,.4,.42))],58,.62,cells=(3,1,0),cc=(0,.1,0),sway=.4,low=-.1); 
    if fl:
        for i in range(24):
            a=m.r.uniform(0,6.3); y=m.r.uniform(.15,1); r=math.sqrt(1-y*y); q=V(math.cos(a)*r*.86,.16+y*.95,math.sin(a)*r*.82); bloom(m,q,m.r.uniform(.07,.1),srgb(m.r.choice(fl)),tilt=(q[0],q[1]*.8+.2,q[2]),bend=0,sway=.4)
    m.save(dist=.7)
def bush_flowers(): bush('bush_flowers','#6b8a45',['#e7a0a8','#f3d9d2','#d56f86','#f6efe0'])
def stump():
    m=M('stump',59); m.mat('BarkTree','#7d5f48'); m.mat('WoodCut','#c79f6a'); m.tube('BarkTree',[(0,-.05,0),(0,.12,0),(.02,.42,0)],[.46,.36,.33],11,capmat='WoodCut',capcol=(1,1,1),col=(1,1,1),j=.07)
    for i in range(5): a=i*1.3+m.r.uniform(-.2,.2); m.tube('BarkTree',[(math.cos(a)*.25,.2,math.sin(a)*.25),(math.cos(a)*.5,.06,math.sin(a)*.5),(math.cos(a)*.78,-.05,math.sin(a)*.78)],[.15,.1,.03],5,caps=(False,False),col=(.95,.95,.95))
    flowers(m,(.35,0,.35),.4,.3,4,['#f6efdc','#e9a23b'],(.1,.2),cards=3); m.save(dist=.5)
def log():
    m=M('log',60); m.mat('BarkTree','#7d5f48'); m.mat('WoodCut','#c79f6a'); m.tube('BarkTree',[(-1.1,.24,0),(-.4,.27,.03),(.4,.25,-.02),(1.1,.24,0)],[.27,.26,.25,.23],11,capmat='WoodCut',capcol=(1,1,1),col=(1,1,1),j=.06); m.tube('BarkTree',[(.35,.4,0),(.5,.72,.1)],[.08,.06],6,capmat='WoodCut',capcol=(1,1,1),col=(.95,.95,.95))
    m.mat('FoliageMoss','#7f9440'); [m.card('FoliageMoss',(x,.47,m.r.uniform(-.05,.08)),.5,.4,(0,1,.25),(1,0,m.r.uniform(-.6,.6)),3,(0,1,.2),(.9,.95,.8),(0,0)) for x in(-.7,-.35,.1)]
    flowers(m,(-.4,0,.32),1.0,.2,4,['#f6efdc'],(.1,.2),cards=4); m.save(dist=.5)
def rock(name,seed,size,sub=2,hexc='#b3a48f',extra=()):
    m=M(name,seed); m.mat('StoneRock',hexc); q=lambda p:np.sign(p)*np.abs(p)**.72
    m.blob('StoneRock',(0,size[1]*.36,0),size,sub,.2,1.4,(.95,.95,.97),flat=.6,cut=-.1,topcol=(1.18,1.14,1.05),shape=q)
    for c,s in extra: m.blob('StoneRock',c,s,1,.2,1.4,(.95,.95,.97),flat=.6,cut=-.08,topcol=(1.18,1.14,1.05),shape=q)
    m.mat('FoliageGrass','#a89a48'); 
    for i in range(6): a=m.r.uniform(0,6.3); d=V(math.cos(a),0,math.sin(a)); m.card('FoliageGrass',d*np.array(size)*.5+V(0,-.02,0),.5,.34,d+V(0,.5,0),(0,1,0),9,(0,1,.2),np.array([1,1,1])*m.r.uniform(.8,1.1),(0,.5),.7,base=True)
    m.save(dist=.7)
def rock_a(): rock('rock_a',61,(1.1,.72,.9),1)
def rock_b(): rock('rock_b',62,(1.9,1.3,1.5),2,extra=[((1.0,.2,.5),(.9,.6,.8))])
def whole(name,seed,size,sub,extra=()): # целый камень со всех сторон: такие катаются
    m=M(name,seed); m.mat('StoneRock','#b3a48f'); q=lambda p:np.sign(p)*np.abs(p)**.72
    m.blob('StoneRock',(0,size[1]*.36,0),size,sub,.2,1.4,(.95,.95,.97),flat=.6,cut=None,topcol=(1.18,1.14,1.05),shape=q)
    m.save(ao=False)
def boulder(): whole('boulder',62,(1.9,1.3,1.5),2)
def cobble(): whole('cobble',61,(1.1,.72,.9),1)
def rock_c(): rock('rock_c',63,(.62,.4,.5),1,extra=[((.45,.1,.2),(.4,.28,.35)),((-.3,.08,.3),(.35,.24,.3))])
def cliff(name,seed,W,H,D,towers):
    # слоистые красные скалы: столбы с уступами
    m=M(name,seed); m.mat('StoneCliff','#c67a4e'); m.mat('FoliageBush','#8c8f45')
    def tower(cx,cz,rx,rz,h,sd):
        n=18; ys=[-.6]; y=-.6; prof=[]; r=1.12
        lay=[]
        while y<h: 
            d=m.r.uniform(.5,1.7)*(h/10)**.5; lay.append((y,min(h,y+d),r)); y+=d; r*=m.r.choice([.985,.95,.97,1.02,.9])
        rows=[]
        for i,(a,b,rr) in enumerate(lay): rows+=[(a+.02,rr*1.0,i),(b-.06*min(1,(b-a)),rr*.985,i),(b,rr*.93,i)]
        def pt(a,yy,rr,i):
            c,s=math.cos(a),math.sin(a); e=(abs(c)**3.2+abs(s)**3.2)**(-1/3.2); p=V(c*e,0,s*e); k=1+.17*noise3(V(c*2.2+sd,yy*.12+sd,s*2.2))+.13*(abs(noise3(V(c*4+sd,sd,s*4)))*2-.4)+.05*noise3(V(c*5,yy*.9+i,s*5+sd)); return V(cx+p[0]*rx*rr*k,yy,cz+p[2]*rz*rr*k)
        P=[[pt(2*math.pi*q/n+.02*(j%3),y,rr,i) for q in range(n)] for j,(y,rr,i) in enumerate(rows)]
        lc={i:m.tone(.10,.04)*(1.12 if m.r.random()<.25 else 1)*(np.array([1.08,1.2,1.2]) if m.r.random()<.25 else 1) for i in range(len(lay))}
        for j in range(len(rows)-1):
            i=rows[j][2]; led=j%3==1
            for q in range(n):
                b,a=P[j][(q+1)%n],P[j][q]; d,c=P[j+1][q],P[j+1][(q+1)%n]; m.quad('StoneCliff',a,d,c,b,lc[i]*(1.2 if led else 1)*m.r.uniform(.94,1.06),lines=False)
        top=P[-1]; ce=np.mean(top,0)+V(0,.12,0); mid=[(p*.55+ce*.45)+V(0,m.r.uniform(0,.15),0) for p in top]
        for q in range(n): q2=(q+1)%n; m.quad('StoneCliff',top[q],mid[q],mid[q2],top[q2],np.array([1.22,1.25,1.2])*m.r.uniform(.95,1.05),lines=False); m.tri('StoneCliff',mid[q],ce,mid[q2],np.array([1.22,1.25,1.2])*m.r.uniform(.95,1.05))
        return h
    for t in towers: tower(*t,m.r.random()*50)
    # осыпь у подножия
    for i in range(12): a=m.r.uniform(0,6.3); s=m.r.uniform(.6,1.8); m.blob('StoneCliff',(math.cos(a)*W*.55,s*.15,math.sin(a)*D*.6),(s*1.2,s*.8,s),1,.2,1.4,m.tone(.12,.04)*.95,flat=.6,topcol=(1.2,1.2,1.15))
    for i in range(7):
        a=m.r.uniform(0,3.14); c=V(math.cos(a)*W*.56,.25,math.sin(a)*D*.62)
        for k in range(5): d=nz(V(m.r.uniform(-1,1),m.r.uniform(.2,1),m.r.uniform(-1,1))); m.card('FoliageBush',c+d*.35,1.0,.9,d+V(0,.3,.3),(0,1,0),m.r.choice([3,1]),d+V(0,.4,0),np.array([1,1,.9])*m.r.uniform(.8,1.1),(0,.3))
    # мягкие нормали: смешать грань и сглаженную
    m.save(dist=3.5,rays=16,power=.8)
def cliff_a(): cliff('cliff_a',71,10,10,7,[(-1.8,0,3.4,2.9,10.0),(2.6,.6,2.7,2.4,7.6),(.6,1.6,2.6,1.8,4.2)])
def cliff_b(): cliff('cliff_b',72,13,13,8,[(0,-.4,4.2,3.0,13.0),(-4.2,.6,2.4,2.3,8.5),(4.3,.4,2.3,2.4,9.6),(1.8,2.2,2.2,1.5,4.6)])
def cliff_c(): cliff('cliff_c',73,7,8,6,[(0,0,2.5,2.2,8.2),(2.3,.9,1.6,1.5,4.4)])
def reeds():
    m=M('reeds',74); m.mat('FoliageReed','#8f9a4a')
    for i in range(9): a=m.r.uniform(0,3.14); m.card('FoliageReed',(m.r.uniform(-.4,.4),-.05,m.r.uniform(-.3,.3)),1.1,m.r.uniform(1.3,1.7),(math.sin(a),.25,math.cos(a)),(0,1,0),11 if i%3 else 8,(math.sin(a)*.2,.8,.4),np.array([[.85,.88,.75]]*2+[[1.32,1.28,1.05]]*2)*m.r.uniform(.85,1.12),(0,1.2),.7,base=True)
    m.save()
def flw(name,seed,cols,n,h):
    m=M(name,seed); flowers(m,(0,0,0),.8,.7,n,cols,h,cards=8,sz=.06); m.save()
def flowers_a(): flw('flowers_a',75,['#f6efdc','#f3d25e','#e9a23b'],12,(.14,.36))
def flowers_b(): flw('flowers_b',76,['#9a8fd0','#d56f86','#f6efdc'],12,(.16,.42))
def tall_grass():
    m=M('tall_grass',77); m.mat('FoliageGrass','#a89a48')
    for i in range(8): a=i*.8+m.r.uniform(-.3,.3); m.card('FoliageGrass',(m.r.uniform(-.28,.28),-.03,m.r.uniform(-.22,.22)),m.r.uniform(.8,1.0),m.r.uniform(.5,.75),(math.sin(a),.3,math.cos(a)),(0,1,0),m.r.choice([8,9]),(math.sin(a)*.2,1,.3),np.array([[.85,.82,.72]]*2+[[1.35,1.28,1.02]]*2)*m.r.uniform(.88,1.12),(0,1),1,base=True)
    m.save()
def wheat_patch():
    m=M('wheat_patch',78); m.mat('FoliageWheat','#dba845')
    for i in range(20): a=i*2.4+m.r.uniform(-.2,.2); m.card('FoliageWheat',(((i%5)-2)*.3+m.r.uniform(-.1,.1),-.03,((i//5)-1.5)*.36+m.r.uniform(-.08,.08)),.85,m.r.uniform(.85,1.05),(math.sin(a),.3,math.cos(a)),(0,1,0),10,(math.sin(a)*.2,1,.3),np.array([[.6,.58,.55]]*2+[[1.12,1.1,1.0]]*2)*m.r.uniform(.88,1.1),(0,1),1,base=True)
    m.save()
