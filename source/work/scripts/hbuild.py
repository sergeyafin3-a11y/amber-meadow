from hprev import *
from htack import *
from hanim import *
import pickle,sys
CS['LeafGreen']='#6a8a3c'
def assemble():
    V_,F,M,names,W,gn,E,ec,er=sculpt()
    R=pickle.load(open('/root/work/out/horse.pkl','rb')); joint={b:warp(R['rest'][i,:3,3])[0] for i,b in enumerate(R['names'])}
    rig,src=make_rig(R,warp); N=normals(V_,F); S=Surf(V_,F,W,N); bi={b:i for i,b in enumerate(gn)}; nb=len(gn)
    H,cr=hair(S,joint,bi,nb); T,_,_,stir,hit=tack(S,bi,nb,H); T['Bridle']=bridle(S,bi,nb,cr,FACE); T['FlowersMane']=flowers(H,S,cr,bi,nb)
    G2={'Hair':'Hair','Hooves':'Hoof','Eye_Black':'EyeBlack','Eye_White':'EyeWhite'}
    body=dict(V=V_,F=F,mat=[G2.get(names[i],'Coat') for i in M],W=W); body['C'],body['N']=masks(V_,F,M,names,W,bi,E,N,joint,ec),N
    # eyes closed morph
    KV=V_.copy(); ev=np.unique(sum([f for f,m in zip(F,M) if names[m].startswith('Eye')],[])); 
    KV[ev,2]=(ec[2]-.010)+(KV[ev,2]-ec[2])*.10; body['keys']={'blink':KV}
    # hair is merged into the horse mesh
    b0=len(V_); body['V']=np.r_[V_,np.array(H['V'])]; body['F']=list(F)+[tuple(b0+i for i in f) for f in H['F']]; body['mat']+=H['mat']; body['W']=np.r_[W,np.array(H['W'])]; body['C']=np.r_[body['C'],np.array(H['C'])]; body['keys']={'blink':np.r_[KV,np.array(H['V'])]}
    parts=dict(Horse=body,**T); mp=np.zeros((nb,len(rig.names)))
    for i,g in enumerate(gn):
        if ren(g) in rig.names: mp[i,rig.names.index(ren(g))]=1
    for p in parts.values(): p['W']=np.asarray(p['W'])@mp; p['V']=np.asarray(p['V']); p['C']=np.asarray(p['C'])
    return parts,rig,R,src,ec,hit,stir,nb0(b0)
def nb0(x): return x
def masks(V,F,M,names,W,bi,E,N,J,ec):
    n=len(V); C=np.zeros((n,4)); x=abs(V[:,0]); y=V[:,1]; z=V[:,2]
    leg=np.clip(sum(W[:,i] for b,i in bi.items() if b.split('.')[0] in('FrontUpperLeg','FrontLowerLeg','IKFrontLeg','FF','BackUpperLeg','BackLowerLeg','IKBackLeg','FFB')),0,1)
    p=leg*(1-smf(.36,.66,z))
    head=np.clip(sum(W[:,i] for b,i in bi.items() if b.startswith(('Head','Ear'))),0,1)
    t=((V-J['Head'])@nz(np.array((0,-.60,-.80))))   # along the face, 0 at poll
    p=np.maximum(p,head*smf(.36,.50,t)); ear=sum(W[:,i] for b,i in bi.items() if b.startswith('Ear')); p=np.maximum(p,ear*smf(1.86,1.97,z))
    C[:,0]=np.clip(p,0,1)
    C[:,1]=leg*np.clip(1-(z-.06)/.50,0,1)*(z<.62)
    up=np.clip((N@nz(np.array((0,-.8,.6)))),0,1)
    C[:,2]=head*np.clip(1-x/.085,0,1)*smf(.05,.35,up)*smf(.02,.08,t)*(1-smf(.47,.53,t))
    # painted light: cavity/curvature + hand-placed darks, .5 neutral
    cv=((nbavg(V,E,n)-V)*N).sum(1); 
    for _ in range(3): cv=.4*cv+.6*nbavg(cv[:,None],E,n)[:,0]
    d=.5-np.clip(cv/.0035,-1,1)*.30
    def g(c,r,a): 
        nonlocal d; d=d+a*np.exp(-(((np.c_[x,y,z]-np.array(c))/np.array(r))**2).sum(1))
    g((.2,-.40,1.12),(.15,.045,.2),-.16); g((.2,.36,1.15),(.15,.06,.16),-.14); g((0,0,.80),(.3,.5,.10),-.18); g((.1,-.72,1.25),(.12,.06,.2),-.10); g((.02,-.55,.8),(.09,.3,.25),-.14); g((.02,.62,.8),(.09,.3,.3),-.14)
    g((.2,-.58,1.22),(.12,.09,.12),.14); g((.2,.55,1.28),(.14,.14,.12),.12); g((.1,0,1.42),(.16,.3,.08),.06); g((.1,-.85,1.6),(.1,.15,.1),.06)
    C[:,3]=np.clip(d,.05,.95); return C
def deform(P,rig,fr):
    D,off=fr; p,q=rig.fk(D,off); V=np.asarray(P['V']); W=P['W']; W=W/W.sum(1)[:,None]; out=np.zeros_like(V)
    for j,b in enumerate(rig.names):
        w=W[:,j]
        if w.max()>1e-4: out+=w[:,None]*((V-rig.rest[b])@q[b].T+p[b])
    return out
