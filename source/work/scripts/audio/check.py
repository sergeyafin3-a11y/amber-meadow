import sys; sys.path.insert(0,'/root/work/scripts/audio')
from synth import *; import re
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
def dec(p,ch=2):
    r=subprocess.run(['ffmpeg','-loglevel','error','-i',p,'-f','f32le','-ac',str(ch),'-ar','44100','-'],capture_output=True).stdout
    return np.frombuffer(r,'<f4').reshape(-1,ch).T.astype(float)
B=[(30,120),(120,250),(250,500),(500,1000),(1000,2000),(2000,4000),(4000,8000),(8000,16000)]
names=sys.argv[1:]; fig,ax=plt.subplots(len(names),1,figsize=(22,5.2*len(names)),squeeze=False)
for a,nm in zip(ax[:,0],names):
    p=f'{OUT}/{nm}.ogg'; x=dec(p); w=np.load(f'{WAV}/{nm}.npy')
    e=subprocess.run(['ffmpeg','-hide_banner','-nostats','-i',p,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr.split('Summary')[-1]
    I=re.search(r'I:\s+(\S+)',e)[1]; lra=re.search(r'LRA:\s+(\S+)',e)[1]; tp=re.search(r'Peak:\s+(\S+)',e)[1]
    m=x.mean(0); S=np.abs(np.fft.rfft(m))**2; f=np.fft.rfftfreq(m.size,1/SR); T=S.sum()
    bal=[round(10*np.log10(S[(f>=l)&(f<h)].sum()/T),1) for l,h in B]
    y=np.c_[x[:,-4096:],x[:,:4096]]; d=np.abs(np.diff(y)).max(0); hp=filt(y,'high',6000,4); j=np.abs(hp).max(0)
    print(nm,'len',x.shape[1],'src',w.shape[1],round(x.shape[1]/SR,2),'s I',I,'LRA',lra,'TP',tp,'size',os.path.getsize(p)//1024,'K')
    print('   bands',bal,'corr LR',round(np.corrcoef(x)[0,1],2)); print('   seam jump',round(d[4095],4),'max nearby',round(d[2000:6000].max(),4),'| hf@seam',round(j[4080:4112].max(),5),'hf elsewhere',round(np.r_[j[1000:3900],j[4300:7000]].max(),5),'src hf@seam',round(np.abs(filt(np.c_[w[:,-4096:],w[:,:4096]],'high',6000,4))[:,4080:4112].max(),5),'rms last/first .5s',round(20*np.log10(x[:,-22050:].std()/x[:,:22050].std()),1))
    a.specgram(m+1e-7*np.random.randn(m.size),NFFT=4096,Fs=SR,noverlap=2048,vmin=-125,vmax=-35,cmap='magma'); a.set_ylim(40,10000); a.set_yscale('symlog',linthresh=400); a.set_yticks([100,200,400,1000,2000,4000,8000],['100','200','400','1k','2k','4k','8k']); a.set_title(f'{nm} {I} LUFS')
    b=a.twinx(); h=SR//2; r=np.array([20*np.log10(m[i:i+h].std()+1e-6) for i in range(0,m.size-h,h)]); b.plot(np.arange(r.size)*.5,r,'c',lw=1); b.set_ylim(-70,-5)
plt.tight_layout(); plt.savefig(os.path.expanduser('~/work/out/audio/check.png'),dpi=55)
