from hprev import *
from parts import *; from hanim import *; from human import nz
from prev import srgb
import pickle, hprev
S=.228
def wd(P): return np.array(P,float).reshape(-1,3)*S
def dog():
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='/root/dl/qs/public/glb/animals_pack/ShibaInu.glb'); o=bpy.data.objects['ShibaInu']; gn=[g.name for g in o.vertex_groups]
    bm=bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-3); names=[m.name for m in o.data.materials]
    bmesh.ops.join_triangles(bm,faces=bm.faces,angle_face_threshold=.9,angle_shape_threshold=1.2,cmp_materials=True)
    m=bpy.data.meshes.new('b'); bm.to_mesh(m); h=bpy.data.objects.new('b',m); bpy.context.scene.collection.objects.link(h)
    for g in gn: h.vertex_groups.new(name=g)
    s=h.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=1; dg=bpy.context.evaluated_depsgraph_get(); m2=bpy.data.meshes.new_from_object(h.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg)
    V=np.array([v.co for v in m2.vertices])*S; F=[list(p.vertices) for p in m2.polygons]; M=[names[p.material_index] for p in m2.polygons]; W=np.zeros((len(V),len(gn)))
    for i,v in enumerate(m2.vertices):
        for g in v.groups: W[i,g.group]=g.weight
    E=np.array([e.vertices[:] for e in m2.edges])
    for _ in range(2): W=.5*W+.5*nbavg(W,E,len(V))
    R=pickle.load(open('/root/work/out/shiba.pkl','rb')); rig,src=make_rig(R,wd); rig.parent['Ear1_L']=rig.parent['Ear1_R']='Head'; r=rig.rest
    # soft white mask instead of hard material borders
    lt=np.zeros(len(V)); ct=np.zeros(len(V))
    for f,mm in zip(F,M): lt[f]+=(mm=='Main_Light'); ct[f]+=1
    lt/=np.maximum(ct,1); 
    for _ in range(3): lt=.4*lt+.6*nbavg(lt[:,None],E,len(V))[:,0]
    N=normals(V,F); cv=((nbavg(V,E,len(V))-V)*N).sum(1); C=np.c_[np.zeros(len(V)),lt,np.zeros(len(V)),np.clip(.5-cv/.002*.3,.1,.9)]; C[:,0]=lt; C[:,1]=.5; C[:,3]=1
    mp=np.zeros((len(gn),len(rig.names)))
    for i,g in enumerate(gn):
        if ren(g) in rig.names: mp[i,rig.names.index(ren(g))]=1
    W=W@mp; G={'Main':'Fur','Main_Light':'Fur','Black':'Nose','Eyes_White':'EyeWhite','Eyes_Pupil':'Eye','Eyes_Black':'EyeBlack'}
    body=dict(V=V,F=F,mat=[G[m] for m in M],W=W,C=C); ev=np.unique(sum([f for f,m in zip(F,M) if m.startswith('Eyes')],[])); K=V.copy(); zc=V[ev,2].mean(); K[ev,2]=zc-.004+(V[ev,2]-zc)*.12; body['keys']={'blink':K}
    SS=Surf(V,F,W,N); ac=part(); ax=nz(r['Neck2']-r['Neck1']); c=(r['Neck1']*.45+r['Neck2']*.55); e1=np.array((1.,0,0)); e2=np.cross(ax,e1); pts=[]
    for a in np.linspace(0,2*np.pi,18,endpoint=False):
        d=e1*np.cos(a)+e2*np.sin(a); h_=SS.ray(c+d*.4,-d); pts.append(h_[0]+d*.004)
    tube(ac,pts,.0055,'Collar',[SS.weights(p) for p in pts],n=5,flat=2.2,side=[ax]*18,closed=True)
    lo=min(pts,key=lambda p:p[1]*1.0+p[2]*.6); w=SS.weights(lo); q=lo+np.array((0,-.008,-.022)); tube(ac,[q+np.array((0,-.003,0)),q+np.array((0,.003,0))],[.015,.015],'Buckle',[w]*2,n=8)
    for k in('SaddlePoint',): pass
    return dict(Dog=body,Collar=ac),rig,R,src
def replant(raw,v,T,r,thr=.022):
    N=len(raw); out=[{k:(q[0].copy(),q[1],q[2]) for k,q in x[2].items()} for x in raw]; rep={}
    for leg in('FL','FR','BL','BR'):
        y=np.array([x[2][leg][0][1] for x in raw]); z=np.array([x[2][leg][0][2] for x in raw]); st=z<z.min()+thr; best=(0,0)
        for i in range(N):
            k=0
            while k<N and st[(i+k)%N] and (k==0 or y[(i+k)%N]>y[(i+k-1)%N]-.005): k+=1
            if k>best[1]: best=(i,k)
        i,k=best; k=min(k,5); ii=[(i+j)%N for j in range(k)]; mid=(k-1)/2; ym=y[ii].mean(); dv=[ym+v*T/N*(j-mid)-y[q] for j,q in enumerate(ii)]; xs=[i+j for j in range(k)]+[i+N]; dv=dv+[dv[0]]; rep[leg]=(i,k)
        for j in range(N):
            a=i+j; p=out[a%N][leg]; p[0][1]+=np.interp(a,xs,dv); p[0][0]*=.85
            if a%N in ii: p[0][2]=r['FrontHoof_L' if leg[0]=='F' else 'BackHoof_L'][2]
    return out,rep
def clips(rig,R,src):
    A=HorseAnim(R,rig,src,S); A.fs=-1.; A.minz=.012; r=rig.rest; A.kap=1.0; C={};info={}
    def conv(name,clip,mod=None,rate=1.,plant=False):
        n0=len(R['clips'][clip])-1; n=round(n0/24*30/rate); fr=[]; A.de={}
        for i in range(n+1):
            a=(i%n)/n; D,off,tg=A.orig(clip,a*n0)
            if plant: tg={l:(r[('FrontHoof_' if l[0]=='F' else 'BackHoof_')+l[1]]+np.array((0,plant[l],0)),np.eye(3),np.eye(3)) for l in tg}
            if mod: mod(a,D,off,tg)
            fr.append(A.legs(D,off,tg))
        C[name]=fr; info[name]=dict(len=round(n/30,3),deficit={k:round(float(x),3) for k,x in A.de.items()})
    def wag(D,a,k,amp,up=0):
        B=D['Back']
        for i in(1,2,3): D['Tail%d'%i]=B@RZ(amp*(.5+.25*i)*np.sin(2*np.pi*k*a-.5*i))@RX(up)@(B.T@D['Tail%d'%i])
    ST=dict(FL=.01,FR=-.012,BL=.02,BR=-.015)
    conv('idle','Idle',lambda a,D,off,tg:wag(D,a,3,.18),plant=ST); 
    def paw(leg,ph,du,L,lift,cy):
        q=r[('FrontHoof_' if leg[0]=='F' else 'BackHoof_')+leg[1]].copy(); q[0]*=.85
        if ph<du: u=ph/du; q[1]=cy-L/2+L*u; ho=.55*max(0,(u-.72)/.28)**1.5; pas=ho*.9-.12*np.sin(np.pi*u); q[2]+=.02*ho
        else: u=(ph-du)/(1-du); e=.3*u+.7*u*u*(3-2*u); q[1]=cy+L/2-L*e; q[2]+=lift*np.sin(np.pi*u**.8)+.011*(1-u)**3; ho=np.interp(u,[0,.2,.45,.8,1],[.55,1.0,.8,-.05,0]); pas=np.interp(u,[0,.2,.45,.8,1],[.5,.9,.6,-.1,0])
        return q,RX(pas),RX(ho)
    def walk():
        n=17;T=n/30;v=1.0;du=.52;L=v*T*du;A.de={};fr=[]
        for i in range(n+1):
            a=(i%n)/n; D,off,tg=A.orig('Idle',0); w=np.sin(2*np.pi*a); off['Body']=np.array((0,0,-.012-.007*np.cos(4*np.pi*(a-.14)))); D['Back']=RZ(.05*w)@D['Back']; D['Torso3']=RZ(-.03*w)@D['Torso3']
            for k in('Neck1','Neck2','Neck3','Head'): D[k]=RX(.05+.03*np.sin(4*np.pi*a))@D[k]
            wag(D,a,1,.25)
            for l,p0 in dict(BL=0,FR=.03,BR=.5,FL=.53).items(): tg[l]=paw(l,(a-p0)%1,du,L,.055 if l[0]=='F' else .05,r['FrontHoof_L'][1]+.035 if l[0]=='F' else r['BackHoof_L'][1]-.02)
            fr.append(A.legs(D,off,tg))
        C['walk']=fr; info['walk']=dict(len=round(T,3),speed=v,deficit={k:round(float(x),3) for k,x in A.de.items()})
    walk()
    def run():
        N=14;T=N/30;v=3.6;n0=len(R['clips']['Gallop'])-1; raw=[A.orig('Gallop',i/N*n0) for i in range(N)]; tg,rep=replant(raw,v,T,r); print(rep); A.de={}; fr=[]
        for i in range(N+1): D,off,_=raw[i%N]; fr.append(A.legs(dup(D),{k:q.copy() for k,q in off.items()},tg[i%N]))
        C['run']=fr; info['run']=dict(len=round(T,3),speed=v,deficit={k:round(float(x),3) for k,x in A.de.items()})
    run()
    def hap(a,D,off,tg):
        w=np.sin(2*np.pi*4*a); wag(D,a,4,.75,-.15); b=abs(np.sin(2*np.pi*2*a)); off['Body']=off['Body']+np.array((.010*w,0,-.010+.012*b)); D['Back']=RZ(.10*w)@D['Back']; Q=RZ(-.08*w)@RX(-.16+.05*b)@RY(.10*np.sin(2*np.pi*a))
        for k in('Neck1','Neck2','Neck3','Head','Ear1_L','Ear2_L','Ear3_L','Ear4_L','Ear1_R','Ear2_R','Ear3_R','Ear4_R'): D[k]=Q@D[k]
    conv('happy','Idle',hap,rate=2.0,plant=ST)
    def sit(a,D,off,tg):
        t=.60; B=RX(-t); 
        for k in list(D):
            if k in('Body','Back','Torso','Torso2','Torso3'): D[k]=B@D[k]
        D['Back']=RX(-.30)@D['Back']; D['Torso']=RX(-.12)@D['Torso']
        for k in('Neck1','Neck2','Neck3','Head'): D[k]=RX(-.10)@D[k]
        wag(D,a,2,.35,.55); P,_=rig.fk(D,off); hp=P['BackLeg_L']; off['Body']=off['Body']+np.array((0,r['BackLeg_L'][1]-hp[1]-.03,r['BackLeg_L'][2]*.47-hp[2])); P,_=rig.fk(D,off); 
        for sd in 'LR':
            q=r['BackHoof_'+sd].copy(); q[1]=P['BackLeg_L'][1]-.045; q[0]*=1.25; tg['B'+sd]=(q,RX(-.75),np.eye(3)); q=r['FrontHoof_'+sd].copy(); q[1]=P['FrontUpperLeg_L'][1]-.015; tg['F'+sd]=(q,np.eye(3),np.eye(3))
    conv('sit','Idle',sit,plant=ST)
    return C,info
CD=dict(Fur='#d98a45',Nose='#2a1a18',EyeWhite='#fffaf0',Eye='#4a2a18',EyeBlack='#1a100e',Collar='#c23a2e',Buckle='#e0b858')
if __name__=='__main__':
    parts,rig,R,src=dog(); C,info=clips(rig,R,src); print(info,{k:sum(len(f)-2 for f in p['F']) for k,p in parts.items()}); pickle.dump((parts,rig,C,info),open('/root/work/out/dog.pkl','wb'))
    from hbuild import deform
    ix=[i for i in range(len(parts['Dog']['V'])) if parts['Dog']['V'][i][2]<.03]
    for c in('walk','run'):
        F=[deform(dict(V=parts['Dog']['V'][ix],W=parts['Dog']['W'][ix]),rig,f) for f in C[c][:-1]]; o=[]
        for i in range(len(F)): a,b=F[i],F[(i+1)%len(F)]; k=a[:,2]<a[:,2].min()+.006; o.append((b[k]-a[k])[:,1].mean()*30)
        print(c,np.round(o,2).tolist(),'median',np.median(o)); pass
    if len(sys.argv)>1:
        r=rig.rest; tails={}
        for b in rig.names:
            k=[c for c in rig.names if rig.parent[c]==b]; pref=[c for c in k if c[:4]==b[:4]] or k; tails[b]=r[pref[0]] if pref else r[b]+np.array((0,-.03,0))
        tails['Body']=r['Body']+np.array((0,0,.05)); write_glb('/root/game/art/models/dog.glb',rig,tails,parts,C,30,{k:(srgb(v),.9) for k,v in CD.items()})
    CS.update(CD); bpy.ops.wm.read_factory_settings(use_empty=True); cam=setup(8); hprev._m.clear(); hprev._m['Fur']=toon('Fur',CD['Fur'],masks=[(0,'#fff0d8',1)]); vs=[]
    for i,(c,f,y,p) in enumerate([('idle',0,-90,8),('idle',0,-30,15),('walk',.0,-90,8),('walk',.25,-90,8),('run',.0,-90,8),('run',.3,-90,8),('run',.6,-90,8),('happy',.1,-35,25),('sit',0,-90,8),('sit',.5,-30,15)]):
        fr=C[c][int(f*(len(C[c])-1))]
        for k,P in parts.items(): ob=obj(k,deform(P,rig,fr) if k=='Dog' else deform(dict(V=np.array(P['V']),W=np.array(P['W'])),rig,fr),P['F'],P['mat'],P['C'],ol=False); outline(ob,.0025); ob.location.x=i*20
        vs.append(((i*20,-.04,.34),y,p,1.05))
    shoot(cam,vs,'/root/work/out/dog.png',(380,340),5)
