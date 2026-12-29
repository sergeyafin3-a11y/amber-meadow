"""independent check: does the energy in the rendered ogg sit on the written chord/melody pitches?"""
import music, numpy as np
from check_util import dec
z=np.zeros(10); music.pluck=lambda *a,**k:z; music.piano=lambda *a,**k:np.zeros((2,10)); music.bowed=music.piano; music.lead=lambda *a,**k:z
for nm in ('title','morning','day','evening','race'):
    s=getattr(music,nm)()[0]; x=dec(f'{music.OUT}/mus_{nm}.ogg').mean(0); bad=[]; r=[]
    for b,d,c in s.ch:
        i,j=int(s.t(b)*44100)+2000,int((s.t(b+d) if b+d<s.N else s.dur)*44100); y=x[i:j]*np.hanning(j-i); n=1<<18
        S=np.abs(np.fft.rfft(y,n))**2; f=np.fft.rfftfreq(n,1/44100); w=(f>80)&(f<1400); m=69+12*np.log2(f[w]/440); pc=np.round(m).astype(int)%12; off=np.abs(m-np.round(m))
        E=np.bincount(pc,S[w],12); E/=E.sum(); ok={p%12 for q,e,p,_ in s.log if (q%s.N)<b+d and (q%s.N)+e>b}|{p%12 for q,e,p,_ in s.log if q+e>s.N and b<q+e-s.N}
        chord={(s.key+k)%12 for k in music.CH[c][1]}; r.append((sum(E[list(ok)]),sum(E[list(chord)]))) 
        if r[-1][0]<.93 or r[-1][1]<.6: bad.append((b/s.bpb,c,round(r[-1][0],2),round(r[-1][1],2)))
    r=np.array(r); print(nm,'energy on written notes',r[:,0].mean().round(3),'on chord tones',r[:,1].mean().round(3),bad[:8])
