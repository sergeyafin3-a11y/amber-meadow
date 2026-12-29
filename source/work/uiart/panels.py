import os,sys
from paint import *
O=os.path.expanduser('~/work/uiart/out/kit'); os.makedirs(O,exist_ok=True)
def tile(a,w,h,ox=0,oy=0): # период a -> поле w,h
    return a[np.ix_((np.arange(h)-oy)%a.shape[0],(np.arange(w)-ox)%a.shape[1])]
class T: # поля с периодом середины 9-патча
    def __init__(s,w,h,mx,my,seed,py=None):
        s.w,s.h=w,h; r=np.random.default_rng(seed); s.px,s.py=w-2*mx,(h-2*my) if py is None else py; s.r=r; s.mx,s.my=mx,my
        s.yy,s.xx=np.mgrid[0:h,0:w].astype(np.float32)
    def n(s,sy,sx=None): 
        sx=sx or sy; k=1
        return tile(pnoise(s.py,s.px,sy,sx,s.r),s.w,s.h,s.mx,s.my)-.5
    def rect(s,pad,rad=0,pb=None):
        pb=pad if pb is None else pb
        x=np.minimum(s.xx-pad,s.w-1-pad-s.xx); y=np.minimum(s.yy-pad,s.h-1-pb-s.yy)
        if rad:
            qx,qy=rad-x,rad-y; out=np.sqrt(np.maximum(qx,0)**2+np.maximum(qy,0)**2); return rad-out-0+np.minimum(np.maximum(-qx,0),np.maximum(-qy,0))*((qx<0)&(qy<0))
        return np.minimum(x,y)
def save(name,rgb,a,shadow=None):
    if shadow:
        off,bl,al=shadow; g=nd.gaussian_filter(nd.shift(a,(off,off*.4),order=1),bl)*al; A=a+g*(1-a); c=hexc('3a2436'); rgb=(rgb*a[...,None]+c*(g*(1-a))[...,None])/np.maximum(A,1e-3)[...,None]; a=A
    im=np.concatenate([np.clip(rgb,0,1),np.clip(a,0,1)[...,None]],2); Image.fromarray((im*255+.5).astype(np.uint8),'RGBA').save(f'{O}/{name}.png',optimize=True)
def mix(a,b,t): return a+(b-a)*np.clip(t,0,1)[...,None]
def paper(name,w,h,mx,my,base,edge,rim,seed,pad=18,tear=1.,stain=1.,rad=6,clean=False,gutter=0):
    t=T(w,h,mx,my,seed); d=t.rect(pad,rad)+(t.n(26)*16+t.n(7)*9+t.n(2.2)*4)*tear
    a=sm(-.6,.9,d); C=np.broadcast_to(hexc(base),(h,w,3)).copy()
    blot=t.n(38)*1.1+t.n(12)*.5; C=C*(1+blot*.09*stain+t.n(1.1)*.045+t.n(3.4)*.035)[...,None]
    C=mix(C,hexc('d9a65a'),np.clip(blot-.16,0,1)*.75*stain)           # чайные разводы
    C=mix(C,hexc(edge),np.exp(-np.maximum(d-6,0)/22)*.55*(1+t.n(9)))
    if tear>.3:
        rw=5.5+t.n(6)*13; C=mix(C,hexc(rim),sm(rw+1.2,rw-1.2,d)*.9); C=C*(1-.16*np.exp(-((d-rw-1.5)/1.8)**2))[...,None]
    C=C*(1-.42*sm(2.2,.2,d))[...,None]
    if gutter:
        x=(t.w-1-pad-t.xx) if gutter>0 else (t.xx-pad); C=C*(1-.42*np.exp(-np.maximum(x,0)/26)-.10*np.exp(-np.maximum(x,0)/90))[...,None]
    save(name,C,a,(5,5,.42))
def wood(name,w,h,mx,my,col,seed,state='n',pad=10,nails=True,planks=1,rad=9,paint=0,out=None,rope=False):
    t=T(w,h,mx,my,seed,py=h); dy=4 if state=='p' else 0; d=t.rect(pad,rad,pad+8)+(t.n(18)*7+t.n(5)*4)*.8
    g=t.n(1.3,46)*1.+t.n(3.2,70)*.9; col=hexc(col); knots=0
    C=np.broadcast_to(col,(h,w,3)).copy()*(1+g*.42+t.n(16,60)*.25+t.n(1.0)*.06)[...,None]
    ring=np.sin((t.yy/h*9+t.n(20,60)*7)*2.2); C=C*(1-.10*sm(.72,.98,ring))[...,None]
    if paint: C=mix(C,hexc('c9a274')*(1+g*.4)[...,None],sm(.17,.27,t.n(2.4,22)+.25*np.exp(-np.maximum(d,0)/9)-.06)*.6)  # облезшая краска
    yy=(t.yy-pad)/(h-2*pad-8)
    C=mix(C,np.clip(C*1.25+.06,0,1),sm(.26,.04,yy)*.75); C=mix(C,C*np.array([.62,.55,.66]),sm(.74,1.0,yy+t.n(6)*.12)*.8)
    if planks>1:
        for k in range(1,planks):
            y0=pad+(h-2*pad-8)*k/planks; q=np.abs(t.yy-y0+t.n(12)*6); C=C*(1-.75*np.exp(-(q/2.4)**2))[...,None]; q2=t.yy-y0+t.n(12)*6-5; C=mix(C,C*1.25,np.exp(-(q2/3.)**2)*.6)
    if nails:
        for nx in (pad+20,w-pad-20):
            for ny in ([h/2-3] if planks==1 else [pad+(h-2*pad-8)*(k+.5)/planks for k in range(planks)]):
                r=np.hypot(t.xx-nx,t.yy-ny); C=mix(C,hexc('4b4448'),sm(6.2,4.8,r)); C=mix(C,hexc('a9a6a8'),sm(2.6,1.2,np.hypot(t.xx-nx+1.6,t.yy-ny+1.8)))
    iw=3.2+t.n(9)*5; C=mix(C,col*.18+INK*.8,sm(iw+1,iw-1,d))
    if state=='h': C=np.clip(C*1.13+.03,0,1)
    if state=='p': C=C*.86
    if state=='d': g_=C.mean(2,keepdims=True); C=(C*.22+g_*.5)*np.array([1.0,.95,.86])+np.array([.17,.155,.135])
    a=sm(-.7,.7,d)*(1 if state!='d' else .85)
    if dy: a=nd.shift(a,(dy,0),order=0); C=np.stack([nd.shift(C[...,i],(dy,0),order=1,mode='nearest') for i in range(3)],2)
    save(name,C,a,((5,5,.45) if state!='p' else (2,3,.4)))
def stitch(C,t,d,at,col,L=17,wd=2.6,on=.58): # строчка вдоль края на глубине at
    band=np.exp(-((d-at)/wd)**4); top=(np.minimum(t.yy,t.h-t.yy)<np.minimum(t.xx,t.w-t.xx)); p=np.where(top,t.xx-t.mx,t.yy-t.my)
    # целое число стежков в периоде
    nx=max(1,round(t.px/L)); ny=max(1,round(t.py/L)); ph=np.where(top,p*nx/t.px,p*ny/t.py)%1.
    m=band*sm(0,.1,ph)*sm(on,on-.1,ph); C=C*(1-.35*np.exp(-((d-at-1.6)/3.4)**2)*sm(on+.08,on-.06,ph))[...,None]; return mix(C,hexc(col),m)
def cloth(name,w,h,mx,my,col,seed,st='f3e2ba',pad=12,rad=10,leather=False,at=13,ink=1.,al=1.,sw=0,state='n'):
    t=T(w,h,mx,my,seed); d=t.rect(pad,rad)+(t.n(16)*6+t.n(4)*3)
    C=np.broadcast_to(hexc(col),(h,w,3)).copy()
    if leather: C=C*(1+t.n(1.6)*.16+t.n(14)*.30+t.n(5)*.16)[...,None]; C=mix(C,np.clip(C*1.35+.05,0,1),np.exp(-((d-7)/5)**2)*.35)
    else: C=C*(1+np.sin(t.xx*2*np.pi*round(t.px/5)/t.px)*.05+np.sin(t.yy*2*np.pi*round(t.py/5)/t.py)*.05+t.n(1.,5)*.10+t.n(5,1.)*.10+t.n(18)*.24)[...,None]
    C=mix(C,C*np.array([.60,.52,.62]),np.exp(-np.maximum(d,0)/9)*.6)
    if st: C=stitch(C,t,d,at,st)
    iw=2.6+t.n(8)*4; C=mix(C,hexc(col)*.2+INK*.75,sm(iw+1,iw-1,d)*ink)
    if state=='h': C=np.clip(C*1.12+.02,0,1)
    save(name,C,sm(-.7,.7,d)*al,(4,5,.4))
def outline(name,w,h,mx,my,col,seed,pad=5,wd=3.4,rad=12,dash=False):
    t=T(w,h,mx,my,seed); d=t.rect(pad+4,rad)+t.n(10)*5; C=np.broadcast_to(hexc(col),(h,w,3)).copy(); a=np.exp(-((d-2)/(wd*(1+t.n(6)*.8)))**4); g=np.exp(-np.abs(d-2)/7)*.35
    save(name,C*(1+t.n(2)*.15)[...,None],np.maximum(a,g))
def main():
    paper('paper',560,560,100,100,'f5e7c6','d8ae6a','fdf7e6',3)
    paper('paper_s',300,240,70,70,'f7eace','dcb673','fdf7e6',5,pad=14,tear=.7)
    paper('kraft',320,320,80,80,'dcc090','b48a52','efdcb4',7,pad=14,tear=.6)
    paper('page_l',560,640,110,120,'f7ebcf','dcb87c','fdf7e6',9,pad=10,tear=.16,rad=16,gutter=1)
    paper('page_r',560,640,110,120,'f7ebcf','dcb87c','fdf7e6',11,pad=10,tear=.16,rad=16,gutter=-1)
    for s in 'nhpd':
        wood('wood_'+s,420,128,80,46,'c08a4c',21,s); wood('red_'+s,420,128,80,46,'b34a35',23,s,paint=1)
    wood('sign',640,190,120,80,'b57f45',31,planks=2)
    wood('board',560,560,100,100,'a8743f',33,planks=5,nails=True)
    wood('trough',260,60,40,24,'6b4a30',35,nails=False,pad=5,rad=14)
    cloth('slot',220,220,60,60,'e9d3a2',41,st=None,ink=.55); cloth('slot_h',220,220,60,60,'f3e0b2',41,st='c98a3c',ink=.8); cloth('slot_on',220,220,60,60,'f6e4b8',41,st='b5452f',ink=1)
    cloth('slot_w',220,220,60,60,'c9d8df',43,st='b23a30',ink=.7)
    cloth('leather',260,120,60,44,'8a4f2c',45,leather=True); cloth('leather_h',260,120,60,44,'a5663a',45,leather=True); cloth('leather_on',260,120,60,44,'b5533c',45,leather=True)
    cloth('cover',520,520,110,110,'6d3b24',47,leather=True,st='c99a5a',at=22,rad=22,pad=12)
    cloth('blue',300,130,70,48,'557a96',49); cloth('linen',360,360,80,80,'ead9b4',51,st='b5533c',at=16)
    outline('focus',420,128,80,46,'fff3cf',61); outline('focus_s',220,220,60,60,'c4502f',63)
    
if __name__=='__main__': main()
