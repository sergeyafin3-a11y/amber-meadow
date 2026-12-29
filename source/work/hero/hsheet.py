import json,sys
M=['long','short','braids','waves']; r=lambda **k:json.dumps({('from' if a=='f_' else 'to' if a=='t_' else a):v for a,v in k.items()})
O={}
O['mr']=r(out='/tmp/H_mr.png',gap=2.15,items=[{"horse":{"mane":m},"yaw":-62} for m in M],f_=[0,2.6,11],t_=[0,1.1,0],fov=24)
O['ml']=r(out='/tmp/H_ml.png',gap=2.15,items=[{"horse":{"mane":m,"saddle":"9a5a2c" if m=='waves' else ""},"yaw":60} for m in M],f_=[0,3.4,10.5],t_=[0,1.15,0],fov=24)
O['hd']=r(out='/tmp/H_hd.png',gap=1.5,items=[{"horse":h,"yaw":-32} for h in({"mane":"long","head":"flowers"},{"mane":"braids","head":"antlers"},{"mane":"waves","saddle":"4e3024"},{"mane":"short","coat":"grey"})],f_=[0,2.5,6.2],t_=[0,1.62,.7],fov=22)
O['bw']=r(out='/tmp/H_bw.png',gap=2.9,items=[{"horse":{"mane":"braids","blanket":"winter","head":"antlers","shoes":True},"yaw":-70},{"horse":{"mane":"long","blanket":"winter","saddle":"4e3024","shoes":True},"yaw":65}],f_=[0,2.6,8],t_=[0,1.05,0],fov=20)
O['sh']=r(out='/tmp/H_sh.png',gap=2,items=[{"horse":{"shoes":True},"yaw":-50}],f_=[0.2,1.0,3.2],t_=[0,.18,.3],fov=26)
C=['bay','chestnut','black','grey','white','palomino','buckskin','pinto','blue','rose']
O['c1']=r(out='/tmp/H_c1.png',gap=2.1,items=[{"horse":{"coat":c,"hair":h,"sock_amount":.4*(i%2),"blaze_amount":.6*(i%2)},"yaw":-60} for i,(c,h) in enumerate(zip(C[:5],['2a262b','b2602c','2a262b','c9cdd6','efe0bf']))],f_=[0,2.6,11],t_=[0,1.1,0],fov=24)
O['c2']=r(out='/tmp/H_c2.png',gap=2.1,items=[{"horse":{"coat":c,"hair":h},"yaw":-60} for i,(c,h) in enumerate(zip(C[5:],['efe0bf','2a262b','5b3320','2a262b','efe0bf']))],f_=[0,2.6,11],t_=[0,1.1,0],fov=24)
if __name__=='__main__': open(sys.argv[1],'w').write('\n'.join(O[k] for k in sys.argv[2:]))
