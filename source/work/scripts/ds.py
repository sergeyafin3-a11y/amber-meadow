import pickle,numpy as np,sys; from rig import *
parts,rig,C,info=pickle.load(open('/root/work/out/dog.pkl','rb'))
for c in('walk','run'):
    fr=C[c][:-1]; X=[rig.fk(*f)[0] for f in fr]; T=len(fr)/30
    for b in('FrontHoof_L','FrontHoof_R','BackHoof_L','BackHoof_R'):
        p=np.array([x[b] for x in X]); v=(np.roll(p,-1,0)-p)[:,1]*30; st=(p[:,2]<p[:,2].min()+.012)&(v>.15); print(c,b,np.round(v[st],2).tolist(),'med',np.median(v[st]).round(2))
