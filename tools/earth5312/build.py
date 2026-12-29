from pathlib import Path
import zlib,struct
from mathutils import Vector
from collections import defaultdict

def block(data):
 return struct.pack('<I',len(data))+data

keys=['soil','dust','oldreed','daub','reed']
payload=b''.join(block(Path(key+'.webp').read_bytes()) for key in keys)
for fine in [True,False]:
 ctx={'fine':fine}
 exec(Path('geometry.py').read_text(),ctx)
 verts=[{} for i in range(6)]
 inds=[[] for i in range(6)]
 totals=defaultdict(int)
 for name,(vs,faces,materials) in ctx['groups'].items():
  for face,key in zip(faces,materials):
   pts=[Vector(vs[i]) for i in face]
   norm=(pts[1]-pts[0]).cross(pts[-1]-pts[0]).normalized()
   if norm.length<.95:continue
   if key=='soil' and norm.z>.92:key='dust'
   slot=keys.index(key) if key in keys else 5
   tint=bytes.fromhex(ctx['colors'][key]) if slot==5 else bytes([255]*3)
   idx=[]
   for x,y,z in pts:
    a=x if abs(norm.y)>abs(norm.x) else y
    u,v=a/7,(z if abs(norm.z)<.84 else x+y)/7+.018
    if key in ['reed','oldreed']:u,v=a/3.1,z/2.5
    if key=='dust':u,v=(x/17.2+.5,(y-2)/17.1) if name=='Street' else (x*.006+.28,y*.006+.24)
    if key=='daub':u,v=a/4.85,z/5.5
    if slot==5:u=v=0
    # Extend the base into uneven ground without burying the yard.
    h=z*.4+.042
    if z<-.022 and name in ['Return','Bastions','Gatehouse','Curtain','Street']:h=-.88
    pt=(x*.38,h,(10.6-y)*.36)
    data=struct.pack('<3f3f2f',*pt,norm.x,norm.z,-norm.y,u,1-v)+struct.pack('<4f',*(x/255 for x in tint),1)
    idx.append(verts[slot].setdefault(data,len(verts[slot])))
   for i in range(1,len(idx)-1):
    inds[slot].extend([idx[0],idx[i+1],idx[i]])
    totals[name]+=1
 print('lod',fine,sum(totals.values()),dict(totals))
 for table,indices in zip(verts,inds):
  # Separate typed buffers so Godot loads each surface without a vertex loop.
  for a,b in [(0,12),(12,24),(24,32),(32,48)]:
   payload+=block(b''.join(pt[a:b] for pt in table))
  payload+=block(struct.pack('<%di'%len(indices),*indices))
path=Path('../../game/themes/jade/earth5312.bin')
path.write_bytes(b'REED'+struct.pack('<I',len(payload))+zlib.compress(payload,9))
print(path,path.stat().st_size)
