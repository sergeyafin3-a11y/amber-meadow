from synth import *
def dec(p,ch=2):
    r=subprocess.run(['ffmpeg','-loglevel','error','-i',p,'-f','f32le','-ac',str(ch),'-ar','44100','-'],capture_output=True).stdout
    return np.frombuffer(r,'<f4').reshape(-1,ch).T.astype(float)
