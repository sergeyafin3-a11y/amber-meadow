# соседи с нормальными пальцами: у мужского пака кисть уже согнута, второй сгиб ломал её
import sys,types,os; sys.path.insert(0,'/root/work/scripts')
import bpy
s=open('/root/work/scripts/human.py').read(); K=os.environ.get('CURL','0.0')
s=s.replace("ang=0;M=np.eye(3)","am*=%s;ang=0;M=np.eye(3)"%K); m=types.ModuleType('human'); m.__file__='human.py'; sys.modules['human']=m; exec(compile(s,'human.py','exec'),m.__dict__)
import rig as R; w0=R.write_glb
sys.argv=['x']; q=open('/root/work/scripts/pexport.py').read().replace('/root/game/art/models/','/root/work/chars/art/models/')
who=os.environ['WHO'].split(',')
exec(compile(q.replace("for w in sys.argv[1:]: export(w)","for w in who: export(w)"),'pexport.py','exec'))
for w in who: os.system('python3 /root/work/scripts/looptag.py /root/work/chars/art/models/%s.glb >/dev/null'%w)
