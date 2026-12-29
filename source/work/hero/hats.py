from hairx import *
from human import KEEP
import rig as RG
TF,TB=.775,.600   # высота ободка спереди и сзади в долях головы
class Band:
    """ободок шляпы по форме головы, общая плоскость для всех шляп и для прижатия волос"""
    def __init__(s,H,off=.014):
        s.H=H; h=H.H; f=H.pt(0,TF)[0]; bk=np.array((0,H.world([[0,float(H.b(TB)),TB]])[0][1],H.zb+TB*h)); t=nz(bk-f); s.n=nz(np.array((0,-t[2],t[1]))); s.n=s.n if s.n[2]>0 else -s.n; s.o=(f+bk)/2; s.bk=nz(np.cross(s.n,(1.,0,0))); s.bk=s.bk if s.bk[1]>0 else -s.bk; s.off=off; s.cache={}
    def pt(s,phi):
        phi=round(float(phi),4)
        if phi not in s.cache:
            d=np.array((np.sin(phi),0,0))-s.bk*np.cos(phi); r=s.H.S.ray(s.o+d*.5,-d); s.cache[phi]=(np.linalg.norm(r[0]-s.o)+s.off)*1.0
        return s.cache[phi],np.array((np.sin(phi),0,0))-s.bk*np.cos(phi)
    def at(s,phi,sc,h,ex=0.,dy=0.): r,d=s.pt(phi); return s.o+d*(r*sc+ex)+s.n*h+s.bk*dy
    def above(s,p): return float(np.dot(p-s.o,s.n))
def rev(P,B,rows,mat,n=28,fn=None,cap=True,Wf=None,inner=0):
    A=np.linspace(-np.pi,np.pi,n,endpoint=False); G=[[B.at(a,*r)+(fn(a,i,r) if fn else 0) for a in A] for i,r in enumerate(rows)]; loft(P,G,mat,lambda p:one('Head'),cap=(False,cap),inner=inner); return G
def brim(P,B,mat,w,h,n=32,th=.004,m=4,h0=.0):
    """поля: w(a) ширина, h(a,u) подъём"""
    A=np.linspace(-np.pi,np.pi,n,endpoint=False); up=[[B.at(a,1,h0+h(a,u),w(a)*u-.004*(u==0)) for a in A] for u in np.linspace(0,1,m)]; lo=[[B.at(a,1,h0+h(a,max(u,0))-th,w(a)*u) for a in A] for u in np.linspace(1,-.10,m)]; loft(P,up+lo,mat,lambda p:one('Head'),outward=None,C=[np.array((0,.5,0,1))]*(n*m)+[np.array((0,.5,.55,1))]*(n*m)) if False else (loft(P,up,mat,lambda p:one('Head'),outward=B.n),loft(P,lo,mat,lambda p:one('Head'),outward=-B.n,C=[np.array((0,.5,.5,1))]*(n*m)))
def ringt(P,B,h,r,mat,n=28,sc=1.,ex=0.,flat=1.,rr=None): A=np.linspace(-np.pi,np.pi,n,endpoint=False); tube(P,[B.at(a,sc,h,ex) for a in A],r if rr is None else rr,mat,[one('Head')]*n,n=7,closed=True,flat=flat,side=[B.n]*n)
def straw(H):
    P=part(); B=Band(H); s2=lambda a:abs(np.sin(a)); w=lambda a:.088+.030*s2(a)**1.5+.012*(np.cos(a)<0)*abs(np.cos(a)); h=lambda a,u:(.030*s2(a)**2-.012*np.cos(a)*(np.cos(a)>0)-.014*(np.cos(a)<0)*abs(np.cos(a))+.006*np.sin(3*a+1))*u**1.5
    brim(P,B,'Straw',w,h); rev(P,B,[(1.,-.003),(1.,.030),(.985,.062),(.95,.086),(.84,.101),(.60,.107),(.30,.107)],'Straw')
    rev(P,B,[(1.,.004,.0),(1.,.005,.0045),(1.,.032,.0045),(1.,.033,.0)],'HatBand',cap=False)
    for k in(.052,.074): ringt(P,B,k,.0022,'StrawDark',ex=.0005 if k<.06 else -.004,sc=.99 if k<.06 else .972)
    ringt(P,B,0,.0036,'StrawDark',ex=0) if False else None
    A=np.linspace(-np.pi,np.pi,32,endpoint=False); tube(P,[B.at(a,1,h(a,1)-.002,w(a)) for a in A],.0040,'StrawDark',[one('Head')]*32,n=5,closed=True)
    # лента бантом сбоку
    q=B.at(1.95,1.,.018,.010); r,d=B.pt(1.95); t=np.cross(B.n,d)
    for g in(1,-1): lock(P,[q,q+t*g*.018+d*.010+B.n*.010,q+t*g*.034+d*.004+B.n*.002,q],[.008,.022,.020,.008],[.006]*4,[B.n]*4,'HatBand',[one('Head')]*4,n=6)
    lock(P,[q,q+t*.012+d*.012-B.n*.020+B.n*.012,q+t*.030+d*.030-B.n*.010],[.010,.018,.014],[.005]*3,[t]*3,'HatBand',[one('Head')]*3,n=6); return P
def cowboy(H):
    P=part(); B=Band(H); sn=lambda a:abs(np.sin(a)); w=lambda a:.090+.022*sn(a)**2; h=lambda a,u:(.078*sn(a)**2.6-.016*abs(np.cos(a))**1.5)*u**1.6
    brim(P,B,'Hat',w,h,m=5); pin=lambda a,i,r:-B.n*(.026*np.exp(-(np.sin(a)/.42)**2)*(r[0]<.75)+.010*np.exp(-(np.sin(a)/.5)**2)*(.75<=r[0]<.93)) - (np.array((np.sin(a),0,0))*.016*(np.cos(a)>.35)*(.5<r[0]<1)*(r[1]>.06))
    rev(P,B,[(1.,-.003),(1.,.032),(.97,.070),(.93,.100),(.80,.118),(.52,.120),(.25,.112)],'Hat',fn=pin)
    rev(P,B,[(1.,.004,.0),(1.,.005,.004),(1.,.026,.004),(1.,.027,.0)],'HatBandDark',cap=False)
    A=np.linspace(-np.pi,np.pi,32,endpoint=False); tube(P,[B.at(a,1,h(a,1)-.002,w(a)) for a in A],.0036,'HatBandDark',[one('Head')]*32,n=5,closed=True); q=B.at(1.2,1,.0155,.006); r,d=B.pt(1.2); sphere(P,q,.0095,'Brass',one('Head'),n=8,m=5); return P
def helmet(H):
    P=part(); B=Band(H,off=.017); rev(P,B,[(.97,-.030),(1.,-.028),(1.01,.0),(1.,.035),(.945,.068),(.82,.097),(.62,.117),(.34,.128)],'Velvet')
    # козырёк
    A=np.linspace(-1.12,1.12,15); f=lambda a:np.cos(a/1.12*np.pi/2)**.75
    for o,sg in((0,1),(-.006,-1)): loft(P,[[B.at(a,1.005,-.016+o-.010*u*f(a),.066*u*f(a)-.004*(u==0)) for a in A] for u in(0,.35,.7,1.)],'Velvet',lambda p:one('Head'),closed=False,outward=B.n*sg)
    tube(P,[B.at(a,1.005,-.019-.010*f(a),.066*f(a)) for a in A],.0036,'HelmetTrim',[one('Head')]*15,n=5); ringt(P,B,-.027,.0045,'HelmetTrim',ex=.002,flat=1.6)
    for q in(0,np.pi/2): tube(P,[B.at(q+(0 if s>0 else np.pi),abs(s)*.98+.02,.131-.10*abs(s)**2.6,.002) for s in np.linspace(-1,1,13)],.0022,'HelmetTrim',[one('Head')]*13,n=4) if False else None
    sphere(P,B.o+B.n*.133,.011,'HelmetTrim',one('Head'),n=8,m=5,sq=(1,1,.6))
    # ремешок под подбородком
    c=H.world([[0,-.02,-.035]])[0]; L=[]
    for x,y,z in((.425,.02,.52),(.415,.01,.36),(.372,-.03,.20),(.285,-.09,.07),(.14,-.15,-.012),(0,-.17,-.028)): L.append((x,y,z))
    L=L+[(-x,y,z) for x,y,z in L[-2::-1]]; pts=curve(H.world(L),19); tube(P,pts,.0045,'HelmetTrim',[one('Head')]*19,n=4,flat=1.8,side=[(0,1.,0)]*19); return P
def star(H):
    P=part(); top=H.out(np.pi,.10,.030); n=nz(np.array((0,-.10,1.))); c=top+n*.068; R,r=.072,.034; V=[c+np.array((0,-.024,0)),c+np.array((0,.024,0))]; 
    for i in range(10): a=np.pi*i/5; q=R if i%2==0 else r; V.append(c+np.array((np.sin(a)*q,0,np.cos(a)*q)))
    F=[]; 
    for i in range(10): a=2+i;b=2+(i+1)%10; F+=[(0,b,a),(1,a,b)]
    f=F[0]; V=np.array(V); 
    if np.dot(np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]]),V[list(f)].mean(0)-c)<0: F=[g[::-1] for g in F]
    # грани отдельными вершинами: звезда огранённая
    for g in F: add(P,[V[i] for i in g],[(0,1,2)],'Star',[one('Head')]*3,col(3))
    tube(P,[top-n*.010,top+n*.012,top+n*.024],[.020,.015,.011],'Brass_',[one('Head')]*3,n=8,side=[(1,0,0)]*3)
    B=Band(H,off=.022); A=np.linspace(-np.pi*.5,np.pi*.5,13); tube(P,[H.c+np.array((np.sin(a)*1,0,0))*0+H.out(np.pi/2 if a>0 else -np.pi/2,abs(a)*1.0,.026) for a in A],.0055,'BallRed',[one('Head')]*13,n=5,flat=1.6,side=[(0,1.,0)]*13); return P
def santa(H):
    P=part(); B=Band(H,off=.016); A=np.linspace(-np.pi,np.pi,24,endpoint=False); ctr=B.o; 
    ax=curve([ctr+B.n*.0,ctr+B.n*.075,ctr+B.n*.135+np.array((.022,.03,0)),ctr+B.n*.135+np.array((.085,.075,.005)),ctr+B.n*.085+np.array((.135,.100,0)),ctr+np.array((.165,.110,.015))],12); rr=[1.,1.,.97,.90,.80,.68,.56,.45,.35,.26,.18,.11]; G=[]
    x=np.array((1.,0,0)); y=B.bk; t0=B.n
    for i,(p,q) in enumerate(zip(ax,rr)):   # рамка без перекрута
        t=nz(ax[min(i+1,11)]-ax[max(i-1,0)]); t=nz(B.n*(1-min(1,i/3))+t*min(1,i/3)); M=RG.arc(t0,t); x=M@x; y=M@y; t0=t
        G.append([p+x*np.sin(a)*B.pt(a)[0]*q-y*np.cos(a)*B.pt(a)[0]*q for a in A])
    loft(P,G,'CoatRed',lambda p:one('Head'),cap=(False,True)); rng=np.random.default_rng(1); ringt(P,B,.006,.021,'Fluff',n=26,ex=.003,flat=1.25,rr=.0205*(1+.12*np.sin(np.arange(26)*2.4)+rng.uniform(-.05,.05,26))); 
    sphere(P,ax[-1],.033,'Fluff',one('Head'),n=11,m=8); return P
def make(H): return {'Hat_'+k:f(H) for k,f in dict(straw=straw,cowboy=cowboy,helmet=helmet).items()}
