# тайлящийся серый шум «мазков», среднее 0.5
import numpy as np
from PIL import Image
r=np.random.default_rng(4); n=512; a=np.zeros((n,n)); f=np.fft.fftfreq(n)*n; X,Y=np.meshgrid(f,f)
def nz(ax,ay,rot=0):
    c,s=np.cos(rot),np.sin(rot); g=np.exp(-(((X*c+Y*s)/ax)**2+((Y*c-X*s)/ay)**2)); b=np.fft.ifft2(np.fft.fft2(r.standard_normal((n,n)))*g).real; return b/b.std()
def post(b,k=4): q=np.floor(b*k)/k; t=(b*k)%1; t=np.clip((t-.35)/.3,0,1); return q+t*t*(3-2*t)/k   # мягкие ступени, как у гуаши
a=1.0*post(nz(5,5),2)+.7*post(nz(9,20,.5),2.5)+.5*post(nz(22,9,.3),2.5)+.25*nz(60,60)
a=(a-a.mean())/a.std(); a=np.clip(.5+a*.13,0,1); Image.fromarray((a*255).round().astype('uint8')).save('/root/work/arttest/brush.png')
