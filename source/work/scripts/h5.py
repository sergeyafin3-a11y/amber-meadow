from hbuild import *
parts,rig,R,src,ec,hit,stir,nbody=assemble(); r=rig.rest
rig.names.append('SaddlePoint'); rig.parent['SaddlePoint']='Torso2'; r['SaddlePoint']=np.array((0,-.09,hit(-.09,0,.055)[2])); print('SaddlePoint',r['SaddlePoint'],'stirrup',stir)
for p in parts.values(): p['W']=np.c_[p['W'],np.zeros(len(p['W']))]
A=HorseAnim(R,rig,src,S*.95); C,info=build_clips(A,r)
for k,v in info.items(): print(k,v)
pickle.dump((parts,rig,C,info,ec),open('/root/work/out/h5.pkl','wb'))
