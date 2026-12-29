# сжатие glb без потерь на глаз: веса и (кроме праздничной попоны) цвета в байтах
import sys,json,struct,numpy as np
D={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}; K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
for f in sys.argv[1:]:
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[20+n+8:]; ac=j['accessors']; bv=j['bufferViews']; new={}
    def rd(i): a=ac[i]; v=bv[a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(B,D[a['componentType']],a['count']*K[a['type']],o).reshape(a['count'],-1)
    for m in j['meshes']:
        for p in m['primitives']:
            for k,i in p['attributes'].items():
                if i in new: continue
                if k=='WEIGHTS_0' and ac[i]['componentType']==5126:
                    w=np.rint(rd(i)*255).astype(int); e=255-w.sum(1); w[np.arange(len(w)),w.argmax(1)]+=e; new[i]=w.astype(np.uint8)
                elif k=='COLOR_0' and ac[i]['componentType']==5123 and m['name']!='BlanketWinter': new[i]=np.rint(rd(i)/257.).astype(np.uint8)
    out=b''; done={}
    for i,a in enumerate(ac):
        if i in new: a['componentType']=5121; a['normalized']=True; a.pop('min',None); a.pop('max',None)
    ow={a['bufferView']:i for i,a in enumerate(ac) if 'bufferView' in a}
    for q,v in enumerate(bv):
        d=new[ow[q]].tobytes() if ow.get(q) in new else B[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]; v['byteOffset']=len(out); v['byteLength']=len(d); out+=d+b'\0'*(-len(d)%4)
    j['buffers'][0]['byteLength']=len(out); s=json.dumps(j,separators=(',',':')).encode(); s+=b' '*(-len(s)%4)
    o=struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(out),b'BIN\0')+out; open(f,'wb').write(b'glTF'+struct.pack('<II',2,12+len(o))+o); print(f,len(b)//1024,'->',(12+len(o))//1024,'KB')
