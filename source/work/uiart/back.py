import os
from paint import *
import panels as P
O=P.O
def room(name,wall,W=720,H=900,seed=5,floor=True):
    t=P.T(W,H,0,0,seed); r=t.r; n=9; C=np.zeros((H,W,3),np.float32); g=t.n(60,1.6)*1.+t.n(80,4)*.9
    base=hexc(wall); idx=(t.xx+t.n(200,3)*3)/(W/n); k=np.floor(idx).astype(int)%n; tone=r.uniform(-.10,.10,n)[k]
    C[:]=base; C=C*(1+tone+g*.34+t.n(30)*.16)[...,None]; fr=idx%1.; e=np.minimum(fr,1-fr)*W/n
    C=C*(1-.72*np.exp(-(e/2.6)**2))[...,None]; C=P.mix(C,C*1.3,np.exp(-((fr*W/n-7)/3.)**2)*.5)
    for y0 in (H*.30,): 
        d=np.abs(t.yy-y0-t.n(12,60)*8); m=sm(25,23,d); B=np.broadcast_to(base*.86,(H,W,3))*(1+t.n(1.6,60)*.5)[...,None]; C=P.mix(C,B,m); C=C*(1-.6*np.exp(-((d-24)/2.6)**2))[...,None]; C=P.mix(C,C*.62,sm(0,1,1-np.clip((t.yy-y0-25)/26,0,1))*(t.yy>y0+25)*.8)
    # окно света
    u=(t.xx-W*.5)/W; v=(t.yy-H*.42)/H; L=np.exp(-(u*u*5+v*v*5)); C=C*(.62+.62*L)[...,None]; C=P.mix(C,hexc('ffd590'),np.clip(L-.45,0,1)*.42)
    ray=np.clip(np.sin((t.xx+t.yy*.55)/W*7.5+.8),0,1)**2*np.exp(-((t.yy/H-.35)/.6)**2); C=P.mix(C,hexc('ffe3a8'),ray*.16)
    if floor:
        fy=H*.80+t.n(14,30)*26+t.n(5,3)*18; m=sm(-3,3,t.yy-fy); c=Cv(W,H,unit=7.2,seed=seed+1); s=(c.dirn(12,5,.35)*.6+c.dirn(-24,5,.35)*.6+c.dirn(80,3,.35)*.3); S=hexc('d9a648')*(.25+1.0*(s-.25))[...,None]*(1-.35*sm(H*.8,H,t.yy))[...,None]; S=S*(.7+.45*L)[...,None]; C=P.mix(C,S,m); C=C*(1-.5*np.exp(-((t.yy-fy)/9)**2))[...,None]
    im=Image.fromarray((np.clip(C,0,1)*255).astype(np.uint8)); im.save(f'{O}/{name}.png'); print(name,im.size)
room('room','8f6a4a'); 
