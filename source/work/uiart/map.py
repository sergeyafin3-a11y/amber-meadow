import os,sys
from paint import *
from icons import _shoe
OX,OY=138,132; W,H=292,246; K=4
c=Cv(W*K,H*K,unit=K,seed=77,wob=.7); R=np.random.default_rng(5)
P=lambda p:[(x+OX,y+OY) for x,y in p]
full=[(-5,-5),(W+5,-5),(W+5,H+5),(-5,H+5)]
c(full,'e6cc8f',ink=0,sh=0,hi=0,wash=1.3,strokes=-6,sa=.07)
def blob(cx,cy,rx,ry,col,n=11,j=.18,**k): 
    a=np.linspace(0,2*np.pi,n,endpoint=False); q=1+R.uniform(-j,j,n); c(curve(P([(cx+rx*q[i]*np.cos(a[i]),cy+ry*q[i]*np.sin(a[i])) for i in range(n)])),col,ink=k.pop('ink',0),sh=k.pop('sh',.0),hi=0,wash=k.pop('wash',1.2),**k)
blob(-85,-66,42,36,'a9b36a',al=.85,strokes=80,sa=.2); blob(-66,20,30,24,'b7b36a',al=.7); blob(34,102,34,12,'e2b04a',al=.9,ink=.3)
blob(105,-70,58,40,'cfc07a',al=.7); blob(4,2,42,30,'dcb865',al=.9); blob(103,13,34,24,'dcb878',al=.8)
for i in range(26): blob(R.uniform(-130,140),R.uniform(-90,110),R.uniform(6,16),R.uniform(4,9),['c9b56e','dfb867','bfb36c'][i%3],al=.45)
# скалы на севере
for i,(x,h,w) in enumerate([(-128,26,20),(-104,34,22),(-80,27,20),(-56,36,24),(-30,30,18),(20,32,20),(42,38,24),(68,28,20),(92,36,24),(118,30,22),(140,34,20)]):
    b=-103; c(curve(P([(x-w,b),(x-w*.7,b-h*.62),(x-w*.35,b-h*.8),(x,b-h),(x+w*.4,b-h*.78),(x+w*.62,b-h*.55),(x+w,b)]),4),['b9654a','c67a55','a95a45'][i%3],r=16,strokes=84,sa=.35,sh=.8)
    for y in (.3,.5): c.line(P([(x-w*.7,b-h*y),(x,b-h*y-2),(x+w*.7,b-h*y+1)]),.7,'6a2f26',.5)
def tree(x,y,s,col): 
    c(stroke(P([(x,y+s*.9),(x,y)]),s*.28),'6b4427',ink=.35); c([ell(x+OX,y+OY-s*.3,s*.8,s*.8),ell(x+OX-s*.5,y+OY,s*.5,s*.5),ell(x+OX+s*.5,y+OY-s*.05,s*.55,s*.5)],col,r=s*.6,ink=.45)
# река
import re
riv=[(-170,62),(-120,58),(-90,66),(-40,80),(0,78),(30,74),(75,64),(120,72),(170,66)]
c(stroke(P(riv),13,cap=False),'8a9a78',ink=0,sh=0,al=.7); c(stroke(P(riv),10,cap=False),'6f9ab0',ink=.45,r=4,sh=.4)
for k in (-2,1.6): c.line(P([(x,y+k) for x,y in riv]),.5,'d9e8e6',.7)
roads=[[(0,-2),(0,23),(8,30),(28,33),(55,27),(82,14),(100,12),(116,9)],[(0,23),(-14,31),(-36,28),(-52,24),(-68,38),(-92,34),(-98,0),(-88,-40),(-85,-58)],[(100,12),(104,-14),(100,-36),(105,-46)],[(28,33),(29,60),(30,74),(31,90),(34,100)],[(-3,-20),(-3,-48),(-12,-72),(-5,-104)]]
for r in roads: c(stroke(P(r),3.6),'a9763f',ink=0,sh=0,al=.75)
for r in roads: c(stroke(P(r),2.5),'f0d8a0',ink=0,sh=0)
c([(OX+27,OY+66),(OX+33,OY+66),(OX+33,OY+82),(OX+27,OY+82)],'9a6638',ink=.5,strokes=0,sa=.4)
# ипподром
c(ell(105+OX,-70+OY,44.5,28.5,n=90),'c98a4a',ink=.5,r=4,sh=.2); c(ell(105+OX,-70+OY,35.5,19.5,n=90),'b9b86c',ink=.4,r=4); c(ell(105+OX,-70+OY,40,24,n=90)+[],'c98a4a',ink=0,al=0)
def house(x,y,w,h,wall,roof): 
    x+=OX;y+=OY; c([(x-w/2,y-h*.4),(x+w/2,y-h*.4),(x+w/2,y+h*.5),(x-w/2,y+h*.5)],wall,r=3,ink=.45,sh=.3); c([(x-w*.62,y-h*.3),(x-w*.3,y-h),(x+w*.3,y-h),(x+w*.62,y-h*.3)],roof,r=3,ink=.45,strokes=0,sa=.2); c([(x-w*.1,y+h*.05),(x+w*.12,y+h*.05),(x+w*.12,y+h*.5),(x-w*.1,y+h*.5)],'4a2a1e',ink=.3,sh=0)
for x,y,s,cc in [(-20,-28,7,'7f8f4a'),(22,-30,6,'8f8f44'),(46,-20,7,'b98a3a'),(-34,-6,6,'8a9a50')]: tree(x,y,s,cc)
house(-16,-13,13,12,'e6d2a8','56718a'); house(9,-17,17,15,'b0432f','5f6f80')
f=[(15,-6),(41,-6),(41,13),(15,13),(15,-6)]; c(stroke(P(f),1.3,smooth=False),'8a5a34',ink=.25,r=1)
for x in range(15,42,4):
    for y in (-6,13): c([(x+OX-.7,y+OY-2.4),(x+OX+.7,y+OY-2.4),(x+OX+.7,y+OY+1.4),(x+OX-.7,y+OY+1.4)],'8a5a34',ink=.25,sh=0)
for i in range(4): c(stroke(P([(-17,8+i*3),(-4,8+i*3)]),1.9),'7a4f30',ink=.3); c(stroke(P([(-16.5,7.4+i*3),(-4.5,7.4+i*3)]),.7),'7f9a4a',ink=0)
for i in range(12): tree(-80+(i%4)*9,7+(i//4)*9,4.6,['7f8f4a','8a9a50'][i%2]); 
for i in range(12): 
    for k in range(3): c(ell(-80+(i%4)*9+OX+[-2,1.5,.5][k],7+(i//4)*9+OY+[-1,-2.6,.8][k],.75,.75),'c4402f',ink=.2,sh=0)
house(90,-2,12,11,'ead6ac','b5533c'); house(117,0,14,11,'c9a874','6b4a34'); house(83,26,10,9,'dfc79a','56718a'); house(104,30,10,9,'ead6ac','a9713d'); house(125,24,10,9,'dfc79a','8f3f2c')
for i in range(18): a=R.uniform(0,6.28); q=np.sqrt(R.uniform(0,1)); x,y=34+27*q*np.cos(a),103+7*q*np.sin(a); c(stroke(P([(x,y),(x,y+3)]),.8),'6f8a4f',ink=0); c(ell(x+OX,y+OY,1.9,1.9),'f0bb3c',ink=.35,sh=0); c(ell(x+OX,y+OY,.7,.7),'6e4224',ink=0,sh=0)
def horse(x,y,s,col,f=1): 
    X=lambda p:[(x+OX+a*s*f,y+OY+b*s) for a,b in p]; c([X(curve([(-5,-3),(0,-3.6),(4,-3.4),(7,-8),(8.6,-8.4),(11,-5.6),(10,-4.8),(8,-5),(6,0),(4,1),(-4,1),(-6,0)])),X([(-5,0),(-3.4,0),(-3.8,5.5),(-5,5.5)]),X([(3,0),(4.8,0),(4.4,5.5),(3.2,5.5)]),X(stroke([(-5,-2.4),(-7.4,0),(-7,4)],[1,1.4,.5]))],col,ink=.32,r=2)
horse(-96,-72,1.25,'7e8796'); horse(-74,-62,1.2,'c98f42',-1); horse(-84,-82,1.1,'3a3236')
for i in range(70):
    x,y=[(R.uniform(-136,-108),R.uniform(-60,115)),(R.uniform(-130,140),R.uniform(88,112)),(R.uniform(40,72),R.uniform(-90,-20)),(R.uniform(-60,-20),R.uniform(-90,-30)),(R.uniform(132,141),R.uniform(-30,110))][i%5]
    if abs(x-34)<32 and y>84 or min(np.hypot(x-a,y-b) for r in roads for a,b in curve(r,8,False))<6: continue
    tree(x,y,R.uniform(4.2,7),['7f8f4a','8f8f44','b9883a','a8703a','6f8550'][i%5])
# компас
cx,cy=OX-112,OY+92; c(ell(cx,cy,12,12),'f3e3bd',ink=.4,sh=.1,al=.9)
for i in range(8):
    a=i*np.pi/4; L=14.5 if i%2==0 else 8; c([(cx+L*np.sin(a),cy-L*np.cos(a)),(cx+2.6*np.sin(a+.8),cy-2.6*np.cos(a+.8)),(cx,cy),(cx+2.6*np.sin(a-.8),cy-2.6*np.cos(a-.8))],'b5342a' if i==0 else '6b4a34',ink=.3,sh=.1)
# рваный край листа и сгибы
yy,xx=c.yy,c.xx; h,w=yy.shape
for f in (w/3,2*w/3): q=np.abs(xx-f+(c.big-.5)*4); c.c*=(1-.16*np.exp(-(q/3)**2)+.05*np.exp(-((xx-f-6)/5)**2))[...,None]
q=np.abs(yy-h/2+(c.big-.5)*4); c.c*=(1-.16*np.exp(-(q/3)**2))[...,None]
d=np.minimum(np.minimum(xx,w-xx),np.minimum(yy,h-yy))-14+(c.big-.5)*26+(c.mid-.5)*14+(c.fine-.5)*5
c.c+= (hexc('9a6636')-c.c)*(np.exp(-np.maximum(d,0)/26)*.5)[...,None]; rim=sm(9,6,d+ (c.mid-.5)*8); c.c+=(hexc('fbf2dc')-c.c)*(rim*.9)[...,None]; c.a[:]=sm(-1,1,d); c.c*=c.a[...,None]
c.shadow(.45,(.6,1.4),1.3); im=c.img(); im.save(os.path.expanduser('~/work/uiart/out/kit/map.png'),optimize=True); print(im.size,os.path.getsize(os.path.expanduser('~/work/uiart/out/kit/map.png')))
