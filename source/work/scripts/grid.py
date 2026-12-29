import sys; from PIL import Image
n=sys.argv[2:]; a=[Image.open('/root/work/wshot/%s.png'%k).convert('RGB').resize((960,540)) for k in n]
o=Image.new('RGB',(1920,540*((len(a)+1)//2)))
for i,x in enumerate(a): o.paste(x,(i%2*960,i//2*540))
o.save(sys.argv[1])
