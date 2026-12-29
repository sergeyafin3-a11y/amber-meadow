from hairx import *
from human import braid
def O(H): return lambda ph,th,o:H.out(ph,th,o)
def fringe(P,H,part=0.,w=.060,full=1.,sides=True):
    """мягкая чёлка на две стороны от пробора, лоб чуть открыт"""
    o=O(H); k=H.k
    for sg in(1,-1):
        clump(P,H,[o(part+sg*.06,.36,.018),o(part*.6+sg*.34,.74,.026),o(sg*.72,1.06,.024),o(sg*1.02,1.42,.020),o(sg*1.14,1.80,.018)],.070*k,.026*k,idx=0,root_ao=.3)
        clump(P,H,[o(part+sg*.02,.44,.022),o(part*.5+sg*.22,.80,.030),o(sg*.50,1.06,.025),o(sg*.76,1.34,.019)],.054*k,.024*k,idx=2)
        clump(P,H,[o(part+sg*.12,.30,.020),o(sg*.72,.70,.027),o(sg*1.22,1.12,.026),o(sg*1.46,1.60,.022),o(sg*1.52,2.02,.016)],.078*k,.028*k,idx=4)
    clump(P,H,[o(part-.02,.46,.024),o(part*.5+.10,.80,.032),o(.24,1.02,.027),o(.30,1.20,.020)],.040*k,.020*k,idx=1)
def h_braid(H):
    P=part(); o=O(H); k=H.k; shell(P,H,hl_girl,off=.018); fringe(P,H,part=-.10)
    for sg in(1,-1):
        for i,(a,b) in enumerate(((1.75,2.1),(2.15,2.5),(2.6,2.85))): clump(P,H,[o(sg*a*.8,.42,.018),o(sg*a,1.0,.025),o(sg*b,1.65,.024),o(sg*(b+.22),2.08,.020),o(sg*3.08,2.36,.014)],.074*k,.026*k,idx=i)
    n0=o(np.pi,2.12,.022); pl=n0[2]; wb=lambda p:(lambda u:one('Head')*(1-u)+one('Chest')*u)(float(np.clip((pl-.03-p[2])/.15,0,1)))
    path=[n0+np.array((0,-.012,.015)),n0+np.array((.012,.030,-.035)),n0+np.array((.034,.044,-.10)),n0+np.array((.050,.048,-.18)),n0+np.array((.050,.046,-.26)),n0+np.array((.040,.050,-.33))]
    braidx(P,H,path,.066,wb); shine(P,H); return P
def braidx(P,H,path,w0,Wf,n=8,tie='Hair'):
    c=curve(path,n*4+1); 
    for i in range(n):
        u=i/(n-1); s=1 if i%2 else -1; a=c[i*4]; b=c[min(i*4+5,len(c)-1)]; t=nz(b-a); back=nz(np.array((0,1.,0))-t*t[1]); x=np.cross(t,back); w=w0*(1-.42*u)*(1 if i else .85)
        pts=[a+x*s*w*.55-t*w*.30-back*w*.10,a+x*s*w*.48+back*w*.10+t*w*.05,(a+b)/2+x*s*w*.26+back*w*.24,(a+b)/2-x*s*w*.02+back*w*.12+t*w*.30,b-x*s*w*.22+t*w*.42-back*w*.10]
        clump(P,H,pts,w*.80,w*.78,W=Wf,idx=(i%2)*2,side=nz(x*.75+t*.65*s),k=9,n=8,prof=(.45,1.,1.08,.85,.30),flat=0,tone=.30+.4*(i%2))
    e=c[-1]; t=nz(c[-1]-c[-3]); tube(P,[e-t*.010,e+t*.003,e+t*.016],[w0*.28,w0*.36,w0*.28],tie,[Wf(e)]*3,n=9)
    for j in range(5):
        a=2*np.pi*j/5; d=np.array((np.cos(a),np.sin(a)*.8,0)); clump(P,H,[e+t*.008+d*w0*.08,e+t*.040+d*w0*.34,e+t*.066+d*w0*.36,e+t*(.095+.012*(j%2))+d*w0*.10],w0*.55,w0*.42,W=Wf,idx=j,side=np.cross(t,d),k=7)
def h_short(H):
    """короткая стрижка: объёмные пряди вбок"""
    P=part(); o=O(H); k=H.k; shell(P,H,hl_boy,off=.018); rng=np.random.default_rng(2)
    # бока и затылок
    for i in range(15):
        a=-np.pi+2*np.pi*(i+.5)/15; f=abs(a)
        if f<1.05: continue
        e=float(hl_boy(a)); clump(P,H,[o(a*.93,.40,.020),o(a*.98,.80*e*.62,.028),o(a,.80*e,.024),o(a+.05*np.sin(i*2.1),e*1.06,.010)],.074*k,.026*k,idx=i,prof=(.6,1.05,1.,.72,.06))
    # чёлка волной от пробора слева
    q=-.55
    for i,(a1,a2,t1,t2,w) in enumerate(((-.55,-.80,.80,1.16,.050),(-.36,-.42,.76,1.05,.056),(-.10,-.08,.74,1.04,.060),(.20,.30,.76,1.06,.060),(.50,.68,.80,1.12,.060),(.80,1.02,.92,1.30,.056))):
        clump(P,H,[o(q+.10*i,.30,.022),o(q*.5+a1*.6+.04*i,.52,.040),o(a1,t1,.040),o((a1+a2)/2+.05,(t1+t2)/2,.030),o(a2+.12,t2,.018)],w*k*1.15,.030*k,idx=i,prof=(.6,1.05,1.05,.75,.06))
    for sg in(1,-1): clump(P,H,[o(sg*.95,.75,.026),o(sg*1.20,1.15,.024),o(sg*1.32,1.55,.018),o(sg*1.36,1.86,.010)],.040*k,.018*k,idx=1)
    for i in range(5): a=q+.35+i*.5; clump(P,H,[o(a-.2,.10,.022),o(a,.32,.036),o(a+.25,.58,.032),o(a+.42,.80,.022)],.058*k,.026*k,idx=i+1)
    shine(P,H,.70); return P

def fall(H,ph,z,ex=0.,k=(.405,.42)):
    """точка у головы на азимуте ph и высоте z (доля головы), волосы висят отвесно"""
    return H.world([[np.sin(ph)*(k[0]+ex),-np.cos(ph)*(k[1]+ex)+.03,z]])[0]
def bodyback(H,x,z): return np.array((x,.088+.030*(1-min(1,abs(x)/.14)**2)*0+(.0 if z>1.24 else .0),z))
def wneck(z0,z1):
    def f(p): u=float(smf(z0,z1,p[2])); return one('Head')*(1-u)+one('Chest')*u
    return f
def h_long(H):
    P=part(); o=O(H); k=H.k; shell(P,H,hl_girl,off=.020); W=wneck(H.zb+.03,H.zb-.10); zb=H.zb
    # боковой пробор
    q=.42
    clump(P,H,[o(q+.02,.34,.022),o(-.05,.62,.032),o(-.52,.95,.028),o(-.98,1.38,.024),o(-1.16,1.80,.020)],.082*k,.030*k,idx=0,root_ao=.3)
    clump(P,H,[o(q-.10,.24,.022),o(-.65,.55,.032),o(-1.15,1.05,.028),o(-1.42,1.60,.024),fall(H,-1.42,.18,.02)],.090*k,.032*k,idx=4)
    clump(P,H,[o(q+.0,.44,.026),o(.02,.76,.035),o(-.36,1.02,.028),o(-.64,1.28,.020)],.056*k,.024*k,idx=2)
    clump(P,H,[o(q+.04,.36,.022),o(.70,.70,.030),o(1.02,1.10,.026),o(1.16,1.50,.022),o(1.20,1.84,.018)],.074*k,.028*k,idx=1)
    clump(P,H,[o(q+.14,.26,.022),o(1.10,.62,.030),o(1.38,1.15,.027),o(1.50,1.62,.022),fall(H,1.45,.18,.02)],.086*k,.030*k,idx=3)
    # длинная волна за плечами и две пряди вперёд
    n=9
    for j in range(n):
        u=j/(n-1)*2-1; a=np.pi+u*1.45; x=np.sin(a)*.120*(-1)*(-1); L=[.98,.94,.90,.88,.87,.88,.91,.95,.99][j]; bz=lambda z:.100 if z<1.22 else .085
        clump(P,H,[o(a,.20,.010),o(a,.80,.024),o(a,1.25,.028),fall(H,a,.30,.02),np.array((x*.92,bz(1.3)+.002-.035*abs(u)**2,zb-.02)),np.array((x*1.05,bz(1.1)+.012-.045*abs(u)**3,zb-.16)),np.array((x*.98+.012*np.sin(j*2),bz(1.)+.020-.03*abs(u)**3,L))],(.080-.014*(j%2))*k,(.032+.012*(j%2))*k,W=W,idx=j*2,k=14,prof=(.35,1.,1.05,.80,.07))
    for sg in(1,-1): clump(P,H,[o(sg*1.50,.90,.028),fall(H,sg*1.42,.42,.035),fall(H,sg*1.34,.12,.02),np.array((sg*.108,-.052,zb-.08)),np.array((sg*.098,-.112,zb-.17)),np.array((sg*.085,-.122,zb-.27))],.062*k,.030*k,W=wneck(zb+.02,zb-.09),idx=1+(sg>0),k=13,prof=(.6,1.,1.,.75,.08))
    shine(P,H); return P
def h_bob(H):
    P=part(); o=O(H); k=H.k; shell(P,H,hl_girl,off=.022); zb=H.zb
    # ровная чёлка
    for j,a in enumerate(np.linspace(-.78,.78,7)): clump(P,H,[o(a*.35,.14,.012),o(a*.7,.50,.027),o(a*.95,.86,.029),o(a*1.04,1.16+.05*(j%2)+.03*abs(a),.020)],.062*k,.024*k,idx=j*2,prof=(.35,.9,1.08,1.0,.30))
    n=15
    for j in range(n):
        a=1.02+(2*np.pi-2.04)*j/(n-1); f=np.cos(a); zt=.055 if f<.2 else .035; ins=-.055 if f<.3 else -.02
        clump(P,H,[o(a,.16,.010),o(a,.55,.022),o(a,1.05,.027),fall(H,a,.46,.022),fall(H,a,.26,.036),fall(H,a,zt+.03*(j%2),ins)],.084*k,.036*k,idx=j*2,k=12,prof=(.30,.95,1.08,1.0,.22))
    shine(P,H); return P
def h_ponytail(H):
    P=part(); o=O(H); k=H.k; shell(P,H,hl_girl,off=.018); fringe2(P,H)
    c0=o(np.pi,1.12,.030)
    for j in range(13): a=1.25+(2*np.pi-2.5)*j/12; clump(P,H,[o(a,1.9+.25*(abs(a-np.pi)<.9),.012),o(a+(np.pi-a)*.25,1.62,.024),o(a+(np.pi-a)*.6,1.36,.026),c0+nz(o(a,1.3,0)-c0)*.012],.066*k,.022*k,idx=j,prof=(.5,1.,1.,.8,.5))
    i0=len(P['V']); d=nz(c0-H.c); tube(P,[c0-d*.006,c0+d*.006,c0+d*.020],[.024,.028,.024],'Hair',[one('Head')]*3,n=9,flat=1); W=lambda p:(lambda u:one('Head')*(1-u)+one('Chest')*u)(float(np.clip((c0[2]-.10-p[2])/.22,0,1))*.8)
    for j in range(8):
        a=2*np.pi*j/8; r=.026 if j else 0; x,y=np.cos(a)*r,np.sin(a)*r; L=.30+.05*np.sin(j*2.3)
        clump(P,H,[c0+d*.008+np.array((x*.3,0,y*.3)),c0+d*.045+np.array((x,.004,.022+y)),c0+np.array((x*1.7,.092+y*.5,-.045+y*.4)),c0+np.array((x*1.9,.108+y*.9,-.15)),c0+np.array((x*1.5+.010,.085+y*.9,-L*.8)),c0+np.array((x*.8+.018,.100+y*.4,-L))],(.058-.010*(j%2))*k,.036*k,W=W,idx=j*2,k=12,prof=(.5,1.,1.05,.75,.06))
    # бант
    for g in(1,-1): lock(P,[c0+d*.020,c0+d*.024+np.array((g*.030,0,.020)),c0+d*.020+np.array((g*.052,0,.004)),c0+d*.018+np.array((g*.026,0,-.012)),c0+d*.020],[.010,.030,.030,.024,.010],[.008]*5,[(0,.3,1)]*5,'Hair',[one('Head')]*5,n=6)
    P['low']=[(i0,len(P['V']),o(np.pi,1.86,.030)-c0)]; shine(P,H); return P
def fringe2(P,H):
    """чёлка набок с парой свободных прядок"""
    o=O(H); k=H.k; q=.45
    for i,(a,t,w) in enumerate(((-.95,1.42,.064),(-.62,1.22,.062),(-.28,1.10,.058),(.02,1.04,.046))): clump(P,H,[o(q,.30+.04*i,.022+.003*i),o(q*.4+a*.45,.60+.04*i,.036),o(a,(t+.62)/2+.03,.033),o(a-.18,t,.020)],w*k,.026*k,idx=i,prof=(.55,1.05,1.05,.75,.07))
    clump(P,H,[o(q+.05,.30,.022),o(.80,.66,.030),o(1.05,1.10,.026),o(1.15,1.45,.018)],.064*k,.026*k,idx=3)
    for sg in(1,-1): clump(P,H,[o(sg*1.16,.95,.024),o(sg*1.24,1.40,.026),o(sg*1.22,1.86,.026),fall(H,sg*1.12,.10,-.01)],.034*k,.018*k,idx=1+(sg>0),prof=(.6,1.,.95,.7,.08))
def h_bun(H):
    P=part(); o=O(H); k=H.k; shell(P,H,hl_girl,off=.018); c0=o(np.pi,.62,.030); d=nz(c0-H.c)
    # всё собрано к макушке
    for j in range(17):
        a=-np.pi+2*np.pi*(j+.5)/17; f=abs(a); e=float(hl_girl(a)); tgt=c0+nz(o(a,1.0,0)-c0)*.022
        clump(P,H,[o(a,e*1.04,.001),o(a,e*.74,.022),(o(a,e*.42,.026)+tgt)/2+nz(o(a,e*.5,0)-H.c)*.004 if f>1.8 else o(a+(np.pi-f)*.0,e*.40,.026),tgt],.070*k,.020*k,idx=j,prof=(.20,1.0,1.,.75,.5))
    i0=len(P['V']); ct=c0+d*.030; x=np.array((1.,0,0)); y=nz(np.cross(d,x)); sphere(P,ct,.044,'Hair',one('Head'),n=14,m=8,colr=[np.array((0,.5,.3,1.))]*112)
    for j in range(7):
        a=2*np.pi*j/7; pts=[]
        for t in np.linspace(0,1,7): b=a+t*1.9; el=-.75+t*2.0; pts.append(ct+(x*np.cos(b)*np.cos(el)+y*np.sin(b)*np.cos(el)+d*np.sin(el))*.050)
        clump(P,H,pts,.036*k,.018*k,idx=j,side=None,k=9,prof=(.4,1.,1.,.8,.3)) if False else lockball(P,ct,pts,.034*k,.016*k,j)
    tube(P,[c0-d*.004,c0+d*.004,c0+d*.010],[.034,.037,.032],'Hair',[one('Head')]*3,n=12,side=[x]*3); i1=len(P['V'])
    for sg in(1,-1): clump(P,H,[o(sg*1.16,1.02,.022),o(sg*1.24,1.42,.026),o(sg*1.22,1.86,.026),fall(H,sg*1.14,.14,-.01)],.030*k,.017*k,idx=2,prof=(.6,1.,.95,.7,.08))
    for a,q in((-.42,1.34),(.30,1.16)): clump(P,H,[o(a*.5,.52,.022),o(a*.9,.84,.034),o(a*1.5,(q+.84)/2,.032),o(a*1.9,q,.018)],.030*k,.016*k,idx=1,prof=(.3,1.,.95,.7,.06))
    P['low']=[(i0,i1,o(np.pi,1.98,.026)-c0)]; shine(P,H,.95); return P
def lockball(P,c,pts,w,th,idx):
    pts=curve(pts,9); u=np.linspace(0,1,9); G=[];C=[]
    for i,p in enumerate(pts):
        r=nz(p-c); t=nz(pts[min(i+1,8)]-pts[max(i-1,0)]); s=np.cross(r,t); a_=np.interp(u[i],[0,.25,.75,1],[.3,1,1,.3])
        for j in range(6): q=2*np.pi*j/6; G.append(p+s*np.cos(q)*w*a_/2+r*np.sin(q)*th*a_/2); C.append(np.array((0,np.clip([.25,.7,.5][idx%3]+.25*np.cos(q),0,1),.35*(np.sin(q)<-.1),1)))
    loft(P,np.array(G).reshape(9,6,3),'Hair',[one('Head')]*54,C=C,cap=(True,True))
def curlball(P,c,r,idx,W=None,H=None):
    """завиток: пружинка, лежащая на голове"""
    rng=np.random.default_rng(idx); ns=4 if W is None else 6; n=nz(c-CURLC[0]); x=nz(np.cross(n,(rng.uniform(-.6,.6),.2,1.))); y=np.cross(n,x); s=1 if idx%2 else -1; a0=rng.uniform(0,6.28); k=9; G=[];C=[]; u=np.linspace(0,1,k); g=[.38,.62,.50][idx%3]; pts=[]
    for t in u: a=a0+s*t*7.0; q=r*(.92-.62*t); pts.append(c+(x*np.cos(a)+y*np.sin(a))*q+n*r*(-.45+1.05*t))
    pts=np.array(pts); w=r*.66*np.interp(u,[0,.15,.7,1],[.35,1,1,.45])
    for i,p in enumerate(pts):
        t=nz(pts[min(i+1,k-1)]-pts[max(i-1,0)]); o=nz(np.cross(t,n)); m=np.cross(o,t)
        for j in range(ns): a=2*np.pi*(j+.5)/ns; G.append(p+o*np.cos(a)*w[i]+m*np.sin(a)*w[i]); C.append(np.array((0,np.clip(g+.07*np.cos(a),0,1),.5*max(0,-np.sin(a))+.25*(1-u[i])*0,1)))
    loft(P,np.array(G).reshape(k,ns,3),'Hair',[one('Head') if W is None else W(c)]*(k*ns),C=C,cap=(True,True))
CURLC=[None]
def h_curly(H):
    CURLC[0]=H.c; P=part(); o=O(H); k=H.k; shell(P,H,hl_girl,off=.018); rng=np.random.default_rng(5); W=wneck(H.zb+.05,H.zb-.10); i=0
    for t,m,r,off in((.12,1,.044,.030),(.48,6,.044,.034),(.88,9,.043,.040),(1.28,11,.042,.044),(1.70,11,.042,.048)):
        for j in range(m):
            a=2*np.pi*(j+.5*(i%2))/m+.2; a=(a+np.pi)%(2*np.pi)-np.pi; i+=1
            if t>float(hl_girl(a))*.98: continue
            lim=float(hl_girl(a)); tt=min(t+rng.uniform(-.06,.06),lim*.95); curlball(P,o(a,tt,off+rng.uniform(-.005,.006)),(r+rng.uniform(-.005,.005))*k*.92,i)
    for z,ex,m in((.26,.078,8),(.03,.082,8),(-.18,.045,7)):
        for j in range(m): a=np.pi+np.linspace(-1.72,1.72,m)[j]; i+=1; curlball(P,fall(H,a,z+rng.uniform(-.03,.03),ex+rng.uniform(-.012,.012)),(.044+rng.uniform(-.004,.004))*k*.95,i,W=W)
    for a,t in((-.62,.92),(-.20,.80),(.22,.82),(.60,.95)): i+=1; curlball(P,o(a,t,.034),.030*k,i)
    shine(P,H,.8,wd=.22,amt=.6); return P
# ---- мальчик
def h_messy(H):
    P=part(); o=O(H); k=H.k; shell(P,H,hl_boy,off=.020); rng=np.random.default_rng(8); i=0
    for t0,m,L,w,up in((1.45,11,.62,.070,.022),(.98,12,.66,.072,.030),(.52,9,.66,.072,.038),(.12,6,.62,.066,.044)):
        for j in range(m):
            a=2*np.pi*(j+.37*(i%3))/m; a=(a+np.pi)%(2*np.pi)-np.pi; i+=1; e=float(hl_boy(a)); f=abs(a)
            if t0>e*.86: continue
            tw=rng.uniform(-.28,.28)+.22; t1=min(t0+L,e+.12+.10*rng.random()); mid=(t0+t1)/2; clump(P,H,[o(a,t0,.016),o(a+tw*.3,t0*.6+mid*.4+.02,.034+up*.3),o(a+tw*.7,mid+.05,.030+up*.6),o(a+tw,t1,.018+up*(.9 if i%2 else .35))],w*k,.030*k,idx=i,k=9,prof=(.55,1.05,1.,.70,.05))
    for g,(a,b) in enumerate(((.3,.7),(-.4,-.9),(.05,.25))): clump(P,H,[o(a*.4+2.6,.10,.020),o(a+2.8,.12,.052),o(b+2.9,.34,.080-.012*g)],.040*k,.022*k,idx=g,k=8,prof=(.6,1.,.9,.6,.05))
    shine(P,H,.70,amt=.6); return P
def h_curly_b(H):
    CURLC[0]=H.c; P=part(); o=O(H); k=H.k; shell(P,H,hl_boy,off=.014); rng=np.random.default_rng(3); i=0
    for t,m,r,off in((.14,2,.040,.030),(.50,7,.041,.036),(.88,11,.040,.036),(1.24,12,.037,.030),(1.56,12,.032,.022),(1.86,10,.028,.016),(2.14,8,.026,.012)):
        for j in range(m):
            a=2*np.pi*(j+.5*(i%2))/m+.1; a=(a+np.pi)%(2*np.pi)-np.pi; i+=1
            if t>float(hl_boy(a))*1.02: continue
            curlball(P,o(a,t+rng.uniform(-.05,.05),off+rng.uniform(-.004,.006)),(r+rng.uniform(-.004,.004))*k*.95,i)
    for a,t in((-.68,1.0),(-.34,.92),(.02,.90),(.36,.93),(.70,1.02)): i+=1; curlball(P,o(a,t+rng.uniform(-.04,.04),.024),.028*k,i)
    shine(P,H,.8,wd=.22,amt=.6); return P
def h_side(H):
    P=part(); o=O(H); k=H.k; shell(P,H,hl_boy,off=.017); q=.62
    for i,(a,t,w,h) in enumerate(((-1.25,1.40,.074,.028),(-1.02,1.20,.074,.036),(-.72,1.06,.072,.044),(-.38,.98,.066,.050),(-.04,.93,.056,.048),(.24,.90,.044,.040))): clump(P,H,[o(q+.05*i,.16+.05*i,.022),o(q*.6+a*.35,.46+.03*i,h*.95),o(a*.9,t*.80,h),o(a-.16,t+.03,.018+.004*(i%2))],w*k,.034*k,idx=i,prof=(.55,1.05,1.08,.85,.10))
    for i,(a,t) in enumerate(((.86,1.10),(1.12,1.42),(1.36,1.74))): clump(P,H,[o(q+.10+.10*i,.32+.10*i,.020),o(a*.9,t*.66,.026),o(a,t*.88,.022),o(a+.08,t+.03,.010)],.062*k,.024*k,idx=i+1)
    for j in range(13):
        a=1.45+(2*np.pi-2.9)*j/12; e=float(hl_boy(a)); clump(P,H,[o(a,.36,.020),o(a+.05,.62*e,.026),o(a+.03,.84*e,.020),o(a,e*1.04,.006)],.074*k,.024*k,idx=j,prof=(.6,1.05,1.05,.85,.10))
    for sg in(1,-1): clump(P,H,[o(sg*1.22,1.10,.020),o(sg*1.32,1.45,.016),o(sg*1.35,1.80,.009)],.034*k,.014*k,idx=1)
    shine(P,H,.62,amt=.9); return P
def h_tail_b(H):
    P=part(); o=O(H); k=H.k; shell(P,H,hl_boy,off=.018); c0=o(np.pi,1.92,.024)
    for j in range(15): a=.95+(2*np.pi-1.9)*j/14; clump(P,H,[o(a*.6+np.pi*.4 if False else a,.34,.020),o(a+(np.pi-a)*.12,.90,.027),o(a+(np.pi-a)*.42,1.46,.024),c0+nz(o(a,1.8,0)-c0)*.008],.072*k,.026*k,idx=j,prof=(.6,1.,1.02,.8,.4))
    i0=len(P['V']); d=nz(c0-H.c); d=nz(d*np.array((1,1,.2))); tube(P,[c0-d*.004,c0+d*.006,c0+d*.016],[.017,.020,.016],'TieDark',[one('Head')]*3,n=8); W=wneck(c0[2]-.05,c0[2]-.16)
    for j in range(5): a=2*np.pi*j/5; x,y=np.cos(a)*.012,np.sin(a)*.012; clump(P,H,[c0+d*.008,c0+d*.034+np.array((x,y,-.008)),c0+d*.044+np.array((x*1.6,y*1.3,-.055)),c0+d*.030+np.array((x*1.2+.004,y,-.105-.012*(j%3)))],.044*k,.026*k,W=W,idx=j,k=9)
    for i,(a,t,w) in enumerate(((-.75,1.34,.050),(-.50,1.16,.050),(.42,1.12,.050),(.74,1.36,.050))): sg=np.sign(a); clump(P,H,[o(sg*.04-.10,.34+.04*(i%2),.022),o(a*.45-.05,.58,.040),o(a*.85,.86,.040),o(a*1.12,t*.92,.028),o(a*1.22,t+.16,.020)],w*k,.024*k,idx=i,prof=(.55,1.05,1.,.75,.06))
    for sg in(1,-1): clump(P,H,[o(sg*1.08,.95,.024),o(sg*1.22,1.38,.025),o(sg*1.24,1.80,.022),fall(H,sg*1.16,.20,-.02)],.030*k,.016*k,idx=2,prof=(.6,1.,.95,.7,.07))
    shine(P,H,.72); return P
def h_buzz(H):
    P=part(); hl=lambda p:float(hl_boy(p))*1.0+.012*np.sin(p*9); shell(P,H,hl,off=.0125,rows=11,cols=44,ridge=.0006); rng=np.random.default_rng(6)
    o=O(H); k=H.k; i=0
    for t,m in((.16,5),(.40,10),(.64,14),(.86,16)):   # короткие «иголочки» спереди и сверху
        for j in range(m):
            a=2*np.pi*(j+.5*(i%2))/m; a=(a+np.pi)%(2*np.pi)-np.pi; i+=1
            if t>float(hl_boy(a))*.97: continue
            clump(P,H,[o(a,t,.008),o(a,t+.05,.017),o(a+rng.uniform(-.04,.04),t+.15,.0195)],.032*k,.012*k,idx=i,k=5,n=5,prof=(.8,1.,.9,.6,.10))
    shine(P,H,.6,amt=.4); return P
GIRL=dict(braid=h_braid,long=h_long,bob=h_bob,ponytail=h_ponytail,bun=h_bun,curly=h_curly); BOY=dict(short=h_short,messy=h_messy,curly_b=h_curly_b,side=h_side,tail_b=h_tail_b,buzz=h_buzz)
def hatkey(P,H,band):
    """форма «под шляпой»: всё выше ободка прижато к голове, хвост и пучок спущены на затылок"""
    V=np.array(P['V']); K=V.copy()
    for i0,i1,d in P.pop('low',[]): K[i0:i1]+=d
    for i,p in enumerate(K):
        h=band.above(p); a=float(smf(-.030,.010,h))
        if a>0:
            d=p-H.c; r=np.linalg.norm(d); d=d/max(r,1e-6); s=H.S.ray(H.c+d*H.H*1.6,-d)[0]; t=s+d*.004; 
            if np.linalg.norm(t-H.c)<r: K[i]=p*(1-a)+t*a
        elif h>-.075:  # пышность у самой шляпы чуть меньше
            pass
    P['keys']={'hat':K}
