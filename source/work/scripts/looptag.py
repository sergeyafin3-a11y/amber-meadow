# имя клипа «idle-loop» в GLB: Godot при импорте включает повтор и убирает суффикс
import struct,json,sys
LOOP=set('idle idle2 eat walk trot gallop run sit sleep_stand happy ride_idle ride_walk ride_trot ride_gallop'.split())
for f in sys.argv[1:]:
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); rest=b[20+n:]
    for a in j['animations']:
        if a['name'] in LOOP: a['name']+='-loop'
    s=json.dumps(j,separators=(',',':')).encode(); s+=b' '*(-len(s)%4); o=struct.pack('<I4s',len(s),b'JSON')+s+rest; open(f,'wb').write(b'glTF'+struct.pack('<II',2,12+len(o))+o); print(f,[a['name'] for a in j['animations']])
