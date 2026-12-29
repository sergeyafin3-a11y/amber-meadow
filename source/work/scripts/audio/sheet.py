import sys; sys.path.insert(0,'/root/work/scripts/audio')
from check_util import *; import glob
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
ns_=sys.argv[2:] or sorted(os.path.basename(p)[:-4] for p in glob.glob(OUT+'/*.ogg') if 'mus_' not in p and 'amb_' not in p)
c=6 if len(ns_)>6 else 3; R=-(-len(ns_)//c); fig,ax=plt.subplots(R,c,figsize=(4.2*c,3.3*R),squeeze=False)
for a in ax.flat[len(ns_):]: a.axis('off')
for a,n in zip(ax.flat,ns_):
    amb=n.startswith('amb'); y=dec(f'{OUT}/{n}.ogg',1)[0]; N=2048 if amb else 512
    S=np.abs(np.fft.rfft(y))**2; f=np.fft.rfftfreq(y.size,1/SR); cen=(S*f).sum()/S.sum(); p=np.abs(y).max()
    print(f'{n:18s} {y.size/SR:5.2f}s pk {20*np.log10(p):6.1f}  max50ms {20*np.log10(max(y[i:i+2205].std() for i in range(0,max(1,y.size-2204),441))):6.1f}  centroid {cen:5.0f}  >5k {10*np.log10(S[f>5000].sum()/S.sum()):5.1f}dB  start {abs(y[:20]).max():.4f} end {abs(y[-20:]).max():.4f} dc {y.mean():.4f} {os.path.getsize(f"{OUT}/{n}.ogg")//1024}K')
    a.specgram(y+1e-7*np.random.randn(y.size),NFFT=N,Fs=SR,noverlap=N*3//4,vmin=-130 if amb else -110,vmax=-50 if amb else -35,cmap='magma'); a.set_ylim(0,8000); a.set_title(n,fontsize=10); b=a.twinx(); b.plot(np.arange(y.size)/SR,y/p,'c',lw=.4,alpha=.8); b.set_ylim(-1.1,6); b.set_yticks([])
plt.tight_layout(); plt.savefig(sys.argv[1],dpi=60)
