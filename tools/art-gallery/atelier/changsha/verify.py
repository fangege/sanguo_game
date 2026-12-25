"""Verify game topology against the processed rasters (not archaeological ground truth)."""
import numpy as np, os, struct, json
from pathlib import Path
import scipy.ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
D=Path(os.environ['CS_DATA'])
a=np.load(D/'model.npz')
raw=Path('assets/SCENE-002.glb').read_bytes()
length=struct.unpack_from('<I',raw,12)[0]
g=json.loads(raw[20:20+length])
assert {o['name'] for o in g['nodes']}=={'Canopy','Brook','Loam'}
def view(i):
 q=g['accessors'][i];v=g['bufferViews'][q['bufferView']]
 return np.frombuffer(raw,{5123:'<u2',5125:'<u4',5126:'<f4'}[q['componentType']],count=q['count']*(3 if q['type']=='VEC3' else 1),offset=28+length+v['byteOffset']).reshape(-1,3)
for i,n in enumerate(g['nodes']):
 prim=g['meshes'][i]['primitives'][0];p=view(prim['attributes']['POSITION']);f=view(prim['indices'])
 assert np.isfinite(p).all() and f.max()<len(p)
 if n['name']=='Brook':assert (p[:,1]==0).all()
 if n['name']=='Loam':
  x,z=p[:,0]/.08182+576,p[:,2]/.08312+540
  y=p[:,1]/.019
  target=nd.map_coordinates(a['delta'],[z,x],order=1,mode='nearest')
  err=np.abs(y-target);print('mesh to processed DEM vertical error (m) median/p99:',np.percentile(err,[50,99]));assert np.percentile(err,99)<.21
  for zone in ((278,355,246,355),(400,485,542,683)):
   i,j,k,m=zone;print('summit display elevations:',round(float(y[(x>i)&(x<j)&(z>k)&(z<m)].max()+27),2))
   if i==400:assert 288<y[(x>i)&(x<j)&(z>k)&(z<m)].max()+27<302
  edge=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);edge=edge[np.all(y[edge]<0,axis=1)]
  graph=coo_matrix((np.ones(len(edge)),edge.T),shape=(len(p),len(p))).tocsr()
  labels=connected_components(graph,directed=False)[1]
  counts=np.bincount(labels[y<0]);print('submerged vertex components:',sorted(counts[counts>0].tolist(),reverse=True)[:12])
  assert counts.max()>.995*counts.sum()
  for xx,zz in [(322,5),(414,1065),(1100,110),(1145,980),(586,294),(490,809),(430,509)]:
   assert np.min(np.hypot(x[labels==counts.argmax()]-xx,z[labels==counts.argmax()]-zz))<9
print('PASS land, forest and water only, height agreement and connected river graph')
