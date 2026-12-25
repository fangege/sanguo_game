"""One-time conversion of private HERO-403 v2 to v3. Retain the original in the archive."""
from mounted import *
from scipy.spatial.transform import Rotation

def compact(g,buf):
 # Remove the retired prop's buffers. Keep the facial JPEG last for recipe sharing.
 refs=[]
 for m in g['meshes']:
  for p in m['primitives']:
   refs.extend((p['attributes'],k) for k in p['attributes'])
   refs.append((p,'indices'))
 for a in g['animations']:
  for s in a['samplers']:refs.extend([(s,'input'),(s,'output')])
 refs.extend((s,'inverseBindMatrices') for s in g['skins'])
 def reduce(key,refs):
  ids=sorted(set(o[k] for o,k in refs))
  remap={old:i for i,old in enumerate(ids)}
  g[key]=[g[key][i] for i in ids]
  for o,k in refs:o[k]=remap[o[k]]
 reduce('accessors',refs)
 reduce('bufferViews',[(o,'bufferView') for o in g['accessors']+g['images']])
 result=bytearray()
 last=g['images'][0]['bufferView']
 for i in sorted(range(len(g['bufferViews'])),key=lambda i:i==last):
  v=g['bufferViews'][i];off=v['byteOffset']
  result.extend(b'\0'*(-len(result)%4));v['byteOffset']=len(result)
  result.extend(buf[off:off+v['byteLength']])
 return result

def upgrade():
 g,b=read('HERO-403');buf=bytearray(b)
 assert g['nodes'][58]['name']=='J_fan' and g['nodes'][9]['mesh']==8
 g['nodes'][58]['name']='J_weapon'
 wm=g['meshes'][8];wm['name']=g['nodes'][9]['name']='Sword'
 wm['primitives']=[p for p in wm['primitives'] if p['material']==16]
 for i,label,rgb in [(30,'精钢 · 剑脊',[.38,.49,.61]),(31,'金铜 · 剑格',[.82,.5,.15]),(29,'精钢 · 剑刃',[.83,.89,.97])]:
  g['materials'][i]=dict(name=label,doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=rgb+[1],metallicFactor=.77,roughnessFactor=.29))
 def rotations(a,node):
  ch=next(c for c in a['channels'] if c['target']==dict(node=node,path='rotation'))
  acc=g['accessors'][a['samplers'][ch['sampler']]['output']]
  off=g['bufferViews'][acc['bufferView']]['byteOffset']+acc.get('byteOffset',0)
  return np.frombuffer(buf,'<f4',acc['count']*4,off).reshape(-1,4)
 clip=g['animations'][3];clip['name']='举剑'
 for n,angle in [(55,-.205),(58,-.115)]:
  a=rotations(clip,n);base=Rotation.from_quat(rotations(g['animations'][0],n)[0])
  phase=np.clip((.5-np.abs(np.linspace(0,1,len(a))-.5))/.38,0,1)
  a[:]=(base*Rotation.from_euler('x',(angle*phase**2*(3-2*phase))[:,None])).as_quat()
 del a
 parts.clear();part(8)
 d=unit(V(.67,-.54,1));v,w=frame(d,unit(V(1.26,1,0)))
 jian(V(.488,-.411,2.053),d,v,w,30,29,31)
 append_parts(g,buf,9)
 wm['primitives'].sort(key=lambda p:[6,11,16,30,31,29,15].index(p['material']))
 save(g,compact(g,buf),'HERO-403')
 print(sum(g['accessors'][p['indices']]['count']//3 for m in g['meshes'] for p in m['primitives']))

if __name__=='__main__':upgrade()
