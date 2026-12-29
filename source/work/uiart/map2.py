import os,sys
from paint import *
from icons import _shoe
OX,OY=414,110; W,H=292,246; K=4
c=Cv(W*K,H*K,unit=K,seed=91,wob=.7); R=np.random.default_rng(8)
P=lambda p:[(x+OX,y+OY) for x,y in p]
full=[(-5,-5),(W+5,-5),(W+5,H+5),(-5,H+5)]
c(full,'e6cc8f',ink=0,sh=0,hi=0,wash=1.3,strokes=-6,sa=.07)
def blob(cx,cy,rx,ry,col,n=11,j=.18,**k): 
    a=np.linspace(0,2*np.pi,n,endpoint=False); q=1+R.uniform(-j,j,n); c(curve(P([(cx+rx*q[i]*np.cos(a[i]),cy+ry*q[i]*np.sin(a[i])) for i in range(n)])),col,ink=k.pop('ink',0),sh=k.pop('sh',.0),hi=0,wash=k.pop('wash',1.2),**k)

blob(-300,-20,70,34,'dcb865',al=.8); blob(-322,-62,26,16,'a9b36a',al=.9,strokes=80,sa=.2); blob(-345,60,30,34,'b7b36a',al=.7); blob(-285,100,52,12,'bfb36c',al=.7); blob(-190,46,40,16,'cfc07a',al=.7)
for i in range(26): blob(R.uniform(-405,-130),R.uniform(-100,125),R.uniform(6,16),R.uniform(4,9),['c9b56e','dfb867','bfb36c'][i%3],al=.4)
for i,(x,h,w) in enumerate([(-400,26,20),(-374,32,22),(-348,26,20),(-322,34,24),(-296,28,20),(-270,34,22),(-244,28,20),(-218,32,22),(-190,26,20),(-160,30,22),(-134,26,18)]):
    b=-84+max(0,(x+262)*.42)+max(0,(-352-x)*.35); c(curve(P([(x-w,b),(x-w*.7,b-h*.62),(x-w*.35,b-h*.8),(x,b-h),(x+w*.4,b-h*.78),(x+w*.62,b-h*.55),(x+w,b)]),4),['8f9a78','a0a27a','7f8f70'][i%3],r=16,strokes=84,sa=.3,sh=.8)
def tree(x,y,s,col): 
    c(stroke(P([(x,y+s*.9),(x,y)]),s*.28),'6b4427',ink=.35); c([ell(x+OX,y+OY-s*.3,s*.8,s*.8),ell(x+OX-s*.5,y+OY,s*.5,s*.5),ell(x+OX+s*.5,y+OY-s*.05,s*.55,s*.5)],col,r=s*.6,ink=.45)

riv=[(-292,55),(-272,54),(-258,57),(-240,60),(-222,62),(-196,65),(-170,62),(-145,60),(-115,60)]
c(stroke(P(riv),13,cap=False),'8a9a78',ink=0,sh=0,al=.7); c(stroke(P(riv),10,cap=False),'6f9ab0',ink=.45,r=4,sh=.4)
def lake(rx,ry,col,**k):
    a=np.linspace(0,2*np.pi,15,endpoint=False); q=1+np.array([0,.05,-.03,.04,.06,-.04,.02,.05,-.05,.03,.05,-.02,.04,-.04,.02]); c(curve(P([(-300+rx*q[i]*np.cos(a[i]),52+ry*q[i]*np.sin(a[i])) for i in range(15)])),col,**k)
lake(36,29,'8a9a78',ink=0,sh=0,al=.7); lake(34,27,'6f9ab0',ink=.5,r=6,sh=.5)
for x,y,l in [(-318,40,9),(-286,42,8),(-292,66,11),(-322,62,8),(-280,56,7),(-306,70,8)]: c.line(P([(x-l,y),(x,y-1),(x+l,y)]),.55,'d9e8e6',.7)
c(ell(-309+OX,51+OY,8.5,6.6),'c9b56e',ink=.4,sh=.2); tree(-310,49,5,'8a9a50')
roads=[[(-92,34),(-112,41),(-136,45),(-160,48),(-188,49),(-214,45),(-238,36),(-258,18),(-280,5),(-304,3),(-332,6),(-352,20),(-360,45),(-352,76),(-326,95),(-292,98),(-260,92),(-243,78),(-240,60),(-239,36)],[(-304,3),(-307,-20),(-318,-42),(-322,-56)],[(-291,4),(-291,24)]]
for r in roads: c(stroke(P(r),3.6),'a9763f',ink=0,sh=0,al=.75)
for r in roads: c(stroke(P(r),2.5),'f0d8a0',ink=0,sh=0)
for q in ([(-243,52),(-237,52),(-237,68),(-243,68)],[(-293,24),(-289,24),(-289,35),(-293,35)]): c([(OX+a,OY+b) for a,b in q],'9a6638',ink=.5,strokes=0,sa=.4)
b=P([(-284,34),(-276,34),(-278,38),(-282,38)]); c(b,'b5533c',ink=.45,r=1)
for x,y,q in [(-164,44,3),(-160,49,3.8),(-157,45,2.8)]: c(ell(x+OX,y+OY,q,q*.8),'a89a86',ink=.45,r=2,sh=.4)
def house(x,y,w,h,wall,roof): 
    x+=OX;y+=OY; c([(x-w/2,y-h*.4),(x+w/2,y-h*.4),(x+w/2,y+h*.5),(x-w/2,y+h*.5)],wall,r=3,ink=.45,sh=.3); c([(x-w*.62,y-h*.3),(x-w*.3,y-h),(x+w*.3,y-h),(x+w*.62,y-h*.3)],roof,r=3,ink=.45,strokes=0,sa=.2); c([(x-w*.1,y+h*.05),(x+w*.12,y+h*.05),(x+w*.12,y+h*.5),(x-w*.1,y+h*.5)],'4a2a1e',ink=.3,sh=0)

house(-268,-10,13,12,'ead6ac','b5533c'); house(-292,-14,12,11,'dfc79a','56718a'); house(-317,-11,12,11,'e6d2a8','7a8a4e'); house(-369,28,13,12,'c9a874','8f3f2c')
f=[(-352,-34),(-332,-34),(-332,-19),(-352,-19),(-352,-34)]; c(stroke(P(f),1.3,smooth=False),'8a5a34',ink=.25,r=1)
for x in range(-352,-331,5):
    for y in (-34,-19): c([(x+OX-.7,y+OY-2.4),(x+OX+.7,y+OY-2.4),(x+OX+.7,y+OY+1.4),(x+OX-.7,y+OY+1.4)],'8a5a34',ink=.25,sh=0)
for x,y,w in [(-347,-28,'f6ead2'),(-341,-24,'f6ead2'),(-337,-29,'c9b89a')]:
    c(curve([(OX+x-2.6,OY+y),(OX+x-1.4,OY+y-1.8),(OX+x+1.2,OY+y-1.8),(OX+x+2.4,OY+y),(OX+x+1.2,OY+y+1.5),(OX+x-1.6,OY+y+1.4)]),w,ink=.35); c(ell(OX+x+2.9,OY+y-1,1,.9),'5a3b2a',ink=.2,sh=0)
for i in range(3): c(stroke(P([(-259,-11+i*2.6),(-250,-11+i*2.6)]),1.7),'7a4f30',ink=.3); c(stroke(P([(-258.5,-11.5+i*2.6),(-250.5,-11.5+i*2.6)]),.7),'7f9a4a',ink=0)
def horse(x,y,s,col,f=1): 
    X=lambda p:[(x+OX+a*s*f,y+OY+b*s) for a,b in p]; c([X(curve([(-5,-3),(0,-3.6),(4,-3.4),(7,-8),(8.6,-8.4),(11,-5.6),(10,-4.8),(8,-5),(6,0),(4,1),(-4,1),(-6,0)])),X([(-5,0),(-3.4,0),(-3.8,5.5),(-5,5.5)]),X([(3,0),(4.8,0),(4.4,5.5),(3.2,5.5)]),X(stroke([(-5,-2.4),(-7.4,0),(-7,4)],[1,1.4,.5]))],col,ink=.32,r=2)

horse(-316,-66,1.2,'b9b6b2')
for i in range(26):
    x,y=R.uniform(-338,-304),R.uniform(-72,-50); c(ell(x+OX,y+OY,.8,.8),['f0bb3c','e9e4f0','d98a9a'][i%3],ink=0,sh=0)
for i in range(110):
    x,y=[(R.uniform(-405,-392),R.uniform(-60,120)),(R.uniform(-392,-160),R.uniform(114,126)),(R.uniform(-225,-140),R.uniform(74,112)),(R.uniform(-226,-140),R.uniform(-28,34)),(R.uniform(-384,-362),R.uniform(-50,14)),(R.uniform(-385,-366),R.uniform(52,90))][i%6]
    if min(np.hypot(x-a,y-b) for r in roads for a,b in curve(r,8,False))<6 or np.hypot((x+300)/38,(y-52)/31)<1 or np.hypot(x+369,y-28)<13: continue
    tree(x,y,R.uniform(4.2,7),['7f8f4a','8f8f44','b9883a','a8703a','6f8550'][i%5])
# компас
cx,cy=OX-392,OY+112; c(ell(cx,cy,12,12),'f3e3bd',ink=.4,sh=.1,al=.9)
for i in range(8):
    a=i*np.pi/4; L=14.5 if i%2==0 else 8; c([(cx+L*np.sin(a),cy-L*np.cos(a)),(cx+2.6*np.sin(a+.8),cy-2.6*np.cos(a+.8)),(cx,cy),(cx+2.6*np.sin(a-.8),cy-2.6*np.cos(a-.8))],'b5342a' if i==0 else '6b4a34',ink=.3,sh=.1)
# рваный край листа и сгибы
yy,xx=c.yy,c.xx; h,w=yy.shape
for f in (w/3,2*w/3): q=np.abs(xx-f+(c.big-.5)*4); c.c*=(1-.16*np.exp(-(q/3)**2)+.05*np.exp(-((xx-f-6)/5)**2))[...,None]
q=np.abs(yy-h/2+(c.big-.5)*4); c.c*=(1-.16*np.exp(-(q/3)**2))[...,None]
d=np.minimum(np.minimum(xx,w-xx),np.minimum(yy,h-yy))-14+(c.big-.5)*26+(c.mid-.5)*14+(c.fine-.5)*5
c.c+= (hexc('9a6636')-c.c)*(np.exp(-np.maximum(d,0)/26)*.5)[...,None]; rim=sm(9,6,d+ (c.mid-.5)*8); c.c+=(hexc('fbf2dc')-c.c)*(rim*.9)[...,None]; c.a[:]=sm(-1,1,d); c.c*=c.a[...,None]
c.shadow(.45,(.6,1.4),1.3); im=c.img(); im.save(os.path.expanduser('~/work/uiart/out/kit/map2.png'),optimize=True); print(im.size,os.path.getsize(os.path.expanduser('~/work/uiart/out/kit/map2.png')))
