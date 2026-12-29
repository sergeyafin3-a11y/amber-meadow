from ranch import *
def soilgeo(name,hexc):
    m=M(name,80); m.mat('Soil',hexc); nx,nz_=14,18; L,W=1.6,1.5; P=[];C=[];UV=[]
    for j in range(nz_+1):
        z=-W/2+W*j/nz_
        for i in range(nx+1):
            x=-L/2+L*i/nx; e=min(1,(.5*L-abs(x))/.16)*min(1,(.5*W-abs(z))/.12); r=.5+.5*math.cos((z-(-.36 if z<0.01 else .38))*2*math.pi/.37); y=(.045+.075*r+.018*noise3(V(x*5,z*5,3)))*e-.03*(1-e)
            jx=x+m.r.uniform(-.03,.03)+(.05*noise3(V(z*3,1,x)) if e<1 else 0); P.append((jx,y,z+m.r.uniform(-.012,.012)+(.05*noise3(V(x*3,7,z)) if e<1 else 0))); C.append(np.array([1,1,1.])*(.72+.42*r)*(1 if e>.6 else .85)); UV.append((x,z))
    T=[]
    for j in range(nz_):
        for i in range(nx): a=j*(nx+1)+i; T+=[(a,a+nx+1,a+nx+2),(a,a+nx+2,a+1)]
    m.add('Soil',P,vnorm(np.array(P),np.array(T)),C,UV,(0,0),T,True)
    for i in range(26):
        x,z=m.r.uniform(-.8,.8),m.r.choice([-1,1])*m.r.uniform(.1,.76); s=m.r.uniform(.05,.1); m.blob('Soil',(x,.06 if abs(z)<.6 else .015,z),(s*1.4,s,s*1.2),0,.1,col=m.tone(.15)*1.02)
    m.save(ao=False)
def soil(): soilgeo('soil','#94653f')
def soil_wet(): soilgeo('soil_wet','#5f3f30')
def weed():
    m=M('weed',81); m.mat('FoliageWeed','#8a9a4c')
    for i in range(6): a=i*1.05+m.r.uniform(-.2,.2); d=V(math.cos(a),0,math.sin(a)); m.card('FoliageWeed',d*.03,.52,.42,-d*.6+V(0,.9,.1),d*.9+V(0,.75,0),14 if i%2 else 12,V(0,1,.2)+d*.3,np.array([[.75,.75,.7]]*2+[[1.2,1.15,.95]]*2)*m.r.uniform(.85,1.1),(0,.6),.8,base=True)
    for i in range(2): bloom(m,(m.r.uniform(-.1,.1),m.r.uniform(.22,.32),m.r.uniform(-.05,.1)),.05,srgb('#e9c33b'),stem=.22)
    m.save()
def bleaf(m,mat,b,d,l,w,col,up=.5,droop=.25,sway=.5,cup=.15,bend=.6):
    # широкий лист из 6 треугольников с жилкой: b основание, d направление
    b=np.asarray(b,float); d=nz(d); x=nz(np.cross(d,(0,1,0))) if abs(d[1])<.99 else V(1,0,0); u=np.cross(x,d); P=[];C=[]
    for t,ww in((0,.1),(.35,1.),(.72,.75),(1.,.0)):
        c=b+d*l*t+u*(up*math.sin(t*2.2)*l*.25)-V(0,droop*t*t*l,0); P+=[c-x*w/2*ww+u*cup*w*ww,c,c+x*w/2*ww+u*cup*w*ww]; k=np.asarray(col,float); C+=[np.append(k*(.8+.25*t),sway*t),np.append(k*(1.1+.2*t),sway*t),np.append(k*(.8+.25*t),sway*t)]
    T=[]
    for i in range(3): a=3*i; T+=[(a,a+1,a+4),(a,a+4,a+3),(a+1,a+2,a+5),(a+1,a+5,a+4)]
    n=nz(u*.7+V(0,.7,0)); N=[nz(n-x*.35),n,nz(n+x*.35)]*4; m.add(mat,P,N,np.array(C),[(.5,.5)]*12,(1,bend),T,True)
def sprout(m,mat,n,l,w,col,h=.08):
    for i in range(n): a=i*2*math.pi/n+m.r.uniform(-.3,.3); bleaf(m,mat,(0,h*.6,0),(math.cos(a),.8,math.sin(a)),l,w,col)
    m.leaf(mat,(0,-.02,0),(0,h,0),.02,col,(0,.2),.5,1,tip=.8)
def carrot(k):
    m=M('carrot_%d'%k,81+k); F=m.mat('FoliageCarrot','#7f9c45')
    if k==1:
        for i in range(5): a=i*1.25; d=V(math.cos(a),0,math.sin(a)); m.leaf(F,d*.03,d*.1+V(0,.14,0),.025,(1.1,1.1,1),(0,.4),.6,2)
    else:
        n,h=((7,.3) if k==2 else (10,.42))
        for i in range(n): a=i*2.4; d=V(math.cos(a),0,math.sin(a)); m.card(F,d*.03+V(0,.03,0),h*.95,h*1.15,-d*.6+V(0,.7,.25),d*(.75 if i%2 else .3)+V(0,1,0),12,V(0,1,.2)+d*.5,np.array([[.8,.8,.72]]*2+[[1.25,1.2,1]]*2)*m.r.uniform(.88,1.12),(0,.6),.8,base=True)
        if k==3:
            m.mat('RoundCarrot','#e07b2c')
            for x,z in((0,.0),(.09,.07),(-.09,.06)): m.push((x,-.02,z),RZ(-x*1.5)); m.lathe('RoundCarrot',[(.045,0),(.062,.05),(.055,.085),(.0,.1)],7,cols=[(.8,.8,.8),(1,1,1),(1.1,1.1,1),(1.1,1.1,1)]); m.pop()
    m.save(ao=False)
def carrot_1(): carrot(1)
def carrot_2(): carrot(2)
def carrot_3(): carrot(3)
def millet(k):
    m=M('millet_%d'%k,91+k); g=(1.05,1.15,.72) if k<3 else (1.25,1.1,.7); F=m.mat('FoliageMillet','#93a04c')
    n,h=((5,.16),(8,.45),(12,.66))[k-1]
    for i in range(n):
        a=i*2.4+m.r.uniform(-.3,.3); d=V(math.cos(a),0,math.sin(a)); r=.05+.02*(i%4); hh=h*m.r.uniform(.85,1.1); top=d*(r+.1*h)+V(0,hh,0); m.leaf(F,d*r,top,.022,np.array(g)*m.r.uniform(.85,1.05),(0,.5),.8,2,tip=.7)
        if k>1:
            for q in range(2): a2=a+q*2.6+.8; e=V(math.cos(a2),0,math.sin(a2)); t=.3+.28*q; b=d*r*(1-t)+top*t; m.leaf(F,b,b+e*.2+V(0,.12,0),.04,np.array(g)*m.r.uniform(.9,1.15),(t*.4,.6),.8,3,.12)
        if k==3:
            m.mat('FoliageGrain','#e2a93e'); d2=nz(d+V(m.r.uniform(-.4,.4),0,m.r.uniform(.0,.7))); pts=[top,top+d2*.07+V(0,.07,0),top+d2*.17+V(0,.05,0),top+d2*.25-V(0,.05,0)]; 
            P=[];N=[];C=[];T=[]; rr=[.01,.03,.034,.01]; ns=5
            for j,p in enumerate(pts):
                for s in range(ns): b=2*math.pi*s/ns; o=np.cross(d2,(0,1,0))*math.cos(b)+V(0,1,0)*math.sin(b); P.append(p+o*rr[j]*(1+.25*((s+j)%2))); N.append(o); C.append(np.append(np.array([1,1,1.])*(1.15 if (s+j)%2 else .82),.7))
            for j in range(3):
                for s in range(ns): a_=j*ns+s;b_=j*ns+(s+1)%ns; T+=[(a_,b_,b_+ns),(a_,b_+ns,a_+ns)]
            m.add('FoliageGrain',P,N,np.array(C),[(.5,.5)]*len(P),(1,.8),T,True)
    m.save(ao=False)
def millet_1(): millet(1)
def millet_2(): millet(2)
def millet_3(): millet(3)
def pumpkingeo(m,c,r,col=(1,1,1),mat='RoundPumpkin'):
    m.push(c,RX(m.r.uniform(-.15,.2))@RZ(m.r.uniform(-.15,.15))@RY(m.r.uniform(0,6))); pr=[(.25,-.78),(.72,-.68),(1,-.2),(1.02,.18),(.8,.6),(.38,.78),(.1,.66)]; m.lathe(mat,[(a*r,b*r) for a,b in pr],24,cols=[np.array(col)*t for t in(.6,.75,.95,1.05,1.15,1.1,.8)],ribs=(8,.15,.6)); m.tube('WoodStem',[(0,.6*r,0),(.03,.85*r,0),(.12*r+.03,1.08*r,.05)],[.075*r*2,.05*r*2,.045*r*2],6,col=(1,1,1)); m.pop()
def pumpkin(k):
    m=M('pumpkin_%d'%k,95+k); F=m.mat('FoliagePumpkin','#76913f'); m.mat('WoodStem','#7d8a45')
    if k==1: sprout(m,F,4,.2,.15,(1.1,1.1,1),.1)
    else:
        n=8 if k==2 else 11; R=.42 if k==2 else .58
        for i in range(n):
            a=i*2.4; r=R*math.sqrt((i+.8)/n); d=V(math.cos(a),0,math.sin(a)); b=d*r*.55+V(0,m.r.uniform(.12,.26),0); m.leaf(F,d*r*.3,b,.03,(.85,.95,.7),(0,.2),.5,1,tip=.8); bleaf(m,F,b-d*.06,d+V(0,.12,0),m.r.uniform(.3,.4),m.r.uniform(.32,.42),np.array([1.05,1.08,.95])*m.r.uniform(.85,1.12),up=.3,cup=.1)
        if k==2: m.mat('RoundPumpkin','#a8a83e'); pumpkingeo(m,(.12,.12,.2),.11); [bloom(m,(x,.3,z),.1,srgb('#f0b63a'),stem=.2) for x,z in((-.25,.1),(.2,-.15))]
        else: m.mat('RoundPumpkin','#e0802f'); pumpkingeo(m,(.05,.24,.12),.33); pumpkingeo(m,(-.42,.16,.32),.2,(1.05,1.12,1))
    m.save(ao=k>2,dist=.4,ground=False)
def pumpkin_1(): pumpkin(1)
def pumpkin_2(): pumpkin(2)
def pumpkin_3(): pumpkin(3)
def sunhead(m,c,r,tilt,back='FoliageSun'):
    c=np.asarray(c,float); n=nz(tilt); x=nz(np.cross((0,1,0) if abs(n[1])<.95 else (0,0,1),n)); y=np.cross(n,x); m.mat('FoliageBloom','#ffffff'); sw=1.
    for ring_,(k,l,o,cc) in enumerate(((14,1.0,0,'#fccb3e'),(12,.82,.2,'#ffdf6b'))):
        for i in range(k):
            a=2*math.pi*i/k+o; d=x*math.cos(a)+y*math.sin(a); s=np.cross(n,d); p=c+n*.01*(ring_+1); q=p+d*r*.42; col=srgb(cc)*m.r.uniform(.88,1.1); P=[q-s*r*.05,q+s*r*.05,p+d*r*.75+s*r*.12+n*r*.05,p+d*r*l*1.05+n*r*.0,p+d*r*.75-s*r*.12+n*r*.05]; C=np.array([np.append(col*t,sw) for t in(.72,.72,1.,1.12,1.)]); m.add('FoliageBloom',P,[nz(n+d*.4)]*5,C,[(.5,.5)]*5,(1,.5),[(0,1,2),(0,2,4),(4,2,3)],True)
    P=[c+n*r*.13];C=[np.append(srgb('#7a4a22'),sw)];N=[n]; K=10
    for rr,h,cc in((.25,.12,'#6b3d1f'),(.45,.05,'#8a5526'),(.5,.0,'#4c2c18')):
        for i in range(K): a=2*math.pi*i/K; d=x*math.cos(a)+y*math.sin(a); P.append(c+d*r*rr+n*r*h);C.append(np.append(srgb(cc)*(1.1 if i%2 else .9),sw));N.append(nz(n+d*rr*1.3))
    T=[(0,1+i,1+(i+1)%K) for i in range(K)]
    for j in range(2):
        for i in range(K): a=1+j*K+i;b=1+j*K+(i+1)%K; T+=[(a,a+K,b+K),(a,b+K,b)]
    m.add('FoliageBloom',P,N,np.array(C),[(.5,.5)]*len(P),(1,.5),T,True)
def sunflower(k):
    m=M('sunflower_%d'%k,100+k); F=m.mat('FoliageSun','#7f9742')
    if k==1: sprout(m,F,4,.16,.11,(1.1,1.1,1),.1)
    else:
        H=.75 if k==2 else 1.35; top=V(.03,H,.05); m.leaf(F,(0,-.02,0),top*V(.5,.6,.5),.045,(.9,.95,.75),(0,.35),.4,2,tip=1); m.leaf(F,top*V(.5,.6,.5),top,.04,(1,1.05,.8),(.35,1),.4,1,tip=.8); m.leaf(F,V(0,0,0),V(.0,H*.6,.02),.045,(.8,.85,.7),(0,.35),.4,2,tip=1,nrm=(1,.3,0)) 
        for i in range(4 if k==2 else 6): a=i*2.4+.4; t=.22+.62*i/(6 if k>2 else 4.5); l=.34*(1.15-t*.5); bleaf(m,F,(0,H*t,.0),(math.cos(a),.35,math.sin(a)),l,l*.72,np.array([1.05,1.05,.95])*m.r.uniform(.88,1.12),up=.5,droop=.35,sway=.5+t*.3,bend=.4)
        if k==2:
            m.blob(F,top+V(0,.03,0),(.13,.14,.13),0,.05); g=m.g[F][-1]; m.g[F][-1]=(g[0],g[1],np.hstack([g[2][:,:3],np.full((len(g[2]),1),1.)]),g[3]*0+.5,np.tile([1.,.4],(len(g[0]),1)),g[5],True)
            for i in range(6): a=i*1.05; m.leaf('FoliageBloom' if m.mat('FoliageBloom','#ffffff') else '',top+V(math.cos(a)*.05,.06,math.sin(a)*.05),top+V(math.cos(a)*.09,.16,math.sin(a)*.09),.045,srgb('#e9b73a'),(1,1),.4,1,tip=.2)
        else: sunhead(m,top+V(0,.04,.03),.27,(.05,.85,.6))
    m.save(ao=False)
def sunflower_1(): sunflower(1)
def sunflower_2(): sunflower(2)
def sunflower_3(): sunflower(3)
def hoe():
    m=M('hoe',110); mats(m,'Wood','MetalDark'); m.tube('Wood',[(0,-.25,0),(0,.4,.004),(0,.95,0)],[.017,.015,.018],7); m.tube('MetalDark',[(0,.9,0),(0,.98,0)],.026,7,col=(1.3,1.3,1.35)); 
    a,b,c,d=V(0,.965,-.03),V(0,.965,.03),V(.19,.925,.075),V(.19,.925,-.075); n=V(.0,.012,0); C=(1.7,1.75,1.8); m.quad('MetalDark',a+n,b+n,c+n,d+n,C); m.quad('MetalDark',d-n,c-n,b-n,a-n,np.array(C)*.8); m.quad('MetalDark',d-n,d+n,c+n,c-n,np.array(C)*1.2); m.quad('MetalDark',a-n,a+n,d+n,d-n,C,lines=False); m.quad('MetalDark',c-n,c+n,b+n,b-n,C,lines=False); m.save(ao=False)
def watering_can():
    m=M('watering_can',111); m.mat('PaintCan','#6f98a0'); m.mat('MetalDark',PAL['MetalDark']); K='PaintCan'
    # ручка вдоль +Y в руке, лейка висит по +X (вниз), носик вперёд (+Y)
    m.push((.21,-.02,0),RZ(math.pi/2)) # местный верх -> -X (к руке)
    m.lathe(K,[(0,-.13),(.115,-.13),(.12,-.1),(.11,.08),(.09,.11)],12,cols=[(.7,.7,.7),(.8,.8,.8),(1,1,1),(1.08,1.08,1.08),(1.15,1.15,1.1)]); m.lathe('MetalDark',[(.09,.09),(0,.09)],12,cols=[(.5,.5,.5)]*2)
    strip(m,K,circ(.122,-.07,12),circ(.122,-.045,12),(1.35,1.3,1.2)); m.tube(K,[(.09,-.07,0),(.22,.03,0),(.33,.13,0)],[.028,.022,.018],7); m.tube(K,[(.32,.12,0),(.365,.16,0)],[.02,.05],9,capcol=(.55,.55,.55)); m.tube(K,[(.07,.1,0),(.05,.19,0),(-.05,.2,0),(-.12,.1,0),(-.11,-.04,0)],.012,5,caps=(False,False)); m.pop(); m.save(ao=False)
def brush():
    m=M('brush',112); mats(m,'Wood'); m.mat('HayBristle','#e0c48a'); m.mat('ClothStrap','#8a4f35'); m.box('Wood',(.015,0,0),(.03,.17,.075),j=.003,taper=(1,.9)); m.box('HayBristle',(.048,0,0),(.036,.155,.065)); m.tube('ClothStrap',[(.01,0,-.04),(-.035,0,-.02),(-.035,0,.02),(.01,0,.04)],.012,5); m.save(ao=False)
