from hats import *
import hats
from wear import daisy
class _C:
    def __init__(s,P): s.P=P
def visor(P,B,mat,l=.052,a1=1.02,z=.004,drop=.016):
    A=np.linspace(-a1,a1,15); f=lambda a:np.cos(a/a1*np.pi/2)**.75
    for o,sg in((0,1),(-.007,-1)): loft(P,[[B.at(a,1.0,z+o-drop*u*f(a),l*u*f(a)-.004*(u==0)) for a in A] for u in(0,.35,.7,1.)],mat,lambda p:one('Head'),closed=False,outward=B.n*sg)
    tube(P,[B.at(a,1.0,z-.0035-drop*f(a),l*f(a)) for a in A],.0042,mat,[one('Head')]*15,n=5)
def kerchief(H):
    P=part(); B=Band(H,off=.015); W=one('Head')
    rev(P,B,[(1.,-.012),(1.,-.006),(.995,.014),(.965,.036),(.89,.058),(.76,.078),(.56,.094),(.28,.103)],'Kerchief',fn=lambda a,i,r:B.n*(-.078*max(0,-np.cos(a))**1.3*(i<2)))
    A=np.linspace(-np.pi,np.pi,28,endpoint=False); tube(P,[B.at(a,1.,-.008-.078*max(0,-np.cos(a))**1.3,.001) for a in A],.0062,'KerchiefTrim',[W]*28,n=6,closed=True,flat=1.3)
    k=B.at(np.pi,1.,-.080,.012); sphere(P,k,.0145,'Kerchief',W,n=8,m=5)
    for g in(1,-1): lock(P,[k,k+np.array((g*.022,.014,-.022)),k+np.array((g*.040,.020,-.062))],[.014,.034,.010],[.009,.008,.004],[(1,0,g*.5)]*3,'Kerchief',[W]*3,n=6)
    return P
def wreath(H):
    P=part(); B=Band(H,off=.016); W=one('Head'); C=_C(P); n=30; A=np.linspace(-np.pi,np.pi,n,endpoint=False)
    tube(P,[B.at(a,1.,.012+.003*np.sin(a*7),.001) for a in A],.0085*(1+.15*np.sin(np.arange(n)*2.1)),'WreathLeaf',[W]*n,n=6,closed=True)
    rng=np.random.default_rng(4); M=['Petal','WreathA','WreathB','Petal','WreathA']
    for i in range(26):
        a=-np.pi+2*np.pi*i/26+.05; r,d=B.pt(a); t=nz(np.cross(B.n,d)); q=B.at(a,1.,.012,.004); g=1 if i%2 else -1
        lock(P,[q,q+t*.014+d*.010+B.n*g*.012,q+t*.030+d*.012+B.n*g*.020],[.004,.014,.003],[.004,.005,.002],[nz(np.cross(d,t))]*3,'WreathLeaf',[W]*3,n=4)
    for i in range(17):
        a=-np.pi+2*np.pi*i/17; r,d=B.pt(a); up=[.010,.022,.004][i%3]; q=B.at(a,1.,up,.012); daisy(C,q,nz(d+B.n*(.35+rng.uniform(-.2,.3))),[.0225,.018,.020][i%3]*(1.15 if abs(a)<1.3 else 1),W,n_=6 if i%5 else 8,mat=M[i%5],eye='WreathEye')
    return P
def newsboy(H):
    P=part(); B=Band(H,off=.014); W=one('Head'); n=32
    rev(P,B,[(1.,-.004),(1.,.012),(1.09,.030),(1.14,.052),(1.08,.080),(.84,.102),(.50,.114),(.16,.118)],'NewsCap',n=n,fn=lambda a,i,r:B.bk*(-.010*(2<=i<=5))+B.n*(.004*np.cos(a*8)*(2<=i<=6)))
    visor(P,B,'NewsCap'); ringt(P,B,.004,.0050,'NewsCapDark',ex=.002,flat=1.9)
    for q in range(4):
        a=q*np.pi/4; pts=[]
        for s in np.linspace(-1,1,13): aa=a if s>0 else a+np.pi; pts.append(B.at(aa,abs(s)*1.115+.01,.121-.060*abs(s)**2.6,.001)-B.bk*.009)
        tube(P,pts,.0020,'NewsCapDark',[W]*13,n=4)
    sphere(P,B.o+B.n*.120-B.bk*.009,.0105,'NewsCapDark',W,n=8,m=5,sq=(1,1,.6)); return P
def beret(H):
    P=part(); B=Band(H,off=.012); W=one('Head'); side=np.array((1.,0,0)); sh=lambda i:[0,0,.35,.8,1,1,1,1][i]
    rev(P,B,[(1.,-.004),(1.,.012),(1.14,.026),(1.24,.046),(1.18,.072),(.86,.092),(.46,.101),(.12,.103)],'Beret',n=32,fn=lambda a,i,r:side*.030*sh(i)+B.bk*.012*sh(i)-B.n*(.022*sh(i)*max(0,np.sin(a))))
    ringt(P,B,.004,.0062,'BeretDark',ex=.001,flat=1.8); t=B.o+B.n*.100+side*.030+B.bk*.012; tube(P,[t,t+B.n*.012,t+B.n*.022+side*.006],[.0045,.0036,.0030],'BeretDark',[W]*3,n=5); return P
def sunhat(H):
    P=part(); B=Band(H); C=_C(P); W=one('Head'); w=lambda a:.128+.012*np.cos(a*2+.4); h=lambda a,u:(-.030*u**1.4+.014*u*np.sin(a*3+.6)+.010*u*abs(np.sin(a)))
    brim(P,B,'Sun',w,h,n=40,m=5); rev(P,B,[(1.,-.003),(1.,.030),(.98,.064),(.92,.092),(.74,.110),(.45,.117),(.2,.118)],'Sun')
    rev(P,B,[(1.,.003,.0),(1.,.005,.005),(1.,.034,.005),(1.,.036,.0)],'SunBand',cap=False)
    A=np.linspace(-np.pi,np.pi,40,endpoint=False); tube(P,[B.at(a,1,h(a,1)-.002,w(a)) for a in A],.0042,'SunBand',[W]*40,n=5,closed=True)
    for a,u,r,m in((1.15,.022,.027,'Petal'),(1.48,.014,.020,'WreathA'),(.86,.014,.020,'WreathB')): rr,d=B.pt(a); daisy(C,B.at(a,1.,u,.012),nz(d+B.n*.25),r,W,n_=7,mat=m,eye='WreathEye')
    q=B.at(np.pi,1.,.018,.010); rr,d=B.pt(np.pi); t=np.cross(B.n,d)
    for g in(1,-1): lock(P,[q,q+t*g*.030+d*.010+B.n*.014,q+t*g*.050+d*.006,q],[.010,.028,.022,.010],[.007]*4,[B.n]*4,'SunBand',[W]*4,n=6); lock(P,[q,q+t*g*.014+d*.045-B.n*.012,q+t*g*.026+d*.105-B.n*.045],[.012,.024,.018],[.005]*3,[t]*3,'SunBand',[W]*3,n=5)
    return P
COLH=dict(Kerchief='#c9472f',KerchiefTrim='#f6e7c6',WreathLeaf='#6f8f45',WreathA='#e58a9c',WreathB='#7d9bd1',WreathEye='#e8b030',NewsCap='#8a7a62',NewsCapDark='#5f5242',Beret='#a8434f',BeretDark='#7a2c38',Sun='#f1dfae',SunBand='#6f9fb0')
def make2(H): return {'Hat_'+k:f(H) for k,f in dict(kerchief=kerchief,wreath=wreath,newsboy=newsboy,beret=beret,sun=sunhat).items()}
