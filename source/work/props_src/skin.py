import json,struct,numpy as np,math,sys
sys.path.insert(0,'/root/work/props_src')
def load(p):
    f=open(p,'rb').read(); n=struct.unpack('<I',f[12:16])[0]; return json.loads(f[20:20+n]),f[28+n:]
def acc(j,B,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; dt={5126:'f4',5123:'u2',5121:'u1',5125:'u4'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride')
    if st and st!=k*np.dtype(dt).itemsize: return np.array([np.frombuffer(B,'<'+dt,k,o+st*q) for q in range(a['count'])])
    return np.frombuffer(B,'<'+dt,a['count']*k,o).reshape(-1,k).copy()
def trs(n):
    if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
    M=np.eye(4); q=n.get('rotation',[0,0,0,1]); x,y,z,w=q; R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); M[:3,:3]=R*np.array(n.get('scale',[1,1,1])); M[:3,3]=n.get('translation',[0,0,0]); return M
def glob(j):
    G={}
    def go(i,P): G[i]=P@trs(j['nodes'][i]); [go(c,G[i]) for c in j['nodes'][i].get('children',[])]
    for r in j['scenes'][j.get('scene',0)]['nodes']: go(r,np.eye(4))
    return G
if __name__=='__main__':
    for p in sys.argv[1:]:
        j,B=load(p); G=glob(j); s=j['skins'][0]; ibm=acc(j,B,s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); J=[G[k]@m for k,m in zip(s['joints'],ibm)]; print(p,[j['nodes'][k]['name'] for k in s['joints']]); LO=[];HI=[]
        for m in j['meshes']:
            for q in m['primitives']:
                a=q['attributes']; P=acc(j,B,a['POSITION']); W=acc(j,B,a['WEIGHTS_0']);I=acc(j,B,a['JOINTS_0']); X=np.einsum('vk,vkij,vj->vi',W/W.sum(1,keepdims=True),np.array(J)[I],np.hstack([P,np.ones((len(P),1))]))[:,:3]; print(j['materials'][q['material']]['name'],len(P),X.min(0).round(2),X.max(0).round(2))
        for k in s['joints']: print(j['nodes'][k]['name'],G[k][:3,3].round(2),end='; ')
        print()
