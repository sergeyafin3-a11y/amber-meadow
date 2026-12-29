from hbody import *
def interp(z,tab):
    t=np.array(tab); return np.stack([np.interp(z,t[:,0],t[:,k]) for k in range(1,t.shape[1])],-1)
FORE=[(0,1.62,1.02),(.045,1.45,.95),(.058,1.36,.86),(.085,1.2,.76),(.12,1.2,.85),(.16,1.28,1.02),(.21,1.0,.9),(.30,.92,.86),(.38,.95,.92),(.43,1.05,1.06),(.48,1.08,1.14),(.55,.98,1.0),(.65,1.1,1.1),(.75,1.12,1.08),(.88,1,1)]
HIND=[(0,1.42,1.05),(.045,1.28,1.0),(.058,1.2,.9),(.09,1.05,.8),(.12,1.08,.88),(.165,1.22,1.08),(.22,1.02,.96),(.32,.92,.9),(.42,.92,1.0),(.52,.92,1.05),(.57,.9,1.0),(.66,.92,.95),(.75,1.08,1.1),(.84,1.12,1.06),(.95,1,1)]
FAX=[(0,.173,-.632),(.05,.173,-.622),(.1,.173,-.605),(.16,.173,-.572),(.25,.172,-.561),(.35,.172,-.563),(.48,.172,-.575),(.65,.171,-.576),(.8,.168,-.58),(.9,.168,-.58)]
HAX=[(0,.188,.738),(.05,.186,.748),(.1,.185,.765),(.16,.186,.787),(.25,.183,.78),(.35,.181,.768),(.45,.179,.752),(.55,.174,.735),(.65,.175,.68),(.75,.173,.62),(.85,.18,.575),(.95,.18,.55)]
def sculpt():
    V,F,M,names,W,gn,E=build(); n=len(V); g={b:i for i,b in enumerate(gn)}
    sx=np.sign(V[:,0]); sx[sx==0]=1
    # symmetrise bookkeeping not needed: every op is mirrored through |x|
    for bones,tab,ax in ((('FrontUpperLeg','FrontLowerLeg','IKFrontLeg','FF'),FORE,FAX),(('BackUpperLeg','BackLowerLeg','IKBackLeg','FFB','BackLeg'),HIND,HAX)):
        w=np.clip(sum(W[:,g[b+s]] for b in bones for s in('.L','.R')),0,1); w=np.where(V[:,2]<.62,1,w)*((V[:,1]<0) if ax is FAX else (V[:,1]>.2))*(V[:,2]<.95)
        s=interp(V[:,2],tab); c=interp(V[:,2],ax)
        V[:,0]+=w*(abs(V[:,0])-c[:,0])*(s[:,0]-1)*sx; V[:,1]+=w*(V[:,1]-c[:,1])*(s[:,1]-1)
    V[:,2]=np.where(V[:,2]<.012,0,V[:,2])
    def blob(c,r,d,vec=None,x0=True):
        P=V.copy(); 
        if x0: P[:,0]=abs(P[:,0])
        k=np.exp(-(((P-np.array(c))/np.array(r))**2).sum(1))*d
        if vec is None: V[:]+=normals(V,F)*k[:,None]
        else: V[:]+=np.array(vec)*k[:,None]
    # topline & belly
    blob((0,-.02,1.45),(.28,.30,.12),.030,(0,0,1)); blob((0,-.02,.88),(.3,.40,.18),.055,(0,0,-1)); q=np.exp(-(((V-np.array((0,0,1.12)))/np.array((9,.4,.25)))**2).sum(1)); V[:,0]*=1+.07*q; blob((0,.45,1.5),(.3,.22,.12),.012,(0,0,1))
    # neck: arched crest, deeper base, cleaner throat
    blob((0,-.80,1.72),(.2,.20,.13),.045,(0,.5,.85)); blob((0,-1.0,1.90),(.2,.12,.1),.018,(0,.4,.9))
    blob((.1,-.72,1.5),(.12,.2,.2),.018,(1,0,0)) if False else None
    k=np.exp(-(((V-np.array((0,-.78,1.5)))/np.array((9,.26,.26)))**2).sum(1)); V[:,0]*=1+.14*k
    blob((0,-.86,1.38),(.2,.12,.16),.022,(0,-.8,-.3))
    # muscles
    for c,r,d in (((.23,-.60,1.17),(.12,.13,.17),.022),((.22,-.40,1.12),(.1,.05,.2),-.014),((.2,-.50,.93),(.1,.09,.1),.012),((.10,-.80,1.12),(.1,.1,.12),.018),
      ((.22,.36,1.20),(.12,.08,.14),-.014),((.23,.46,.98),(.12,.1,.12),.016),((.2,.70,1.12),(.14,.1,.2),.020),((.2,.55,1.38),(.14,.16,.1),.012),((.17,.62,.76),(.1,.08,.1),.010),
      ((.17,.80,.58),(.1,.03,.05),.012)): blob(c,r,d)
    # smooth trunk/neck a little (not head, hooves)
    keep=np.clip(sum(W[:,g[b]] for b in gn if b.startswith(('Head','Ear','FF'))),0,1); a=(1-keep)*sm(.12,.2,V[:,2])*.35
    for _ in range(2): V+= (nbavg(V,E,n)-V)*a[:,None]; 
    # head: eye bigger & kinder, muzzle rounder
    ef=[f for f,m in zip(F,M) if names[m].startswith('Eye')]; ev=np.unique(sum(ef,[])); q=V[ev]; ec=q[q[:,0]>0].mean(0); er=np.linalg.norm(q[q[:,0]>0]-ec,axis=1).max(); print('eye',ec,er)
    P=V.copy(); P[:,0]=abs(P[:,0]); d=np.linalg.norm(P-ec,axis=1); k=1+.62*np.exp(-(d/(er*1.7))**2)
    N=normals(V,F); P2=ec+(P-ec)*k[:,None]; V[:]=P2*np.c_[sx,np.ones(n),np.ones(n)]
    W2=W.copy()
    for _ in range(3): W2=.5*W2+.5*nbavg(W2,E,n)
    W=W2*(1-keep)[:,None]+W*keep[:,None]; W[W<.02]=0; 
    return V,F,M,names,W,gn,E,ec,er
