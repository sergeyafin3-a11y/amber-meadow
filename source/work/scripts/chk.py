import pickle,numpy as np
R=pickle.load(open('/root/work/out/horse.pkl','rb')); n=R['names']; ix={b:i for i,b in enumerate(n)}; s=.457
def P(c,b): return R['clips'][c][:,ix[b],:3,3]*s
for c in R['clips']:
    F=R['clips'][c]; m=[]
    for h,l in (('FF.L','FrontLowerLeg.L'),('FFB.L','BackLowerLeg.L')):
        loc=np.einsum('fij,fj->fi',np.linalg.inv(F[:,ix[l]]),np.c_[P(c,h)/s,np.ones(len(F))])[:,:3]
        L=np.linalg.norm(F[0,ix[l],:3,0]); m.append((np.ptp(loc,0)*L*s).round(3))
    loop=np.abs(F[0]-F[-1]).max()*s
    print(c,len(F),'hoof drift',m,'loop',loop.round(3),'body z',np.ptp(P(c,'Body'),0).round(3))
for c in('Walk','Gallop'):
    for b in('FF.L','FF.R','FFB.L','FFB.R'):
        p=P(c,b); print(c,b,'y',p[:,1].round(2).tolist()); print('   z',p[:,2].round(2).tolist())
