import json,struct,sys,collections
f=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',f[12:16])[0]; j=json.loads(f[20:20+n]); C={5126:4,5123:2,5121:1,5125:4}; K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
sz=lambda i:(lambda a:a['count']*C[a['componentType']]*K[a['type']])(j['accessors'][i]); D=collections.Counter(); T=collections.Counter()
for m in j['meshes']:
    for p in m['primitives']:
        for k,i in p['attributes'].items(): D[k]+=sz(i); T[m['name']]+=sz(i)
        D['idx']+=sz(p['indices'])
        for t in p.get('targets',[]): 
            for i in t.values(): D['morph']+=sz(i); T[m['name']+'_morph']+=sz(i)
s=set(); 
for a in j['animations']:
    for q in a['samplers']: s|={q['input'],q['output']}
D['anim']=sum(sz(i) for i in s); D['json']=n; print({k:v//1024 for k,v in D.items()}); print({k:v//1024 for k,v in T.most_common(12)})
