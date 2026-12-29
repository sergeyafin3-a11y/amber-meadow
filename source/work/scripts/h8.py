import pickle,sys; sys.path.insert(0,'/root/work/scripts')
from rig import *
from prev import srgb
parts,rig,C,info,ec=pickle.load(open('/root/work/out/h5.pkl','rb'))
r=rig.rest; tails={}
for b in rig.names:
    k=[c for c in rig.names if rig.parent[c]==b]; pref=[c for c in k if c.split('_')[0][:4]==b.split('_')[0][:4]] or k
    tails[b]=r[pref[0]] if pref else r[b]+(np.array((0,-.05,0)) if 'Hoof' in b else np.array((0,0,-.06)) if b.startswith('Tail') else np.array((0,-.1,-.12)) if b=='Head' else np.array((0,0,.04)))
tails['SaddlePoint']=r['SaddlePoint']+np.array((0,0,.1)); tails['Body']=r['Body']+np.array((0,0,.1)); tails['Torso2']=r['Torso3']; tails['Head']=r['Head']+np.array((0,-.2,-.25))
col=dict(Coat='#9a5230',Hair='#2c333c',Hoof='#9a8064',EyeBlack='#0a0808',EyeWhite='#ffffff',SaddleLeather='#8a4f28',SaddleTrim='#5a3018',Blanket='#b8452e',Leather='#6a3c20',Metal='#b0a890',Petal='#fff4e0',Leaf='#e8b030',LeafGreen='#6a8a3c')
mats={k:(srgb(v),.9) for k,v in col.items()}
order=['Horse','Blanket','Saddle','Bridle','FlowersMane']
for k in order: print(k,sum(len(f)-2 for f in parts[k]['F']))
write_glb(sys.argv[1],rig,tails,{k:parts[k] for k in order},C,30,mats)
