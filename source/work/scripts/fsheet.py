import sys,glob
from PIL import Image
# fsheet.py out.jpg cols w файлы...
o,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); fs=sys.argv[4:]
im=[Image.open(f) for f in fs]; h=int(w*im[0].height/im[0].width); W=Image.new('RGB',(c*w,-(-len(im)//c)*h))
for i,a in enumerate(im): W.paste(a.resize((w,h),Image.LANCZOS),(i%c*w,i//c*h))
W.save(o,quality=90)
