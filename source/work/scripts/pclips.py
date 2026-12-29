# clips for people: UAL retarget + authored poses with IK
from rig import *
import pickle
Zp=RZ(np.pi)
U={}
for f in('ual1','ual2'):
    R=pickle.load(open('/root/work/out/%s.pkl'%f,'rb')); 
    for c,F in R['clips'].items(): U[c]=(R,F)
MAP={'Hips':'pelvis','Abdomen':'spine_01','Torso':'spine_02','Chest':'spine_03','Neck':'neck_01','Head':'Head'}
for a,b in(('Shoulder','clavicle'),('UpperArm','upperarm'),('LowerArm','lowerarm'),('Hand','hand'),('UpperLeg','thigh'),('LowerLeg','calf'),('Foot','foot')):
    for s in 'LR': MAP[a+'.'+s]=b+'_'+s.lower()
nz=lambda v:np.asarray(v,float)/np.linalg.norm(v)
def frame(d,n): d=nz(d); n=nz(np.asarray(n)-d*np.dot(n,d)); return np.stack([d,n,np.cross(d,n)],1)
FPS=30
class People:
    def __init__(s,rig): 
        s.rig=rig; r=s.rig.rest; s.leg=r['UpperLeg.L'][2]-r['Foot.L'][2]; s.kl=s.leg/.828
    def ual(s,clip,t,arms=True):
        R,F=U[clip]; ix={b:i for i,b in enumerate(R['names'])}; n=len(F); t=min(max(t,0),n-1); i=int(t); j=min(i+1,n-1); f=t-i; D={}
        for b,u in MAP.items():
            r0=ortho(R['rest'][ix[u],:3,:3]); A=ortho(F[i,ix[u],:3,:3])@r0.T; 
            if f>1e-3: A=slerpM(A,ortho(F[j,ix[u],:3,:3])@r0.T,f)
            D[b]=Zp@A@Zp.T
        p=(F[i,ix['pelvis'],:3,3]*(1-f)+F[j,ix['pelvis'],:3,3]*f)-R['rest'][ix['pelvis'],:3,3]; off={'Hips':Zp@p*s.kl}
        for sd in 'LR':  # shoes: keep foot pitch relative to calf but flat when standing
            pass
        return D,off
    def two(s,D,off,up,lo,end,T,pole,Rend=None):
        """IK on up-lo-end chain to world target T, bend toward pole direction"""
        r=s.rig.rest; P,Q=s.rig.fk(D,off); A=P[up]; a=r[lo]-r[up]; b=r[end]-r[lo]; la,lb=np.linalg.norm(a),np.linalg.norm(b); v=np.asarray(T,float)-A; L=min(max(np.linalg.norm(v),abs(la-lb)+.02),(la+lb)*.998); d=nz(v); ca=(la*la+L*L-lb*lb)/(2*la*L); pl=np.asarray(pole,float); pl=nz(pl-d*np.dot(pl,d)); u=d*ca+pl*np.sqrt(max(0,1-ca*ca)); K=A+u*la; w=nz(A+d*L-K)
        arm='Arm' in up; sg=1 if up.endswith('L') else -1
        ref=np.array((0,-1.,0)) if arm else np.array((0,-1.,0))  # rest bend side: elbows bend back (+y), knees forward
        restpole=np.array((0,1.,0)) if arm else np.array((0,-1.,0))
        n0=np.cross(nz(a),restpole); n1=np.cross(d,pl)
        D[up]=frame(u,n1)@frame(a,n0).T; D[lo]=frame(w,n1)@frame(b,n0).T
        if Rend is not None: D[end]=Rend
        return D
    def hand(s,sd,fingers,palm):
        """world rotation so that fingers point along `fingers` and the palm faces `palm`"""
        sg=1 if sd=='L' else -1; return frame(fingers,palm)@frame((sg,0,0),(0,0,-1.)).T
    def arm(s,D,off,sd,T,pole,fingers=None,palm=None):
        s.two(D,off,'UpperArm.'+sd,'LowerArm.'+sd,'Hand.'+sd,T,pole,None if fingers is None else s.hand(sd,fingers,palm))
    def legik(s,D,off,sd,T,pole,Rf=None): s.two(D,off,'UpperLeg.'+sd,'LowerLeg.'+sd,'Foot.'+sd,T,pole,np.eye(3) if Rf is None else Rf)
cyc=lambda a:np.sin(2*np.pi*a)
def ease(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def spine(D,pit=0,yaw=0,roll=0,head=0,hyaw=0,k=(.25,.35,.4)):
    H=D.get('Hips',np.eye(3)); A=np.eye(3)
    for b,w in zip(('Abdomen','Torso','Chest'),k): A=A@RZ(yaw*w)@RX(pit*w)@RY(roll*w); D[b]=H@A
    D['Neck']=D['Chest']@RX(head*.4)@RZ(hyaw*.4); D['Head']=D['Chest']@RX(head)@RZ(hyaw)
    for sd in 'LR': D['Shoulder.'+sd]=D['Chest'].copy()
def build(rig,want,braid=None):
    S=People(rig); r=rig.rest; C={};info={}; h=r['Head'][2]/1.42   # scale to the heroine
    sx=abs(r['UpperArm.L'][0]); fz=r['Foot.L'][2]; hip=r['Hips'].copy()
    def plant(D,off,dy=(0,0),dx=.0,k=0):
        for sd,q in zip('LR',dy):
            T=r['Foot.'+sd].copy(); T[1]+=q; T[0]+=(1 if sd=='L' else -1)*dx; S.legik(D,off,sd,T,(.12 if sd=='L' else -.12,-1,0),RZ(.10 if sd=='L' else -.10))
    def arms_down(D,off,a=0,l=True,rr=True,fwd=0):
        for sd,on in(('L',l),('R',rr)):
            if on: sg=1 if sd=='L' else -1; P,Q=rig.fk(D,off); q=P['UpperArm.'+sd]; S.arm(D,off,sd,q+np.array((sg*.085,-.045-fwd+.008*cyc(a),-.415+.004*cyc(a)))*h,(sg*.35,1,0),(sg*.05,-.12,-1),(-sg,0.25,0))
    def mk(name,n,fn,loop=True):
        fr=[]
        for i in range(n+1):
            a=(i%n)/n if loop else i/n; D,off=fn(a); 
            fr.append((D,off))
        C[name]=fr; info[name]=dict(len=round(n/FPS,3))
    def stand(a,pit=.0,yaw=0,roll=0,head=0,hyaw=0,z=0,y=0,x=0,hy=0,feet=(.03,-.03),hp=0):
        D={'Hips':RZ(hy)@RX(hp)}; off={'Hips':np.array((x,y,-.012+.0025*cyc(a)+z))*h}; spine(D,pit+.012*cyc(a),yaw,roll,head,hyaw); plant(D,off,[f*h for f in feet],dx=.020); return D,off
    def ualclip(name,clip,t0,t1,post=None,loop=True,rate=1):
        n=round((t1-t0)/rate)
        def fn(a):
            D,off=S.ual(clip,t0+(t1-t0)*a)
            if post: post(a,D,off)
            return D,off
        mk(name,n,fn,loop)
    # standing idle: UAL arms are wide and stiff, author a soft one
    def idle(a):
        D,off=stand(a,pit=.02,roll=.02*cyc(a),head=.03+.02*cyc(a+.2),hyaw=.07*cyc(a),x=.008*cyc(a)); arms_down(D,off,a); return D,off
    def soften(a,D,off):  # bring the arms closer to the body
        for sd in 'LR':
            sg=1 if sd=='L' else -1; Q=RY(sg*getattr(rig,'soft',.10)); D['UpperArm.'+sd]=Q@D['UpperArm.'+sd]; D['LowerArm.'+sd]=Q@D['LowerArm.'+sd]; D['Hand.'+sd]=Q@D['Hand.'+sd]
    if 'idle' in want: mk('idle',105,idle)
    if 'walk' in want: ualclip('walk','Walk_Loop',0,40,soften,rate=1.18)
    if 'run' in want:
        N=20; T=N/FPS; v=3.7*h; du=.37; L=v*T*du
        def run(a):
            D,off=S.ual('Jog_Fwd_Loop',((a+.06)%1)*28); soften(a,D,off); H=slerpM(np.eye(3),D['Hips'],.6); off['Hips']=np.array((0,-.01,-.055+.030*np.cos(4*np.pi*(a-.44))))*h
            Dh=D['Hips']; 
            for b in('Abdomen','Torso','Chest','Neck','Head'): D[b]=RX(.05)@D[b]
            for sd,p0 in(('L',0),('R',.5)):
                ph=(a-p0)%1; f=r['Foot.'+sd]; y0=hip[1]-.33*h
                if ph<du:
                    u=ph/du; y=y0+L*u; pit=-.22*(1-u)**3+.95*max(0,(u-.45)/.55)**1.5; z=.0
                else:
                    u=(ph-du)/(1-du); e=.25*u+.75*u*u*(3-2*u); y=y0+L-L*e+.10*h*np.sin(np.pi*min(u*1.6,1)); pit=np.interp(u,[0,.15,.38,.65,.88,1],[.95,1.35,1.25,.35,-.20,-.22]); z=np.interp(u,[0,.15,.38,.65,.88,1],[.0,.13,.27,.17,.05,0])*h
                Rf=RX(pit); toe=np.array((0,-.12*h,-fz)) if pit>0 else np.array((0,.03*h,-fz)); base_=np.array((f[0]*.75,y+toe[1],0)); S.legik(D,off,sd,base_+np.array((0,0,z))-Rf@toe,(0.05 if sd=='L' else -.05,-1,.1),Rf)
            return D,off
        mk('run',N,run); info['run']['speed']=round(float(v),2)
    if 'wave' in want:
        def wave(a):
            D,off=stand(a,pit=.0,roll=-.05,head=.02,hyaw=-.05,yaw=-.05); arms_down(D,off,a,rr=False); P,Q=rig.fk(D,off); q=P['UpperArm.R']; w=cyc(2*a)
            S.arm(D,off,'R',q+np.array((-.20-.055*w,-.13,.30))*h,(-.6,.2,-.9),(-.45*w-.12,-.05,1),(.0,-1,.05)); return D,off
        mk('wave',48,wave)
    if 'pet' in want:
        def pet(a):  # long stroke down and forward, soft return
            u=.5-.5*np.cos(2*np.pi*a); lift=.03*max(0,-cyc(a)); D,off=stand(a,pit=.10+.04*u,yaw=.10,head=.02,hyaw=.02*cyc(a),y=-.02-.02*u,feet=(-.10,.06)); arms_down(D,off,a,rr=False)
            T=np.array((-.05*h+.06*h*(u-.5),r['Chest'][1]-(.46+lift)*h,(1.36-.17*u)*h)); S.arm(D,off,'R',T,(-.8,.25,-.8),(.15,-.45,.75-.5*u),(.0,-1,-.35)); 
            return D,off
        mk('pet',54,pet)
    if 'feed' in want:
        def feed(a):
            D,off=stand(a,pit=.13,yaw=.10,head=.06,hyaw=.03*cyc(a),y=-.03,feet=(-.09,.07)); arms_down(D,off,a,rr=False)
            T=np.array((-.06*h,r['Chest'][1]-(.47+.008*cyc(2*a))*h,(1.10+.010*cyc(a))*h)); S.arm(D,off,'R',T,(-.35,.5,-1),(.05,-1,.05),(0,.05,1)); return D,off
        mk('feed',72,feed)
    if 'water' in want:
        def water(a):  # right hand holds the can handle, body sways side to side
            sw=cyc(a); D,off=stand(a,pit=.20,yaw=.08+.16*sw,head=.14,y=-.02,feet=(-.12,.07)); arms_down(D,off,a,rr=False,fwd=.04)
            T=np.array((-.10*h+.09*h*sw,r['Chest'][1]-.40*h,(.90+.012*cyc(2*a))*h)); th=nz((.1+.25*sw,-.86,-.42-.10*cyc(2*a))); pm=nz(np.array((1.,0,0))-th*th[0]); S.arm(D,off,'R',T,(-.6,.6,-.7),np.cross(pm,th),pm); return D,off
        mk('water',72,water)
    if 'hoe' in want:
        def hoe(a):  # lift, chop, pull; two hands on one handle
            up=ease(0,.38,a)*(1-ease(.42,.58,a)); pull=ease(.60,.80,a)*(1-ease(.86,1,a)); hit=ease(.42,.58,a)*(1-ease(.84,1,a))
            D,off=stand(a,pit=.24-.20*up+.26*hit,yaw=.14,head=.10-.02*up,y=-.02-.03*hit+.03*pull,z=-.02*hit,feet=(-.20,.13),hp=.08*hit)
            # handle: butt near the right hip/hand, direction toward the blade
            ang=np.interp(up,[0,1],[-.80,.85])-.10*hit-.12*pull; d=np.array((.05,-np.cos(ang),np.sin(ang))); c=r['Chest']+np.array((-.02,-.30-.03*hit+.09*pull,-.30+.30*up-.10*hit))*h
            for sd,k,pl in(('R',-.08,(-1,.6,-.3)),('L',.24,(1,.5,-.5))):
                sg=1 if sd=='L' else -1; pm=np.array((-sg*1.,0,-.25)); pm=nz(pm-d*np.dot(pm,d)); fd=np.cross(d,pm)*sg
                S.arm(D,off,sd,c+(d*k-pm*.035-fd*.06)*h,pl,fd,pm)
            return D,off
        mk('hoe',42,hoe)
    if 'plant' in want: ualclip('plant','Farm_PlantSeed',0,83,soften,loop=True,rate=1.3)
    if 'pickup' in want: ualclip('pickup','Farm_Harvest',0,75,soften,loop=True,rate=1.7)
    if 'sit' in want:
        def sit(a):  # seat height .45 m
            D={'Hips':RX(-.04)}; off={'Hips':np.array((0,.10*h,.52*h-hip[2]))}; spine(D,.10+.012*cyc(a),0,.012*cyc(a),head=.02+.02*cyc(a+.2),hyaw=.08*cyc(a))
            for sd in 'LR':
                sg=1 if sd=='L' else -1; T=r['Foot.'+sd].copy(); T[1]-=.33*h; T[0]+=sg*.02; S.legik(D,off,sd,T,(sg*.10,-1,.6),RZ(sg*.12)); P,_=rig.fk(D,off); K=P['LowerLeg.'+sd]; S.arm(D,off,sd,K+np.array((-sg*.015,.10,.075))*h,(sg*.8,.6,-.4),(-sg*.12,-1,-.12),(0,-.1,-1))
            return D,off
        mk('sit',105,sit)
    # ---- riding: hips joint sits at the seat point, which is the model origin
    def ride(a,pit,z=0,y=0,hp=0,hands=(0,0),head=0,sw=0,out=0,heel=.12,fb=0,roll=0):
        off={'Hips':-hip+np.array((sw,y,.068+z))*1.0}; D={'Hips':RX(hp)@RY(roll)}; spine(D,pit,0,-roll,head)
        for sd in 'LR':
            sg=1 if sd=='L' else -1; ank=np.array((sg*(.315+out),-.06+fb,-.545)); D2=RZ(sg*.30)@RX(-heel); S.legik(D,off,sd,ank,(sg*.62,-1,.45),D2)
        for sd in 'LR':
            sg=1 if sd=='L' else -1; T=np.array((sg*.045,-.335+hands[0],.265+hands[1])); S.arm(D,off,sd,T,(sg*.75,.75,-.65),(-sg*.45,-.9,-.05),(-sg*.75,.1,-.55))
        return D,off
    if 'ride_idle' in want: mk('ride_idle',100,lambda a:ride(a,.03+.014*cyc(a),head=.02+.02*cyc(a+.3)))
    if 'ride_walk' in want: mk('ride_walk',32,lambda a:ride(a,.045+.022*np.cos(4*np.pi*(a-.05)),y=.012*np.sin(4*np.pi*a),hp=.03*np.sin(4*np.pi*a),hands=(.018*np.sin(4*np.pi*(a+.02)),0),head=.02,sw=.010*cyc(a+.1),roll=.02*cyc(a+.1)))
    if 'ride_trot' in want: mk('ride_trot',19,lambda a:ride(a,.14+.03*np.cos(2*np.pi*a),z=.035+.045*np.cos(2*np.pi*(a-.1)),y=-.02,hands=(0,-.03),head=.0,heel=.2))
    if 'ride_gallop' in want: mk('ride_gallop',17,lambda a:ride(a,.44+.06*cyc(a+.1),z=.075+.022*cyc(a+.35),y=.02+.012*cyc(a),hp=.22,hands=(-.12+.035*cyc(a),-.02),head=-.34,heel=.22,fb=.05))
    return C,info
