import os
from fontTools.ttLib import TTFont
from fontTools import merge
B=os.path.expanduser('~/dl/fonts/x'); O=os.path.expanduser('~/work/uiart/out/fonts'); os.makedirs(O,exist_ok=True)
for n,w,st,out in [('podkova',700,'normal','Podkova-Bold'),('podkova',800,'normal','Podkova-ExtraBold'),('alegreya',500,'normal','Alegreya-Medium'),('alegreya',700,'normal','Alegreya-Bold'),('alegreya',500,'italic','Alegreya-Italic'),('alegreya',900,'normal','Alegreya-Black'),('neucha',400,'normal','Neucha')]:
    fs=[]
    for s in ['cyrillic','latin']:
        f=TTFont(f'{B}/{n}/files/{n}-{s}-{w}-{st}.woff'); f.flavor=None
        for t in ['DSIG','GSUB'] : 
            if t in f: del f[t]
        p=f'/tmp/{n}{s}{w}{st}.ttf'; f.save(p); fs.append(p)
    try:
        m=merge.Merger().merge(fs)
    except Exception as e:
        print(out,'merge err',repr(e)[:200]); 
        for p in fs:
            f=TTFont(p)
            if 'GPOS' in f: del f['GPOS']
            f.save(p)
        m=merge.Merger().merge(fs)
    m.save(f'{O}/{out}.ttf'); c=m.getBestCmap(); print(out,len(c),[ch for ch in 'Яё«»…№0,.!?:;+×%−→"—' if ord(ch) not in c], 'GPOS' in m)
