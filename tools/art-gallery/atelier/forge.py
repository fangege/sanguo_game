"""Small parametric mesh writer. X points forward, Y to the rider's left, Z up."""
from pathlib import Path
from collections import defaultdict
from math import sin,cos,pi,sqrt,exp
import struct, json, subprocess, tempfile
import numpy as np
from scipy.interpolate import PchipInterpolator, CubicSpline
V=lambda *a:np.array(a,float)
X,Y,Z=np.eye(3)
tau=2*pi
def unit(v):
 return v/max(1e-10,np.linalg.norm(v))
def frame(axis,ref):
 a=unit(axis)
 if abs(a@ref)>.995:ref=Z if abs(a@Z)<.92 else X
 u=unit(ref-a*(ref@a))
 return u,np.cross(a,u)
def spline(arr,n):
 t=np.arange(len(arr))
 return PchipInterpolator(t,arr)(np.linspace(0,t[-1],n))
def curve(arr,n):
 t=np.arange(len(arr))
 return CubicSpline(t,arr)(np.linspace(0,t[-1],n))
parts=defaultdict(list)
paints={}
group='Body'
def part(key):
 global group
 group=key
def mat(name,hex,metal=0,rough=.72):
 paints[name]=(hex,metal,rough)
 return name
def mesh(m,v,f,reverse=False):
 v=np.array(v,float).reshape(-1,3)
 f=np.array(f,int).reshape(-1,3)
 if reverse:f=f[:,::-1]
 parts[group,m].append((v,f))
def patch(m,grid,loop=False,caps=False,flip=False):
 a,n=len(grid),len(grid[0]);f=[]
 for i in range(a-1):
  for j in range(n if loop else n-1):
   k=i*n+j;h=i*n+(j+1)%n
   f.extend([(k,h,h+n),(k,h+n,k+n)])
 if caps:
  for j in range(1,n-1):f.extend([(0,j+1,j),((a-1)*n,(a-1)*n+j,(a-1)*n+j+1)])
 mesh(m,grid,f,flip)
def loft(m,rows,n=12,steps=0,U=X,W=Y,func=None):
 # sections are centre + two radii
 q=spline(rows,steps) if steps else np.asarray(rows)
 g=[]
 for i,row in enumerate(q):
  ring=[]
  for j in range(n):
   t=tau*j/n
   p=row[:3]+U*row[3]*cos(t)+W*row[4]*sin(t)
   ring.append(func(p,t,i/(len(q)-1)) if func else p)
  g.append(ring)
 patch(m,g,True,True,np.dot(np.cross(U,W),q[-1,:3]-q[0,:3])<0)
def tube(m,pts,r=.01,n=7,s=0,ref=Y,squash=1):
 pts=np.array(pts,float)
 if np.ndim(r)==0:r=np.full(len(pts),r)
 if s:
  r=spline(r,s);pts=curve(pts,s)
 g=[];u=ref
 for i,p in enumerate(pts):
  ax=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]
  u,w=frame(ax,u)
  g.append([p+max(.00015,r[i])*(cos(t)*u+sin(t)*w*squash) for t in np.arange(n)*tau/n])
 patch(m,g,True,True)
def oval(m,p,rad,n=10,b=6,axis=Z,ref=X):
 a=unit(axis);u,w=frame(a,ref)
 h,d,l=rad
 rings=[]
 for i in range(1,b):
  ang=pi*i/b
  rings.append([p-l*a*cos(ang)+sin(ang)*(h*u*cos(t)+d*w*sin(t)) for t in np.arange(n)*tau/n])
 v=np.reshape(rings,(-1,3)).tolist()+[p-l*a,p+l*a]
 f=[];end=(b-2)*n
 for j in range(n):
  k=(j+1)%n
  f.extend([(len(v)-2,k,j),(len(v)-1,end+j,end+k)])
  for i in range(b-2):
   t=i*n;f.extend([(t+j,t+k,t+n+k),(t+j,t+n+k,t+n+j)])
 mesh(m,v,f)
def disk(m,p,axis,r,thick=.012,n=10):
 a=unit(axis)
 tube(m,[p-a*thick*.5,p+a*thick*.18,p+a*thick*.55],[r,r,r*.78],n)
def tor(m,p,axis,r,wire=.008,n=14,b=5,ref=X,ratio=1):
 a=unit(axis);u,w=frame(a,ref)
 g=[]
 for i in range(n+1):
  t=tau*i/n;v=u*cos(t)+w*sin(t);c=p+r*(u*cos(t)+w*sin(t)*ratio)
  g.append([c+wire*(v*cos(k)-a*sin(k)) for k in np.arange(b)*tau/b])
 patch(m,g,True)
def strap(m,pts,width,normal=Y,s=0):
 q=curve(pts,s) if s else np.array(pts)
 grid=[]
 for i,p in enumerate(q):
  a=unit(q[min(len(q)-1,i+1)]-q[max(i-1,0)])
  u,w=frame(a,normal)
  grid.append([p+u*b*width+w*j*width for b,j in [(-.11,-.49),(.06,-.5),(.12,-.4),(.12,.4),(.06,.5),(-.11,.49)]])
 patch(m,grid,True,True)
 return np.array(grid)
def save(path,occlusion=True):
 geo=[];count=0
 for (name,material),ls in parts.items():
  v=[];f=[];offset=0
  for coord,idx in ls:
   v.append(coord);f.append(idx+offset);offset+=len(coord)
  v=np.vstack(v);f=np.vstack(f)
  tri=v[f];nz=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]);ok=np.linalg.norm(nz,axis=1)>1e-11
  f=f[ok];nz=nz[ok];norm=np.zeros_like(v)
  for col in f.T:np.add.at(norm,col,nz)
  ln=np.linalg.norm(norm,axis=1)
  assert np.all(ln>0),(name,material,np.sum(ln==0))
  norm/=ln[:,None]
  geo.append((name,material,v,norm,f));count+=len(f)
 print('tris',count,'parts',len(geo))
 vs=np.vstack([r[2] for r in geo]);ns=np.vstack([r[3] for r in geo])
 vs[:,2]-=vs[:,2].min()
 offset=0;ff=[]
 for _,_,v,n,f in geo:ff.append(f+offset);offset+=len(v)
 fs=np.vstack(ff)
 if occlusion:
  with tempfile.TemporaryDirectory() as tmp:
   exe=tmp+'/occlusion'
   subprocess.run(['g++','-O3',str(Path(__file__).with_name('occlusion.cpp')),'-o',exe],check=True)
   data=struct.pack('ii',len(vs),len(fs))+np.hstack([vs,ns]).astype('f').tobytes()+fs.astype('i').tobytes()
   ao=np.frombuffer(subprocess.check_output([exe],input=data),dtype='f')
 else:ao=np.ones(len(vs))
 print('verts',len(vs),'bounds',np.round(vs.min(0),3),np.round(vs.max(0),3))
 buf=bytearray();g=dict(asset=dict(version='2.0',generator='SanGuo Atelier | Frost Lance'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(name='Frost Lance',children=[])],meshes=[],materials=[],bufferViews=[],accessors=[])
 def add(a,kind):
  start=len(buf);buf.extend(a.tobytes());size=len(buf)-start;buf.extend(bytes(-size%4))
  acc=dict(bufferView=len(g['bufferViews']),type=kind,count=len(a),componentType={'f':5126,'H':5123,'B':5121}[a.dtype.char])
  if kind=='VEC3' and a.dtype.char=='f':acc.update(min=a.min(0).tolist(),max=a.max(0).tolist())
  if a.dtype.char=='B':acc['normalized']=True
  g['bufferViews'].append(dict(buffer=0,byteLength=size,byteOffset=start))
  g['accessors'].append(acc);return len(g['accessors'])-1
 for name,(hex,metal,rough) in paints.items():
  c=np.array(list(bytes.fromhex(hex)))/255.
  rgb=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
  g['materials'].append(dict(name=name,pbrMetallicRoughness=dict(baseColorFactor=rgb.tolist()+[1],metallicFactor=metal,roughnessFactor=rough),doubleSided=True))
 names={};offset=0
 for name,m,v,n,f in geo:
  if name not in names:
   names[name]=len(g['meshes']);g['nodes'][0]['children'].append(len(g['nodes']))
   g['nodes'].append(dict(name=name,mesh=names[name]));g['meshes'].append(dict(name=name,primitives=[]))
  span=slice(offset,offset+len(v));offset+=len(v)
  col=np.rint(np.repeat((ao[span]*255)[:,None],4,axis=1)).astype('B');col[:,3]=255
  assert f.max()<65535
  g['meshes'][names[name]]['primitives'].append(dict(attributes=dict(POSITION=add(vs[span][:,[1,2,0]].astype('f'),'VEC3'),NORMAL=add(n[:,[1,2,0]].astype('f'),'VEC3'),COLOR_0=add(col,'VEC4'),_DYE=add(np.full((len(v),3),-1,'f'),'VEC3')),indices=add(f.astype('H').ravel(),'SCALAR'),material=list(paints).index(m)))
 g['buffers']=[dict(byteLength=len(buf))]
 head=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode();head+=b' '*(-len(head)%4)
 Path(path).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(head)+len(buf),len(head),b'JSON')+head+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
