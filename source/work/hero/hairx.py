# причёски: шапочка волос + крупные пряди с заострёнными концами
from headx import *
def clump(P,H,pts,w,th,W=None,idx=0,side=None,k=11,mat='Hair',prof=(.75,1.05,1.0,.70,.05),n=6,tone=None,root_ao=.0,flat=.25):
    """прядь-линза: w, th в метрах; pts точки пути"""
    pts=curve(pts,k); u=np.linspace(0,1,k); wd=w*np.interp(u,[0,.22,.55,.83,1],prof); tk=th*np.interp(u,[0,.3,.8,1],[.85,1,.7,.12]); G=[];C=[]; g=[.36,.52,.66,.44,.58][idx%5] if tone is None else tone
    for i,p in enumerate(pts):
        r=nz(p-H.c-np.array((0,0,-.0))) if side is None else None; t=nz(pts[min(i+1,k-1)]-pts[max(i-1,0)]); s=nz(np.cross(r,t)) if side is None else nz(np.asarray(side,float)-t*np.dot(side,t)); up=np.cross(t,s)
        if side is None and np.dot(up,r)<0: up=-up
        row=[]
        for j in range(n):
            a=2*np.pi*j/n; c_,s_=np.cos(a),np.sin(a); row.append(p+s*c_*wd[i]/2+up*(s_ if s_>0 else s_*(1-flat))*tk[i]/2); C.append(np.array((u[i]**2,np.clip(g+(.24*c_),0,1),max(root_ao*(1-u[i])**2,.35*(s_<-.1)),1.)))
        G.append(row)
    loft(P,np.array(G),mat,[one('Head')]*(k*n) if W is None else [W(p) for p in pts for _ in range(n)],C=C,cap=(True,True))
def shell(P,H,hl,off=.016,rows=10,cols=40,puff=None,ridge=.0016,mat='Hair',seam=None):
    """шапочка: hl(phi) полярный угол края"""
    G=[];C=[]
    for r in range(rows+1):
        row=[]
        for j in range(cols):
            ph=2*np.pi*j/cols-np.pi; u=r/rows; t=max(hl(ph)*u,.02); o=off*np.interp(u,[0,.8,1],[1.05,1,.15])+ridge*np.sin(ph*17+np.sin(ph*3)*2)*np.sin(np.pi*u)
            if puff: o+=puff(ph,t)
            if seam: o-=.007*np.exp(-((ph-seam(t))/(.05/max(np.sin(t),.12)))**2)*(1-u)*(t>.1)
            row.append(H.out(ph,t,o)); C.append(np.array((0,.40+.2*np.sin(ph*17+np.sin(ph*3)*2),.55*float(smf(.80,1.,u)),1.)))
        G.append(row)
    loft(P,np.array(G),mat,[one('Head')]*((rows+1)*cols),C=C,cap=(True,False))
def shine(P,H,th0=.78,wd=.17,amt=.8,zb=0.):
    """полоса блика вокруг макушки"""
    for i,v in enumerate(P['V']):
        d=v-H.c; r=np.linalg.norm(d); th=np.arccos(np.clip(d[2]/max(r,1e-6),-1,1)); ph=np.arctan2(d[0],-d[1]); s=np.exp(-((th-th0-.05*np.sin(ph*11))/wd)**2)*amt*(P['C'][i][2]<.3)*(r<H.H*.75); c=P['C'][i].copy(); c[3]=1-s; P['C'][i]=c
hl_girl=lambda p:np.interp(abs(p),[0,.5,.95,1.25,1.6,2.1,np.pi],[.84,.90,1.10,1.50,1.86,2.20,2.40])
hl_boy=lambda p:np.interp(abs(p),[0,.5,.95,1.25,1.6,2.1,np.pi],[.80,.88,1.08,1.46,1.76,2.16,2.42])
