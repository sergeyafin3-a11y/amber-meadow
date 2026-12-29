import json,struct,sys,numpy as np
f=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',f[12:16])[0]; j=json.loads(f[20:20+n]); B=f[28+n:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; dt={5126:'f4',5123:'u2',5121:'u1',5125:'u4'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    return np.frombuffer(B,'<'+dt,a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
for m in j['meshes']:
    for p in m['primitives']:
        P=acc(p['attributes']['POSITION']); a=p['attributes']; s=[m['name'],j['materials'][p['material']]['name'],'tris',j['accessors'][p['indices']]['count']//3,'bb',P.min(0).round(2),P.max(0).round(2),'morph',len(p.get('targets',[]))]
        if 'TEXCOORD_1' in a: u=acc(a['TEXCOORD_0']);w=acc(a['TEXCOORD_1']); s+=['uverr',abs(u-P[:,[2,1]]).max().round(4),abs(w[:,0]-P[:,0]).max().round(4)]
        s+=[k for k in a if 'COLOR' in k or 'WEIGHTS_1' in k]; print(*s)
for a in j.get('animations',[]): print(a['name'],'len',round(max(j['accessors'][s['input']]['max'][0] for s in a['samplers']),3),'ch',len(a['channels']))
print('nodes',[(x['name'],x.get('scale'),x.get('rotation')) for x in j['nodes'] if 'mesh' in x or 'children' in x][:3])
