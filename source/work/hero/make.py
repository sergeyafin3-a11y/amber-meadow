import sys,time,pickle,os; T0=time.time()
from wear import *; from wear2 import WEAR2,COL2; import hats2; import hairs; from export import export
from rig import Rig; import pclips
HC={'girl':np.array((0,-.030,1.4690)),'boy':np.array((0,-.030,1.4760))}; HH={'girl':.318,'boy':.320}
COL=dict(Skin='#eebf9d',Hair='#8a4f2a',EyePaint='#5a3820',Brow='#5f3520',Mouth='#8e3b34',Lips='#d98a76',NoseLine='#c98a6c',Freckle='#c07a50',Shirt='#f6ecd8',Trim='#c9543a',Denim='#4f7196',DenimLight='#8fabc4',Boots='#7d4a2a',BootsTrim='#a06a3e',Sole='#4a3022',Brass='#dcae4e',Scarf='#cf4a33',Scarf2='#e0ad48',Stem='#6f8f45',Petal='#fff6e4',Leaf='#e8b030',Carrot='#e07a2c',Patch='#d9a03f',Plaid='#b8402f',PlaidCuff='#d9694a',Bone='#f0e2c4',DenimDark='#3f4c66',Belt='#5a3a24',
 Dress='#e2b13c',DressShade='#f3e6cc',Linen='#f7eeda',LinenCuff='#e6d6b4',Sash='#d9694f',Rope='#b88a50',Sand='#a98d5e',SandLight='#c9b085',Canvas='#8d6b4a',Coat_='#7d2f35',CoatDark='#4f2230',Glove='#efe2c8',Breeches='#efe4cc',BootsBlack='#33292b',
 Pine='#3f7a4a',PineMid='#569256',PineDark='#2f5c3f',BallRed='#cf3f35',BallBlue='#4f86b8',BallCream='#f6e6c4',Brass_='#e6b84c',Trunk='#7a5236',Trunk2='#5e3e2a',CoatRed='#c0362f',Fluff='#fbf4e6',Sash_='#e0ac42',Mitten='#f3e6cc',Felt='#b9b0a4',
 Straw='#ecca7a',StrawDark='#c99a48',HatBand='#c9472f',Hat='#8d5c38',HatBandDark='#4a2f22',Velvet='#2f2d3a',HelmetTrim='#6b5a4a',Star='#f2c24a',TieDark='#4a332a')
WEAR.update(WEAR2); COL.update(COL2); COL.update(hats2.COLH)
def clips(sex,only=None):
    f='/tmp/hclips_%s.pkl'%sex; J=joints(sex)
    if os.path.exists(f) and '--reclip' not in sys.argv: return pickle.load(open(f,'rb'))
    r=Rig(KEEP,PAR,J); r.soft=.06; C,info=pclips.build(r,'idle walk run ride_idle ride_walk ride_trot ride_gallop pet feed water hoe plant pickup wave sit'.split()); pickle.dump((C,info),open(f,'wb')); return C,info
def make(sex,out):
    c=HC[sex]; H,P,Q=head_parts(c,HH[sex],sex); import hats; BD=hats.Band(H); parts=dict(Head=P,Freckles=Q); print(sex,'head',count(P),round(time.time()-T0,1))
    for k,f in (hairs.GIRL if sex=='girl' else hairs.BOY).items(): parts['Hair_'+k]=f(H); hairs.hatkey(parts['Hair_'+k],H,BD); print(' hair',k,count(parts['Hair_'+k]))
    HP=part(); hands(HP,joints(sex),sex,'Skin',1.10); parts['Hands']=HP; print(' hands',count(HP))
    for k,f in ((k,f) for k,f in WEAR.items() if k not in ('tree','winter')): parts['Wear_'+k]=f(sex).P; print(' wear',k,count(parts['Wear_'+k]))
    parts.update(hats.make(H)); parts.update(hats2.make2(H)); print(' hats',{k:count(v) for k,v in parts.items() if k[:3]=='Hat'})
    C,info=clips(sex); print(info if '-v' in sys.argv else '',round(time.time()-T0,1)); export(out,joints(sex),parts,COL,C); os.system('python3 /root/work/scripts/looptag.py '+out+' >/dev/null'); print(out,os.path.getsize(out)//1024,'KB',round(time.time()-T0,1))
if __name__=='__main__':
    for s in sys.argv[1].split(','): make(s,'/root/work/chars/art/models/hero_%s.glb'%s)
