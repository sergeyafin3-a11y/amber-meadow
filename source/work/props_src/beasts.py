from animals import *
import skin,copy
SRC='/root/dl/qs/public/glb/animals_pack/'
def beast(name,src,scale,matmap,paint,clips,extra=None):
    j,B=skin.load(SRC+src); G=skin.glob(j); s=j['skins'][0]; ibm=skin.acc(j,B,s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); J=np.array([G[k]@q for k,q in zip(s['joints'],ibm)]); sc=np.array(scale,float)
    buf=bytearray();acs=[];vs=[]
    def put(a,ct,ty,tgt=None,mm=False,norm=False):
        while len(buf)%4: buf.append(0)
        v=dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes); 
        if tgt: v['target']=tgt
        vs.append(v); d=dict(bufferView=len(vs)-1,componentType=ct,count=len(a),type=ty)
        if norm: d['normalized']=True
        if mm: d['min']=a.min(0).tolist();d['max']=a.max(0).tolist()
        buf.extend(a.tobytes()); acs.append(d); return len(acs)-1
    mats=[];meshes=[];nt=0
    def mi(nm,h):
        if nm not in [x[0] for x in mats]: mats.append((nm,h))
        return [x[0] for x in mats].index(nm)
    byname={n.get('name'):i for i,n in enumerate(j['nodes'])}
    acc_=[]
    for m in j['meshes']:
        grp={}
        for q in m['primitives']:
            a=q['attributes']; on=j['materials'][q['material']]['name']; P,N,W,I=[skin.acc(j,B,a[k]) for k in('POSITION','NORMAL','WEIGHTS_0','JOINTS_0')]; T=skin.acc(j,B,q['indices']).reshape(-1,3).astype(int)
            X=np.einsum('vk,vkij,vj->vi',W/W.sum(1,keepdims=True),J[I],np.hstack([P,np.ones((len(P),1))]))[:,:3]*sc; NN=np.einsum('vk,vkij,vj->vi',W,J[I][:,:,:3,:3],N); NN/=np.maximum(np.linalg.norm(NN,axis=1,keepdims=True),1e-9)
            nm,h=matmap[on]; C=paint(on,X,NN); grp.setdefault((nm,h),[]).append((P,N,W,I,X,C,T))
        pr=[]
        for (nm,h),l in grp.items():
            P,N,W,I,X,C=[np.vstack([x[i] for x in l]) for i in range(6)]; o=0;T=[]
            for x in l: T.append(x[6]+o);o+=len(x[0])
            T=np.vstack(T); nt+=len(T); C=np.hstack([C[:,:3]*.5,C[:,3:4]])
            pr.append(dict(attributes=dict(POSITION=put(P.astype('f4'),5126,'VEC3',34962,True),NORMAL=put(N.astype('f4'),5126,'VEC3',34962),COLOR_0=put((np.clip(C,0,1)*255).astype('u1'),5121,'VEC4',34962,norm=True),TEXCOORD_0=put(X[:,[2,1]].astype('f4'),5126,'VEC2',34962),TEXCOORD_1=put(np.stack([X[:,0],X[:,0]*0],1).astype('f4'),5126,'VEC2',34962),JOINTS_0=put(I.astype('u1'),5121,'VEC4',34962),WEIGHTS_0=put(W.astype('f4'),5126,'VEC4',34962)),indices=put(T.astype('u2').reshape(-1,1),5123,'SCALAR',34963),material=mi(nm,h)))
        meshes.append(dict(name=m['name'],primitives=pr))
    s2=dict(joints=s['joints'],inverseBindMatrices=put(ibm.transpose(0,2,1).reshape(-1,16).astype('f4'),5126,'MAT4')); 
    if 'skeleton' in s: s2['skeleton']=s['skeleton']
    nodes=copy.deepcopy(j['nodes'])
    if extra:
        em=M(name+'_x'); extra(em); hb,HM=em.bone,None
        pr=[]
        for mt,l in em.g.items():
            P,N,C,U,U2=[np.vstack([x[i] for x in l]) for i in range(5)]; o=0;T=[]
            for x in l: T.append(x[5]+o);o+=len(x[0])
            T=np.vstack(T); nt+=len(T); C=C.copy();C[:,:3]*=.5; pr.append(dict(attributes=dict(POSITION=put((P/sc).astype('f4'),5126,'VEC3',34962,True),NORMAL=put(N.astype('f4'),5126,'VEC3',34962),COLOR_0=put((np.clip(C,0,1)*255).astype('u1'),5121,'VEC4',34962,norm=True),TEXCOORD_0=put(P[:,[2,1]].astype('f4'),5126,'VEC2',34962),TEXCOORD_1=put(np.stack([P[:,0],P[:,0]*0],1).astype('f4'),5126,'VEC2',34962)),indices=put(T.astype('u2').reshape(-1,1),5123,'SCALAR',34963),material=mi(mt,em.col[mt])))
        meshes.append(dict(name='HeadExtra',primitives=pr)); b=byname[hb]; X=np.linalg.inv(G[b]); t=X[:3,3]; sx=np.linalg.norm(X[:3,0]); R=X[:3,:3]/sx
        w=math.sqrt(max(0,1+R[0,0]+R[1,1]+R[2,2]))/2
        if w>.05: q=[(R[2,1]-R[1,2])/4/w,(R[0,2]-R[2,0])/4/w,(R[1,0]-R[0,1])/4/w,w]
        else:
            k=int(np.argmax(np.diag(R))); a,c=(k+1)%3,(k+2)%3; S=math.sqrt(1+R[k,k]-R[a,a]-R[c,c])*2; q=[0]*4; q[k]=S/4;q[a]=(R[a,k]+R[k,a])/S;q[c]=(R[c,k]+R[k,c])/S;q[3]=(R[c,a]-R[a,c])/S
        nodes.append(dict(name='HeadExtra',mesh=len(meshes)-1,translation=t.tolist(),rotation=[float(x) for x in q],scale=[float(sx)]*3)); nodes[b].setdefault('children',[]).append(len(nodes)-1)
    an=[]
    for A in j['animations']:
        n=A['name'].split('|')[-1]
        if n not in clips: continue
        sm=[];ch=[]; cache={}
        for c in A['channels']:
            if c['target']['path']=='scale': continue
            q=A['samplers'][c['sampler']]; t=skin.acc(j,B,q['input']); 
            if q['input'] not in cache: cache[q['input']]=put(t.astype('f4'),5126,'SCALAR',mm=True)
            o=skin.acc(j,B,q['output']); 
            if np.ptp(o,0).max()<1e-5: o=o[:1]; t0=np.zeros((1,1),'f4'); cache.setdefault('z',put(t0,5126,'SCALAR',mm=True)); ip=cache['z']
            else: ip=cache[q['input']]
            sm.append(dict(input=ip,output=put(o.astype('f4'),5126,'VEC%d'%o.shape[1]),interpolation=q.get('interpolation','LINEAR') if q.get('interpolation')!='CUBICSPLINE' else 'LINEAR')); ch.append(dict(sampler=len(sm)-1,target=c['target']))
        an.append(dict(name=clips[n]+'-loop',samplers=sm,channels=ch))
    for n in nodes:
        n.pop('camera',None)
    roots=j['scenes'][0]['nodes']; nodes.append(dict(name=name,children=roots,scale=[float(x) for x in sc]))
    while len(buf)%4: buf.append(0)
    J=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[len(nodes)-1])],nodes=nodes,meshes=meshes,skins=[s2],animations=an,materials=[dict(name=n,pbrMetallicRoughness=dict(baseColorFactor=[*map(float,srgb(h)),1.],metallicFactor=0.,roughnessFactor=1.)) for n,h in mats],accessors=acs,bufferViews=vs,buffers=[dict(byteLength=len(buf))])
    js=json.dumps(J,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); b=bytes(buf); open(OUT+name+'.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(b))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(b),b'BIN\0')+b); print(name,'tri',nt,[a['name'] for a in an],len(b)//1024,'KB')
CL={'Idle':'idle','Walk':'walk','Eating':'eat','Gallop':'run'}
def cow():
    S=.30
    def paint(on,X,N):
        a=np.zeros(len(X)); C=np.ones((len(X),3)); y=X[:,1]; C*=(.8+.25*np.clip(y/1.3,0,1))[:,None]*(1+.1*N[:,[1]])
        if on in('Main','Main_Light'):
            a=.5+1.1*np.array([noise3(p*V(2.6,2.0,1.9)+V(5.2,1.3,8.1))-.03 for p in X/.30*.335])
        return np.hstack([C,np.clip(a,0,1)[:,None]])
    beast('cow','Cow.glb',(S,S,S),{'Main':('FurSkinCow','#f0e2ca'),'Main_Light':('FurSkinCow','#f0e2ca'),'Muzzle':('FurMuzzle','#d9a08c'),'Hooves':('FurHoof','#5a463a'),'Eye_Black':('FurEye','#1d1614'),'Eye_White':('FurGlint','#f5efe4'),'Horns':('FurHorn','#d9c49a')},paint,CL)
def goat():
    S=.27
    def paint(on,X,N):
        a=np.zeros(len(X)); y=X[:,1]; C=np.ones((len(X),3))*(.86+.16*np.clip(y/.9,0,1))[:,None]*(1+.1*N[:,[1]])
        if on in('Main','Main_Light','Main_Dark','Eye_Lighter'):
            k=np.array([noise3(p*4.2+V(2.7,6.1,1.9)) for p in X]); a=np.maximum(.5+1.1*(k-.1),np.clip(.5+(.33-y)*3,0,1))
        return np.hstack([C,np.clip(a,0,1)[:,None]])
    def extra(m):
        m.bone='Head'; m.mat('FurHorn','#a08a68'); m.mat('FurSkin','#efe4cf'); H=V(-.06,3.81,1.85)*S*V(1.12,1,1) 
        for s in(-1,1):
            pts=[H+V(s*.028,.10,.03),H+V(s*.05,.18,.0),H+V(s*.075,.235,-.06),H+V(s*.1,.25,-.13),H+V(s*.125,.235,-.19)]; m.tube('FurHorn',pts,[.024,.021,.016,.011,.003],7,caps=(False,False),col=(1,1,1),ends=False)
        b=H+V(.02,-.075,.17)
        m.tube('FurSkin',[b,b+V(0,-.07,.01),b+V(.004,-.14,-.005)],[.03,.026,.003],7,caps=(False,False),col=(.92,.86,.78),ends=False)
    beast('goat','Deer.glb',(S*1.12,S,S),{'Main':('FurSkinGoat','#efe4cf'),'Main_Light':('FurSkinGoat','#efe4cf'),'Main_Dark':('FurSkinGoat','#efe4cf'),'Eye_Lighter':('FurSkinGoat','#efe4cf'),'Hooves':('FurHoof','#5a463a'),'Eye_Black':('FurEye','#1d1614'),'Eye_White':('FurGlint','#f5efe4')},paint,CL,extra)
