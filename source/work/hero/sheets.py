import json,sys
G=['braid','long','bob','ponytail','bun','curly']; B=['short','messy','curly_b','side','tail_b','buzz']; W=['overalls','plaid','dress','rider','tree','winter']; T=['straw','cowboy','helmet','star','santa']
def row(out,items,gap,f,t,fov,**k): return json.dumps(dict(out=out,gap=gap,ground=k.pop('ground',False),items=items,fov=fov,**{'from':f,'to':t},**k))
S={}
for sx,H in(('girl',G),('boy',B)):
    s=sx[0]; hc=[3,1,4,2,5,0]
    S['h'+s]=[row('/tmp/h%s1.png'%s,[{"me":{"sex":sx,"hair":h,"hair_color":hc[i]},"yaw":18} for i,h in enumerate(H)],.46,[0,1.6,4.2],[0,1.44,0],11.5),row('/tmp/h%s2.png'%s,[{"me":{"sex":sx,"hair":h,"hair_color":hc[i]},"yaw":145} for i,h in enumerate(H)],.46,[0,1.6,4.2],[0,1.38,0],13)]
    S['w'+s]=[row('/tmp/w%s1.png'%s,[{"me":{"sex":sx,"hair":H[i],"hair_color":hc[i],"body":w},"yaw":18} for i,w in enumerate(W)],.80,[0,1.3,7],[0,.82,0],15),row('/tmp/w%s2.png'%s,[{"me":{"sex":sx,"hair":H[(i+3)%6],"hair_color":hc[i],"body":w},"yaw":155} for i,w in enumerate(W)],.80,[0,1.3,7],[0,.82,0],15)]
    S['t'+s]=[row('/tmp/t%s1.png'%s,[{"me":{"sex":sx,"hair":H[i],"hair_color":hc[i],"hat":"hat_"+w},"yaw":18} for i,w in enumerate(T)],.52,[0,1.75,4.2],[0,1.50,0],12.5),row('/tmp/t%s2.png'%s,[{"me":{"sex":sx,"hair":H[5-i],"hair_color":hc[i],"hat":"hat_"+w},"yaw":[-50,130,-60,150,120][i]} for i,w in enumerate(T)],.52,[0,1.9,4.2],[0,1.46,0],12.5)]
    F=['face','jaw','cheeks','nose','nose_up','eyes','eyes_tilt','mouth','brows']
    fr=lambda ks:[{"me":{"sex":sx,"face":{k:v},"hair":H[3] if sx=='girl' else H[0]},"yaw":10} for k in ks for v in(-1,1)]
    S['f'+s]=[row('/tmp/f%s%d.png'%(s,n+1),fr(F[a:b]),.36,[0,1.5,4.2],[0,1.47,0],11) for n,(a,b) in enumerate(((0,3),(3,6),(6,9)))]
    S['s'+s]=[row('/tmp/s%s1.png'%s,[{"me":{"sex":sx,"skin":i,"eyes":i,"hair_color":[5,4,2,1,0,0][i],"hair":H[i]},"yaw":-12} for i in range(6)],.42,[0,1.5,4.2],[0,1.46,0],10)]
open(sys.argv[1],'w').write('\n'.join(sum((S[k] for k in sys.argv[2:]),[])))
