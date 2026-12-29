import pickle,numpy as np
for f in('ual1','ual2'):
    R=pickle.load(open('/root/work/out/%s.pkl'%f,'rb')); ix={b:i for i,b in enumerate(R['names'])}
    for c,F in R['clips'].items():
        p=lambda b:F[:,ix[b],:3,3]
        print(c,len(F),'pelvis z',p('pelvis')[:,2].min().round(2),p('pelvis')[:,2].max().round(2),'y',np.ptp(p('pelvis')[:,1]).round(2),'handR',[p('hand_r')[int(k)].round(2).tolist() for k in np.linspace(0,len(F)-1,7)],'loop',np.abs(F[0]-F[-1]).max().round(2))
