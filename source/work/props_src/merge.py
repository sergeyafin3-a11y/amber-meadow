# Слить поверхности предмета с похожими материалами в одну (меньше вызовов отрисовки): цвет материала уходит в цвет вершин.
# python3 merge.py <исходники> <куда>. Материалы *Mix: COLOR.rgb = sqrt(цвет), см. uniform sq в шейдерах.
import json,struct,sys,glob,os,numpy as np
SKIP='tree_a tree_b tree_c tree_autumn birch pine apple_tree cow goat butterfly'.split()
CL=[('WoodMix',('Wood','Plank','Trim','Paint','Shingle','Roof')),('StoneMix',('Stone','Brick','Metal','Plaster')),('RoundMix',('Round','Fur','Rope','Cloth','Water')),('FoliageMix',('Foliage',)),('GlowMix',('Glow',)),('HayMix',('Hay','Soil'))]
THIN=dict(flower_bed=.45,lantern_post=.45,bakery=.6,cottage_a=.6,cottage_b=.6,cottage_c=.6,house=.65,gate_arch=.65,race_arch=.6,signpost=.6,stall=.6,beehive=.7,hurdle=.7) # сколько цветов и листьев оставить
def thin(T,keep,n):
    p=np.arange(n)
    while True: # связные кусочки листвы
        q=np.minimum.reduce([p[T[:,0]],p[T[:,1]],p[T[:,2]]]); r=p.copy()
        for i in range(3): np.minimum.at(r,T[:,i],q)
        if (r==p).all(): break
        p=r
    ids=np.unique(p[T[:,0]]); ok=np.random.default_rng(3).random(len(ids))<keep; return T[ok[np.searchsorted(ids,p[T[:,0]])]]
SMALL='lantern_post signpost mailbox milk_cans barrel bucket trough wheelbarrow wagon hay_bale crate baskets stall picnic firewood old_wheel beehive laundry_line stump watering_can hoe scarecrow hay_fork hurdle flags log board_sign doghouse grandstand race_arch tent pumpkin_2 pumpkin_3'.split() # мелочи: всё, кроме листвы, сена и воды, одной поверхностью
def cls1(n,nm):
    if nm in SMALL and not n.startswith(('Foliage','Glow','Hay','Soil','Water')): return 'WoodMix'
    return cls(n)
def cls(n):
    for c,ks in CL:
        if any(n.startswith(k) for k in ks): return c
    return None
# в режиме Compatibility шейдер умножает цвета в sRGB, поэтому и здесь считаем в sRGB
enc=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055)
dec=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
CT={5121:('u1',1),5123:('<u2',2),5125:('<u4',4),5126:('<f4',4)}; NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
def run(f,out):
    d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); b=d[28+n:]; nm=os.path.basename(f)[:-4]
    if nm in SKIP or 'skins' in j or 'images' in j: open(out,'wb').write(d); return 0,0
    def rd(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t,s=CT[a['componentType']]; c=NC[a['type']]; assert 'byteStride' not in v
        return np.frombuffer(b,t,a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
    buf=bytearray(); acc=[]; vs=[]; mats=[]; mk={}
    def put(a,ty,tgt=None,norm=False,mm=False):
        while len(buf)%4: buf.append(0)
        v=dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes); 
        if tgt: v['target']=tgt
        vs.append(v); q=dict(bufferView=len(vs)-1,componentType={'uint8':5121,'uint16':5123,'uint32':5125,'float32':5126}[a.dtype.name],count=len(a),type=ty)
        if norm: q['normalized']=True
        if mm: q['min']=np.atleast_1d(a.min(0)).tolist(); q['max']=np.atleast_1d(a.max(0)).tolist()
        buf.extend(a.tobytes()); acc.append(q); return len(acc)-1
    def mat(name,col):
        k=(name,tuple(np.round(col,4)))
        if k not in mk: mk[k]=len(mats); mats.append(dict(name=name,pbrMetallicRoughness=dict(baseColorFactor=[*map(float,dec(np.asarray(col,float))),1.],metallicFactor=0.,roughnessFactor=1.)))
        return mk[k]
    s0=s1=0
    for m in j['meshes']:
        g={}
        for p in m['primitives']:
            M=j['materials'][p['material']]; A=p['attributes']; s0+=1; c=cls1(M['name'],nm) or M['name']
            P,N,U,U2=[rd(A[k]).astype('f4') for k in('POSITION','NORMAL','TEXCOORD_0','TEXCOORD_1')]; C=rd(A['COLOR_0'])/255.; al=enc(np.array(M['pbrMetallicRoughness']['baseColorFactor'][:3]))
            g.setdefault(c,[]).append((P,N,C,U,U2,(thin(rd(p['indices']).reshape(-1,3).astype('i8'),THIN[nm],len(P)) if nm in THIN and c=='FoliageMix' else rd(p['indices']).reshape(-1,3).astype('i8')),al,M['name']))
        pr=[]
        for c,L in g.items():
            if len(L)==1: P,N,C,U,U2,T,al,name=L[0]; col=al
            else:
                name=c; X=[l[2][:,:3]*2*l[6] for l in L]; X=np.vstack(X); col=np.clip(X.max(0),.02,1); rgb=np.sqrt(np.clip(X/col,0,1)); C=np.hstack([rgb,np.vstack([l[2] for l in L])[:,3:]]); P,N,U,U2=[np.vstack([l[i] for l in L]) for i in(0,1,3,4)]; o=0;T=[]
                for l in L: T.append(l[5]+o); o+=len(l[0])
                T=np.vstack(T)
            us=np.unique(T); mp=np.zeros(len(P),'i8'); mp[us]=np.arange(len(us)); T=mp[T]; P,N,C,U,U2=[v[us] for v in(P,N,C,U,U2)]
            P=np.round(P*512)/512; N=np.round(N*48)/48; N=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-6); U=np.round(U*256)/256; U2=np.round(U2*256)/256; C=np.round(C*127)/127 # грубее шаг: файл сборки легче, глазу не видно
            s1+=1; T=T.reshape(-1,1).astype('u2' if len(P)<65535 else 'u4')
            pr.append(dict(attributes=dict(POSITION=put(P.astype('f4'),'VEC3',34962,mm=True),NORMAL=put(N.astype('f4'),'VEC3',34962),COLOR_0=put((C*255+.5).astype('u1'),'VEC4',34962,norm=True),TEXCOORD_0=put(U.astype('f4'),'VEC2',34962),TEXCOORD_1=put(U2.astype('f4'),'VEC2',34962)),indices=put(T,'SCALAR',34963),material=mat(name,col)))
        m['primitives']=pr
    for an in j.get('animations',[]):
        for s in an['samplers']:
            for k in('input','output'): i=s[k]; s[k]=put(rd(i).copy(),j['accessors'][i]['type'],mm=True)
    while len(buf)%4: buf.append(0)
    j.update(accessors=acc,bufferViews=vs,buffers=[dict(byteLength=len(buf))],materials=mats); q=json.dumps(j,separators=(',',':')).encode(); q+=b' '*(-len(q)%4)
    open(out,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(q)+len(buf))+struct.pack('<I4s',len(q),b'JSON')+q+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf)); return s0,s1
a=b_=0
for f in sorted(glob.glob(sys.argv[1]+'/*.glb')):
    x,y=run(f,sys.argv[2]+'/'+os.path.basename(f)); a+=x; b_+=y
print('поверхностей',a,'->',b_)
