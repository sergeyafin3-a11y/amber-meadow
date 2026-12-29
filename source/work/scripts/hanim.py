from rig import *
import pickle
FPS=30
REN={'IKFrontLeg':'FrontPastern','FF':'FrontHoof','IKBackLeg':'BackPastern','FFB':'BackHoof'}
def ren(b):
    n,_,s=b.partition('.'); return REN.get(n,n)+('_'+s if s else '')
def make_rig(R,warp):
    names=[];par={};rest={};src={}
    J={b:warp(R['rest'][i,:3,3])[0] for i,b in enumerate(R['names'])}; order=[]
    P0=dict(zip(R['names'],R['parent']))
    for b in R['names']:
        if b.startswith('PoleTarget'): continue
        p=P0[b]; 
        if b.startswith('IKFrontLeg'): p='FrontLowerLeg'+b[-2:]
        if b.startswith('IKBackLeg'): p='BackLowerLeg'+b[-2:]
        names.append(ren(b)); par[ren(b)]=ren(p) if p else None; rest[ren(b)]=J[b]; src[ren(b)]=b
    done=[];
    while len(done)<len(names):
        for b in names:
            if b not in done and (par[b] is None or par[b] in done): done.append(b)
    return Rig(done,par,rest),src
FORE=('FrontUpperLeg','FrontLowerLeg','FrontPastern','FrontHoof'); HINDB=('BackLeg','BackUpperLeg','BackLowerLeg','BackPastern','BackHoof')
class HorseAnim:
    def __init__(s,R,rig,src,S): 
        s.R=R;s.fs=1.; s.kap=.95; s.minz=.052; s.rig=rig;s.src=src;s.S=S; s.ix={b:i for i,b in enumerate(R['names'])}; s.maxdef=0
        r=rig.rest; s.fv=[r['FrontLowerLeg_L']-r['FrontUpperLeg_L'],r['FrontPastern_L']-r['FrontLowerLeg_L']]
        s.hv=[r['BackUpperLeg_L']-r['BackLeg_L'],r['BackLowerLeg_L']-r['BackUpperLeg_L'],r['BackPastern_L']-r['BackLowerLeg_L']]
    def legs(s,D,off,tg):
        """tg: leg -> (hoof joint world pos, pastern rot, hoof rot)"""
        P,Q=s.rig.fk(D,off); r=s.rig.rest
        for leg,(hp,Rp,Rh) in tg.items():
            fr,sd=leg[0],leg[1]; pas=('FrontPastern_' if fr=='F' else 'BackPastern_')+sd; hf=('FrontHoof_' if fr=='F' else 'BackHoof_')+sd
            T=hp-Rp@(r[hf]-r[pas])
            if fr=='F': (a,b),de=solve_leg(s.fv,P['FrontUpperLeg_'+sd],T,0,s.fs,(-7,140)); D['FrontUpperLeg_'+sd]=a; D['FrontLowerLeg_'+sd]=b
            else: (a,b,c),de=solve_leg(s.hv,P['BackLeg_'+sd],T,s.kap,1.,(-42,115)); D['BackLeg_'+sd]=a; D['BackUpperLeg_'+sd]=b; D['BackLowerLeg_'+sd]=c
            D[pas]=Rp; D[hf]=Rh; s.maxdef=max(s.maxdef,de); s.de[leg]=max(s.de.get(leg,0),de)
        return D,off
    def orig(s,clip,t,zs=1.0):
        """pose from the source clip at fractional frame t (source 24fps)"""
        F=s.R['clips'][clip]; n=len(F); i=int(np.floor(t)); f=t-i; i0=min(i,n-1); i1=min(i+1,n-1); D={};pos={}
        for b in s.rig.names:
            if b not in s.src: continue
            k=s.ix[s.src[b]]; r0=ortho(s.R['rest'][k,:3,:3]); A=ortho(F[i0,k,:3,:3])@r0.T
            if f>1e-3: A=slerpM(A,ortho(F[i1,k,:3,:3])@r0.T,f)
            D[b]=A; pos[b]=((F[i0,k,:3,3]*(1-f)+F[i1,k,:3,3]*f)-s.R['rest'][k,:3,3])*s.S
        off={'Body':pos['Body']*np.array((1,1,zs))}
        tg={}
        for l,h,p in (('FL','FrontHoof_L','FrontPastern_L'),('FR','FrontHoof_R','FrontPastern_R'),('BL','BackHoof_L','BackPastern_L'),('BR','BackHoof_R','BackPastern_R')):
            q=s.rig.rest[h]+pos[h]*np.array((1,1,zs)); q[2]=max(q[2],s.minz); tg[l]=(q,D[p],D[h])
        for b in list(D):
            if b.startswith(('FrontUpper','FrontLower','BackLeg','BackUpper','BackLower','FrontPas','BackPas','FrontHoof','BackHoof')): del D[b]
        return D,off,tg
    # ---- procedural gait
    def foot(s,leg,ph,duty,L,lift,cy,back=0.0,fold=1.0,x=0.0):
        """returns hoof target for phase ph (0 = touch-down)"""
        r=s.rig.rest; h=('FrontHoof_' if leg[0]=='F' else 'BackHoof_')+leg[1]; q0=r[h].copy(); ph%=1.0
        if ph<duty:
            u=ph/duty; y=cy-L/2+L*u; z=0; 
            # fetlock sinks under load, heel lifts at the end
            load=np.sin(np.pi*min(u/.9,1)); ho=max(0,(u-.80)/.20)**1.5*.42; pas=-.20*load+.55*max(0,(u-.62)/.38)**1.4; pas+= -.18*max(0,1-u/.15)
            z=.055*np.sin(ho)*1.0; y-=.02*ho
        else:
            u=(ph-duty)/(1-duty); e=u*u*(3-2*u); e=.35*u+.65*e; y=cy+L/2-L*e+back*np.sin(np.pi*u); 
            pk=np.sin(np.pi*min(u**.72,1)) ; z=lift*pk
            ho=.42*(1-u)**2*(1-0)+fold*np.interp(u,[0,.18,.42,.72,.92,1],[0,.75,.95,.10,-.12,0]); pas=.55*(1-u)**2+fold*np.interp(u,[0,.18,.42,.72,.92,1],[0,.65,.85,.05,-.12,-.18])
            z+=.055*np.sin(.42)*(1-u)**4; y-=.02*.42*(1-u)**4
        q=q0.copy(); q[1]=y; q[2]=q0[2]+z; q[0]=q0[0]+np.sign(q0[0])*x
        return q,RX(pas),RX(ho)
def cyc(a): return np.sin(2*np.pi*a)
def dup(D): return {k:v.copy() for k,v in D.items()}
def neckpose(D,base,pit,yaw=0,roll=0,head=0,hyaw=0,w=(.35,.35,.30)):
    """add pitch along the neck: each joint accumulates"""
    A=np.eye(3)
    for b,k in zip(('Neck1','Neck2','Neck3'),w):
        A=RZ(yaw*k)@RX(pit*k)@RY(roll*k)@A; D[b]=A@base.get(b,np.eye(3))
    D['Head']=RZ(hyaw)@RX(head)@A@base.get('Head',np.eye(3))
    for sd in 'LR':
        for i in range(1,5):
            e='Ear%d_%s'%(i,sd); D[e]=RZ(hyaw)@RX(head)@A@base.get(e,np.eye(3))
def ears(D,back=0,out=0,l=0,r=0):
    for sd,x in (('L',l),('R',r)):
        sg=1 if sd=='L' else -1; A=RZ(sg*out+sg*x)@RX(-back)
        H=D['Head']
        for i in range(1,5): 
            e='Ear%d_%s'%(i,sd); D[e]=H@A@(H.T@D[e])
def tailpose(D,lift,swing,ph=0,wave=0.12,base=None):
    B=D.get('Back',D.get('Body',np.eye(3)))
    for i in range(1,8):
        k=i/7; D['Tail%d'%i]=B@RY(swing*k+wave*k*np.sin(ph-1.1*i*.6))@RX(lift*(1-.35*k)+.06*np.sin(ph*1-.8*i*.6)*k)
def build_clips(H,r):
    C={};info={}
    def finish(D,off,tg): return H.legs(D,off,tg)
    def spine(pit=0,yaw=0,roll=0,z=0,y=0,flex=0,lat=0):
        D={}; off={'Body':np.array((0,y,z))}; B=RZ(yaw)@RX(pit)@RY(roll)
        D['Body']=B; D['Back']=B@RX(-flex)@RZ(lat); D['Torso']=B@RX(-flex*.4)@RZ(lat*.3); D['Torso2']=B@RX(flex*.3)@RZ(-lat*.3); D['Torso3']=B@RX(flex*.4)@RZ(-lat*.5); return D,off
    def gait(name,T,v,duty,phases,cyF,cyH,liftF,liftH,fn,Lh=None,fold=1.0,slide=.10,x=0):
        n=round(T*FPS); T=n/FPS; L=v*T*duty; fr=[];H.de={}; 
        for i in range(n+1):
            a=(i%n)/n; D,off=fn(a); tg={}
            for leg,p0 in phases.items():
                ph=(a-p0)%1; cy=cyF if leg[0]=='F' else cyH
                tg[leg]=H.foot(leg,ph,duty,L,liftF if leg[0]=='F' else liftH,cy,fold=fold,x=x)
                if leg[0]=='F':
                    # shoulder blade slides with the leg
                    s=(tg[leg][0][1]-cy)/(L/2); off['FrontUpperLeg_'+leg[1]]=np.array((0,slide*s,-.012*abs(s)))
            fr.append(finish(D,off,tg))
        C[name]=fr; info[name]=dict(len=T,speed=v,stride=v*T,deficit={k:round(x,3) for k,x in H.de.items()})
    # WALK 4-beat
    def fw(a):
        z=-.030+.010*np.cos(4*np.pi*(a-.05)); D,off=spine(pit=.012*np.sin(4*np.pi*a),yaw=.018*cyc(a),roll=.035*cyc(a+.1),z=z,lat=.05*cyc(a+.05))
        neckpose(D,{},.16+.085*np.sin(4*np.pi*(a+.02)),yaw=-.03*cyc(a),head=.02-.05*np.sin(4*np.pi*(a-.04))-.02,hyaw=-.03*cyc(a)+0); ears(D,back=.05,out=.05*cyc(a)); tailpose(D,-.02,.10*cyc(a+.1),ph=2*np.pi*a,wave=.10); return D,off
    gait('walk',1.07,1.25,.62,dict(BL=0,FL=.25,BR=.5,FR=.75),r['FrontHoof_L'][1]-.02,r['BackHoof_L'][1]-.06,.095,.085,fw,fold=.62,slide=.07)
    # TROT 2-beat, light bounce
    def ft(a):
        z=-.018-.030*np.cos(4*np.pi*(a-.19)); D,off=spine(pit=-.01+.010*np.sin(4*np.pi*a),yaw=.012*cyc(a),roll=.018*cyc(a),z=z,lat=.03*cyc(a))
        neckpose(D,{},-.02+.03*np.sin(4*np.pi*(a-.1)),head=.12-.03*np.sin(4*np.pi*(a-.15))); ears(D,back=-.05); tailpose(D,.28,.08*cyc(a),ph=2*np.pi*a*1,wave=.14); return D,off
    gait('trot',.633,2.9,.40,dict(BL=0,FR=0.01,BR=.5,FL=.51),r['FrontHoof_L'][1]-.05,r['BackHoof_L'][1]-.10,.20,.15,ft,fold=1.0,slide=.11)
    # GALLOP: body motion from the source clip, feet re-planted at a constant ground speed
    F=H.R['clips']['Gallop']; n0=len(F)-1
    def g0(a): return H.orig('Gallop',a*n0,zs=.9)
    N=17; raw=[g0(i/N) for i in range(N)]; 
    H.raw=raw
    def replant(raw,v,T,thr=.085):
        N=len(raw); out=[{k:(q[0].copy(),q[1],q[2]) for k,q in x[2].items()} for x in raw]; rep={}
        for leg in('FL','FR','BL','BR'):
            y=np.array([x[2][leg][0][1] for x in raw]); z=np.array([x[2][leg][0][2] for x in raw]); st=(z<thr)
            # longest cyclic run moving backwards
            best=(0,0)
            for i in range(N):
                k=0
                while k<N and st[(i+k)%N] and (k==0 or y[(i+k)%N]>y[(i+k-1)%N]-.01): k+=1
                if k>best[1]: best=(i,k)
            i,k=best; ii=[(i+j)%N for j in range(k)]; mid=(k-1)/2; ym=y[ii].mean(); d=np.full(N,np.nan)
            for j,q in enumerate(ii): d[q]=ym+v*T/N*(j-mid)-y[q]
            rep[leg]=(i,k,round(float((y[ii[-1]]-y[ii[0]])/(k-1)*N/T),2))
            xs=[i+j for j in range(k)]; dv=[d[q] for q in ii]; xs=xs+[xs[0]+N]; dv=dv+[dv[0]]
            for j in range(N):
                a=i+j; w=np.interp(a,xs,dv); p=out[a%N][leg]; p[0][1]+=w
                if a%N in ii: p[0][2]=r['FrontHoof_L'][2] if leg[0]=='F' else r['BackHoof_L'][2]
        return out,rep
    Tg=N/FPS; vg=6.0; tg,rep=replant(raw,vg,Tg); print('gallop stance (start,count,src speed)',rep)
    H.de={}; fr=[]
    for i in range(N+1):
        D,off,_=raw[i%N]; D=dup(D); off={k:v.copy() for k,v in off.items()}; a=(i%N)/N; tgi=tg[i%N]; Hd=D['Head']; [D.__setitem__('Ear%d_%s'%(e,sd),Hd@RX(-.35-.1*cyc(a))) for e in range(1,5) for sd in 'LR']
        for sd in 'LR':
            s=np.clip((tgi['F'+sd][0][1]-r['FrontHoof_L'][1])/.45,-1,1); off['FrontUpperLeg_'+sd]=np.array((0,.10*s,-.02*abs(s)))
        fr.append(finish(D,off,tgi))
    C['gallop']=fr; info['gallop']=dict(len=Tg,speed=vg,stride=vg*Tg,deficit={k:round(x,3) for k,x in H.de.items()})
    def plants(P,a):
        tg={}
        for l in('FL','FR','BL','BR'):
            q=r[('FrontHoof_' if l[0]=='F' else 'BackHoof_')+l[1]].copy(); q[1]+=P.get(l,0); dy=P.get(l,0); tg[l]=(q,RX(np.clip(dy*1.0,-.3,.3)),np.eye(3))
        return tg
    # source clips with cleaned legs
    def conv(name,clip,t0,t1,mod=None,loop=True,zs=1.0,rate=1.0,plant=None):
        H.de={}; n=round((t1-t0)/24*FPS/rate); fr=[]
        for i in range(n+1):
            a=i/n; D,off,tg=H.orig(clip,t0+(t1-t0)*(a if not (loop and i==n) else 0),zs=zs)
            if plant is not None: tg=plants(plant,a)
            if mod: mod(a if not(loop and i==n) else 0,D,off,tg)
            fr.append(finish(D,off,tg))
        C[name]=fr; info[name]=dict(len=n/FPS,deficit={k:round(x,3) for k,x in H.de.items()})
    def eatm(a,D,off,tg): off['Body']=off['Body']+np.array((0,-.02,-.035))
    ST=dict(FL=.03,FR=-.05,BL=.06,BR=-.05)
    def low(a,D,off,tg): off['Body']=off['Body']+np.array((0,0,-.008))
    conv('idle','Idle',0,80,plant=ST,mod=low); conv('idle2','Idle_2',0,80,plant=dict(FL=-.04,FR=.03,BL=-.05,BR=.05),mod=low); conv('eat','Eating',24,120,plant=dict(FL=-.17,FR=.10,BL=.05,BR=-.06),mod=eatm)
    conv('jump','Gallop_Jump',0,35,loop=False,zs=.62)
    # nuzzle: reaches gently toward a person, rubs softly
    def nz_(a,D,off,tg):
        base={b:np.eye(3) for b in D}; neckpose(D,base,.40+.035*cyc(a)+.012*cyc(2*a),yaw=.05*cyc(a+.2),head=-.20+.07*cyc(a+.15),hyaw=.07*cyc(2*a),w=(.5,.35,.15)); off['Body']=off['Body']+np.array((0,-.045,-.012)); ears(D,back=-.10,out=.12+.05*cyc(a)); 
    conv('nuzzle','Idle',0,80,mod=nz_,plant=dict(FL=-.06,FR=.03,BL=.05,BR=-.03))
    def sl(a,D,off,tg):
        base={b:np.eye(3) for b in D}; neckpose(D,base,.52+.022*cyc(a),head=-.03+.015*cyc(a+.2),w=(.45,.35,.2)); ears(D,back=.25,out=.30); off['Body']=off['Body']+np.array((.012,0,-.02+.004*cyc(a))); D['Back']=D['Back']@RY(.045)
        q,Rp,Rh=tg['BR']; q=q.copy(); q[1]-=.13; q[2]+=.030; tg['BR']=(q,RX(.45),RX(.50))
        tailpose(D,-.03,.04*cyc(a),ph=2*np.pi*a,wave=.05)
    conv('sleep_stand','Idle',0,80,mod=sl,rate=.75,plant=ST)
    return C,info
