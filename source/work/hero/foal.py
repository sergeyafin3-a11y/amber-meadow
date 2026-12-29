# жеребёнок: то же тело и скелет, свои пропорции (длинные тонкие ноги, короткое тельце, большая голова и глаза, короткая морда), пушистая грива торчком
import sys,os; sys.path.insert(0,'/root/work/hero')
from horse2 import *
from rig import RX
r0=rig.rest; par=rig.parent
P_=dict(len=.585,wx=.76,wz=.73,neck=.70,nth=.72,nrot=-12,head=1.08,leg=.86,muz=.68,eye=1.24)
def setup(p=P_):
    Jn={};S_={}; I=np.eye(3)
    def bone_dir(b):
        k=[c for c in rig.names if par[c]==b]; return nz(r0[k[0]]-r0[b]) if k else None
    Rn=RX(np.radians(p['nrot']))
    for b in rig.names:
        q=par[b]; f=b.split('_')[0]
        leg=f in('FrontUpperLeg','FrontLowerLeg','FrontPastern','FrontHoof','BackLeg','BackUpperLeg','BackLowerLeg','BackPastern','BackHoof')
        if f in('Body','Back','Torso','Torso2','Torso3','FrontShoulder','BackShoulder','SaddlePoint') or f in('FrontUpperLeg','BackLeg'):
            j=r0[b]*np.array((p['wx'],p['len'],1.)); Jn[b]=j
        elif f=='Neck1': Jn[b]=r0[b]*np.array((p['wx'],p['len'],1.))+np.array((0,.0,.02))
        elif f.startswith('Neck') or f=='Head': Jn[b]=Jn[q]+Rn@((r0[b]-r0[q])*p['neck'])
        elif f.startswith('Ear'): Jn[b]=Jn[q]+(r0[b]-r0[q])*p['head']*np.array((1.08,1,1.08))
        elif f=='Tail1': Jn[b]=r0[b]*np.array((1,p['len'],1.))+np.array((0,-.01,-.035))
        elif f.startswith('Tail'): Jn[b]=Jn[q]+(r0[b]-r0[q])*np.array((1,.75,.52))
        elif leg: Jn[b]=Jn[q]+(r0[b]-r0[q])
        if f in('FrontUpperLeg','BackLeg','BackUpperLeg','FrontLowerLeg','BackLowerLeg','FrontPastern','BackPastern'):
            a=bone_dir(b); t=dict(FrontUpperLeg=.80,BackLeg=.78,BackUpperLeg=.80,FrontLowerLeg=p['leg'],BackLowerLeg=p['leg'],FrontPastern=p['leg'],BackPastern=p['leg'])[f]; S_[b]=I*t+(1-t)*np.outer(a,a)
        elif leg: S_[b]=np.diag((.86,.86,1.))
        elif f.startswith('Neck'): a=nz(r0['Head']-r0['Neck1']); S_[b]=Rn@(I*p['nth']+(p['neck']-p['nth'])*np.outer(a,a))
        elif f=='Head': S_[b]=I*p['head']
        elif f.startswith('Ear'): S_[b]=np.diag((p['head']*1.15,p['head']*1.1,p['head']*1.08))
        elif f.startswith('Tail'): S_[b]=np.diag((.80,.75,.55))
        else: S_[b]=np.diag((p['wx'],p['len'],p['wz']))
    return Jn,S_
Jn,S_=setup()
fa=nz(np.array((0,-.60,-.80))); fu=nz(np.array((0,-.80,.60)))
Hw=[i for i,b in enumerate(rig.names) if b=='Head' or b.startswith('Ear')]
def warp_(V,W,p=P_):
    V=np.asarray(V,float); W=np.asarray(W,float); W=W/W.sum(1)[:,None]; o=np.zeros_like(V)
    for i,b in enumerate(rig.names):
        w=W[:,i]
        if w.max()>1e-4: o+=w[:,None]*((V-r0[b])@S_[b].T+Jn[b])
    # голова: короткая круглая морда, высокий лоб
    h=W[:,Hw].sum(1); H=Jn['Head']; k=p['head']; q=(V-r0['Head']); t=q@fa; u=q@fu
    dt=np.where(t>.20,(t-.20)*(p['muz']-1),0)*k; o+=h[:,None]*dt[:,None]*fa
    mz=smf(.30,.46,t); c=np.array((0,)+tuple((r0['Head']+fa*.45)[1:])); lat=V-c; lat=lat-np.outer(lat@fa,fa); o+=(h*mz*.10*k)[:,None]*lat
    br=np.exp(-(((t-.10)/.13)**2+(V[:,0]/.12)**2))*smf(-.02,.10,u)*h; o+=br[:,None]*(fu*.026*k)
    ck=np.exp(-(((t-.16)/.12)**2+((u+.10)/.12)**2))*h; o[:,0]+=np.sign(V[:,0])*ck*.008
    # глаза крупнее
    e0=ec.copy(); m=np.abs(V[:,0]); d=np.linalg.norm(np.c_[m,V[:,1:]]-e0,axis=1); g=np.exp(-(d/.058)**2)*(p['eye']-1)*h; E1=eyec(o0=True)
    ce=np.stack([np.sign(V[:,0]+1e-9)*E1[0],np.full(len(V),E1[1]),np.full(len(V),E1[2])],1); o+=g[:,None]*(o-ce)
    return o
_e=None
def eyec(o0=False):
    global _e
    if _e is None:
        k=P_['head']; q=ec-r0['Head']; t=q@fa; _e=Jn['Head']+q*k+(max(t-.20,0)*(P_['muz']-1)*k)*fa
    return _e
def mane_foal():
    P=part(); rr=np.random.default_rng(11); crest(P,.046,.012,rough=.25); up=nz(np.array((0,.55,.83)))
    for row,(x0,lean,n,L,w) in enumerate(((-.022,-.62,22,.210,.092),(.022,.62,22,.210,.092),(-.008,-.22,20,.250,.096),(.008,.22,20,.250,.096),(0,0,18,.265,.092))):
        for j,t in enumerate(np.linspace(.10,.985,n)):
            c=crp(t); tan=nz(crp(min(t+.05,1))-crp(max(t-.05,0))); l=L*(.72+.28*np.sin(np.pi*min(t*1.1,1)))*rr.uniform(.80,1.05); d=nz(up+np.array((lean,0,0))+tan*rr.uniform(-.30,.12)); b=c+np.array((x0,0,0))-up*.004
            cu=np.array((np.sign(lean) if lean else rr.choice((-1,1)),0,-.35))*l*.62
            pts=curve([b,b+d*l*.35,b+d*l*.72+cu*.30,b+d*l*.80+cu],7); strand(P,pts,w,.046,tan,[S.weights(c)]*7,tone=[.40,.62,.50][(j+row)%3],prof=(.55,1.05,1.12,.95,.34),shine=(.45,.22,.5))
    for i,(x0,x1,ln,off) in enumerate(((-.022,-.070,.24,.024),(.022,.066,.21,.024),(0,-.034,.29,.034),(-.010,.040,.24,.028),(-.026,-.10,.15,.020),(.026,.10,.15,.020))):
        p=face_path(x0,x1,ln,off,7,.006,6.,i*1.7); strand(P,p,.076,.042,np.array((1.,0,0)),[hw]*7,tone=[.40,.60,.52,.62,.36,.66][i],prof=(.10,1.0,1.10,.85,.22))
    tail(P,end=.86,R=.104,w=.120,K=9,A=.026,fq=10.,m=(11,5)); return P
def out_foal(path):
    M=mane_foal(); Q={}
    b=dict(body); b['R']=b['V']; ks={k:warp_(v,b['W']) for k,v in b['keys'].items()}; b['V']=warp_(b['V'],b['W']); b['N']=normals(b['V'],b['F']); b['keys']=ks; Q['Horse']=b
    M['W']=np.array(M['W'],float); M['R']=np.array(M['V'],float); M['V']=warp_(M['V'],M['W']); Q['Mane_foal']=M
    r2=Rig(rig.names,rig.parent,Jn); tails={}
    for n in rig.names:
        k=[c for c in rig.names if par[c]==n]; pref=[c for c in k if c.split('_')[0][:4]==n.split('_')[0][:4]] or k
        tails[n]=Jn[pref[0]] if pref else Jn[n]+(np.array((0,-.05,0)) if 'Hoof' in n else np.array((0,0,-.06)) if n.startswith('Tail') else np.array((0,-.1,-.12)) if n=='Head' else np.array((0,0,.04)))
    tails['SaddlePoint']=Jn['SaddlePoint']+np.array((0,0,.1)); tails['Body']=Jn['Body']+np.array((0,0,.1)); tails['Torso2']=Jn['Torso3']; tails['Head']=Jn['Head']+np.array((0,-.2,-.25))
    col_=dict(Coat='#9a5230',Hair='#2c333c',Hoof='#9a8064',EyeBlack='#0a0808',EyeWhite='#ffffff')
    for k,p in Q.items(): p['W']=np.array(p['W'],float); print(k,count(p),len(p['V']))
    write_glb(path,r2,tails,Q,C,30,{k:(srgb(v),.9) for k,v in col_.items()})
if __name__=='__main__': out_foal(sys.argv[1]); os.system('python3 /root/work/scripts/looptag.py '+sys.argv[1]+' >/dev/null'); print(os.path.getsize(sys.argv[1])//1024,'KB')
