"""Build HEX-043..049 figurines from private V1.10.0 GLBs.
Usage: python tools/figurines5216.py ORIGINALS DESTINATION (Python, numpy, scipy).
Original animation tracks, inverse binds and palette IDs are retained.
"""
import argparse
from pathlib import Path
import numpy as np,json,struct,pathlib
def read(k,d='base'):
 b=pathlib.Path(f'{d}/HEX-0{k}.glb').read_bytes()
 n=struct.unpack_from('<I',b,12)[0]
 g=json.loads(b[20:20+n]);data=b[28+n:]
 def arr(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
  t=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]);nc={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  return np.ndarray((a['count'],nc),t,data,v.get('byteOffset',0)+a.get('byteOffset',0),(v.get('byteStride',nc*t.itemsize),t.itemsize)).copy()
 def mesh(m):
  p=m['primitives'][0]
  a={x:arr(i) for x,i in p['attributes'].items()};a['f']=arr(p['indices']).reshape(-1,3)
  return a
 return g,data,[mesh(m) for m in g['meshes']]

from scipy.sparse.csgraph import connected_components
from scipy.sparse import coo_matrix
def groups(m):
 f=m['f'];n=len(m['POSITION']);a,b=f.ravel(),np.roll(f,1,axis=1).ravel()
 count,lab=connected_components(coo_matrix((np.ones_like(a),(a,b)),shape=(n,n)),directed=False)
 for i in range(count):yield np.where(lab==i)[0]
from math import pi,cos,sin,exp,sqrt
from scipy.interpolate import PchipInterpolator as curve
from scipy.spatial.transform import Rotation

def rgb(s):return (np.array(list(bytes.fromhex(s)))/255.)**2.2 if isinstance(s,str) else np.array(s)
class Geo:
 def __init__(self): self.v=[];self.c=[];self.f=[];self.tags=[];self.tag='skin'
 def pt(self,x,y,z,col):
  self.tags.append(self.tag);self.v.append((x,y,z));self.c.append(rgb(col));return len(self.v)-1
 def grid(self,rows,back=False,loop=False):
  for a,b in zip(rows,rows[1:]):
   for j in range(0 if loop else 1,len(a)):
    for tri in [[a[j-1],a[j],b[j]],[b[j],b[j-1],a[j-1]]]:self.f.append(tri[::-1] if back else tri)
 def geo(self):
  v=np.array(self.v);f=np.array(self.f);c=np.array(self.c)
  ns=np.zeros_like(v)
  n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
  for j in range(3):np.add.at(ns,f[:,j],n)
  ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-8)
  ns[np.linalg.norm(ns,axis=1)<.5]=[0,0,1]
  return v,ns,c,f[np.linalg.norm(n,axis=1)>.0001]
def roundform(g,center,radius,col,seg=14,bands=8,rotation=[0,0,0]):
 mat=Rotation.from_euler('xyz',rotation).as_matrix()
 rows=[]
 for a in np.linspace(-pi/2,pi/2,bands+1):
  rows.append([g.pt(*(np.array(center)+mat@(np.array(radius)*[cos(a)*sin(t),sin(a),cos(a)*cos(t)])),col) for t in np.arange(seg)*2*pi/seg])
 g.grid(rows,loop=True)
def revolve(g,rings,col,M=28,cz=17,rz=1.04):
 rows=[]
 for ring in rings:
  y,r=ring[:2];s=ring[2] if len(ring)>2 else 1
  rows.append([g.pt(r*sin(t),y,cz+r*rz*cos(t),rgb(col)*s) for t in np.arange(M)*2*pi/M])
 g.grid(rows,loop=True)
def tube(g,arr,col,seg=8,axis=(0,0,1)):
 path=np.array([a[:3] for a in arr],float);rows=[]
 for j,p in enumerate(path):
  t=path[min(j+1,len(path)-1)]-path[max(j-1,0)];t/=np.linalg.norm(t)
  x=np.cross(t,axis);x/=np.linalg.norm(x);z=np.cross(x,t)
  r=arr[j][3];d=r if len(arr[j])==4 else arr[j][4]
  rows.append([g.pt(*(p+sin(a)*x*r+cos(a)*z*d),rgb(col)*(.78+.22*cos(a))) for a in np.arange(seg)*pi*2/seg])
 g.grid(rows,loop=True)
def sculpt(k,side):
 compact=k in (44,48,49)
 G=Geo();B=Geo();B.tag='gold'
 # sculpted jaw, muzzle, forehead, cheeks and orbital hollows
 rings=np.array([[-143,22,98,.52],[-140,58,118,.65],[-133,80,133,.80],[-122,96,139,.95],[-105,103,142,1],[-90,107,144,1],[-72,111,146,.98],[-53,115,146,.93],[-36,119,145,1.02],[-18,120,145,1.02],[-6,121,145,.99],[6,121,145,.97],[19,121,146,1],[29,122,148,1.02],[45,123,149,1.01],[58,124,148,.91],[74,125,146,.54],[113,117,122,.60],[154,78,75,.55],[170,8,35,.55]],float)
 if k==46 or (k==49 and side>0):
  rings[:9,1]*=np.linspace(.84,1.,9)
 elif k in (44,48):
  rings[:8,1]*=np.linspace(1.07,1.,8)
 shape=curve(rings[:,0],rings[:,1:],axis=0)
 def fall(x,y,cx,cy,rx,ry):return exp(-((abs(x)-cx)/rx)**2-((y-cy)/ry)**2)
 def surface(x,y):
  w,z,b=shape(y)
  return 23+(z-23)*sqrt(max(0,1-(abs(x)/w)**2.38))-11*fall(x,y,51,0,35,22)+6*fall(x,y,72,-35,37,20)+3*fall(x,y,49,31,35,14)-3*fall(x,y,0,-105,32,8)-5*fall(x,y,72,-81,25,36)
 def shade(x,y,b):
  flush=fall(x,y,78,-38,34,25);socket=fall(x,y,51,3,38,24)
  return rgb({44:'d59867',45:'d29566',46:'ecb989',47:'d99867',48:'d89a6b',49:'da9764'}.get(k,'e3a574'))*b*(1-.24*(abs(x)/125)**4)*(1-flush*np.array([0,.22,.23])-socket*np.array([.29,.48,.43])-.21*fall(x,y,0,-67,43,14)-.20*fall(x,y,0,-106,39,12))
 rows=[]
 for y,w,z,b in rings:
  if compact and y in (-140,-90,-6,58):continue
  line=[]
  for ang in [*range(-90,91,10 if compact else 9),*range(120 if compact else 108,270,30 if compact else 18)]:
   t=ang*pi/180;x=w*sin(t)
   line.append(G.pt(x,y,surface(x,y) if ang<=90 else 23+w*cos(t),shade(x,y,b)))
  rows.append(line)
 G.grid(rows,loop=True)
 # rounded bridge, nostril wings, bulb and underside
 rows=[]
 for y,w,d,wing,light in [(-63,14,0,0,.6),(-58,26,15,5,.53),(-53,30,26,14,.73),(-48,32,32,16,.94),(-42,30,36,13,1.03),(-35,25,34,6,1.09),(-26,20,26,2,1.06),(-9,16,15,0,1.05),(10,16,6,0,1),(26,21,0,0,1)]:
  row=[]
  for r in [-1,-.85,-.65,-.49,-.29,0,.29,.49,.65,.85,1]:
   x=w*r;v=abs(r);depth=d*max(0,1-v**2)**3+wing*exp(-((v-.71)/.205)**2)
   col=rgb("e3a374")*light*(1-.22*v)
   if y==-53 and v in [.49,.65]:col=rgb('6b3826')
   row.append(G.pt(x,y,surface(x,y)+depth-3*v**8,col))
  rows.append(row)
 G.grid(rows)
 G.tag='fixed'
 # eyes, framed by upper and lower lids
 for s in [-1,1]:
  G.tag='fixed'
  def eye(x,y,z,col):return G.pt(s*x,y,surface(x,y)+z,col)
  xs=np.array([23,27,35,44,54,64,73,79,82])
  upper=np.array([-5,0,4,6,8,10,10,8,5])+(2 if k==46 else -1 if k in (44,48) else 0);lower=np.array([-5,-9,-14,-17,-17,-15,-9,-2,5])
  def lens(x,y):return 5+8*(1-((x-52)/31)**2-((y+2)/29)**2)
  rows=[]
  for h in [0,.25,.55,.83,1]:
   row=[]
   for x,y in zip(xs,lower+(upper-lower)*h):
    row.append(eye(x,y,lens(x,y),rgb('fff1d7')*(.90 if h<.85 else .68)))
   rows.append(row)
  G.grid(rows,s<0)
  for upper_lid in [False,True]:
   rows=[]
   for dh,extra,color in ([(0,1.3,'282026'),(3,3.4,'2b1820'),(5,2.4,'8d462c'),(8,.6,'d68d5a'),(12,-5,'bc7148')] if upper_lid else [(0,1,'ac6952'),(2,1.8,'cc8962'),(5,.3,'ecad7b'),(9,-5,'d5905d')]):
    row=[]
    for i,(x,y) in enumerate(zip(xs,upper if upper_lid else lower)):
     f=sin(pi*i/8)**.5
     row.append(eye(x,y+dh*(1 if upper_lid else -1)*(.28+.72*f),max(-1.2,(lens(x,y)+extra)*(1-dh/(14 if upper_lid else 11))),color))
    rows.append(row)
   G.grid(rows,(s<0)==upper_lid)
  rows=[]
  for r,col in [(.1,'18131a'),(7.6,'19151a'),(8.6,'453126'),(11.3,'654634'),(12.4,'262025'),(13.5,'2d1d1b')]:
   row=[]
   for a in np.arange(16)*pi/8:
    x=50+r*sin(a);y=-1+r*cos(a)
    y=min(y,np.interp(x,xs,upper))
    row.append(eye(x,y,lens(x,y)+1.1+(13.6-r)*.16,rgb(col)*(1-.44*cos(a))))
   rows.append(row)
  G.grid(rows,s<0,True)
  # paired highlights
  x=50-4.4*s;y=3.7
  roundform(G,(s*x,y,surface(x,y)+lens(x,y)+3.2),(2.9,2.9,1.2),'fffde9',8,4)
  tilt={46:-.1,44:.09,48:.08,47:.04}.get(k,0)
  strength=.76 if k==46 else 1.1 if k==48 else 1.
  G.tag='hair'
  tube(G,[(s*x,y+tilt*(x-51),surface(x,y)+z,a*strength,b) for x,y,z,a,b in [(15,25,0,.7,.7),(19,27,3,6,5),(31,33,4,9,6),(47,38,4,10,7),(63,39,4,9,6),(78,36,3,6,5),(91,29,2,.6,1)]],'302225',9)
  G.tag='skin'
  # ear and dark temple hair
  if k==43:
   roundform(G,(s*123,-19,8),(24,42,19),'d68758',12,7,[.16,.5*s,-.22*s])
   roundform(G,(s*133,-16,21),(11,27,5),'aa5c3d',9,5,[.16,.5*s,-.22*s])
   tube(G,[(s*125,6,21,2),(s*134,10,23,4),(s*142,3,18,4),(s*143,-10,17,3),(s*138,-26,19,2)],'e5a375',6)
  G.tag='hair'
  tube(G,[(s*99,-109,62,1),(s*105,-77,66,4.5),(s*111,-36,70,6.3),(s*114,11,69,9),(s*117,61,67,13),(s*116,85,58,14)],'33252a',8)
  if k in (44,46) or (k==49 and side>0):continue
  thickness={45:.7,48:1.28,47:.82}.get(k,1)
  # swept moustache
  tube(G,[(s*x,y,surface(x,y)+z,a*thickness,b) for x,y,z,a,b in [(0,-63,4,5,5),(10,-65,7,7,7),(26,-66,7,8,6),(39,-67,7,8,6),(47,-71,6,7,6),(53,-78,6,6,5),(56,-89,5,5,4),(56,-101,4,3,3),(56,-107,4,1,1)]],'372929',8)
 G.tag='lip'
 # lips
 xs=[-41,-33,-22,-11,0,11,22,33,41];ys=np.array([-87,-86,-86,-85,-86,-85,-86,-86,-87])
 rows=[]
 for h,d,col in [(-10,-1,'9c5135'),(-7,5,'cb7250'),(-4,6,'e69b74'),(-1,3,'572d27'),(1,3,'472328'),(4,5,'c37751'),(7,3,'b86345'),(10,-1,'bb7651')]:
  row=[]
  for i,(x,y) in enumerate(zip(xs,ys)):
   p=sin(i*pi/8)**.6;y+=h*p
   row.append(G.pt(x,y,surface(x,y)+.6+d*p,col))
  rows.append(row)
 G.grid(rows)
 G.tag='hair'
 if k in (43,47,48):revolve(G,[(-161 if k==48 else -167,.4),(-151,10 if k==48 else 6),(-142,19 if k==48 else 13),(-127,17),(-118,17),(-112,13),(-109,6),(-108,.5)],'37292a',14,155 if k==48 else 137,.89)
 # hair at the back
 rows=[]
 for y,w,b in [(-112,81,.6),(-100,113,.8),(-66,125,.95),(-12,129,1),(50,130,1),(85,126,.86)]:
  edge=1.14+.45*max(0,-y/110)**2
  rows.append([G.pt(w*sin(t),y,17+1.07*w*cos(t),rgb('302329')*b) for t in np.linspace(edge,2*pi-edge,17)])
 G.grid(rows)
 if k not in (43,44,48):return B,G,len(G.v)
 G.tag='leather' if k==43 else 'blue'
 band='704533' if k==43 else '394969'
 steel='80503b' if k==43 else '92a7c2'
 # bronze headband over a fluted crown
 revolve(G,[(55,116,.4),(56,132,.6),(60,137,.85),(64,138,1.12),(105,139,.97),(110,136,1),(111,128,.7)],band,20 if compact else 28)
 revolve(B,[(62,138),(63,139),(66,139),(67,138)],'c38748',20 if compact else 28)
 revolve(B,[(102,139),(103,140),(106,140),(107,138)],'c58b4f',20 if compact else 28)
 G.tag='leather' if k==43 else 'steel'
 revolve(G,[(102,133,.64),(118,129,.91),(139,116,.96),(158,97,1),(172,72,1.04),(181,45,1),(185,18,.92),(186,1,.8)],steel,24 if compact else 30)
 G.tag='copper' if k==43 else 'gold'
 for t in np.arange(10 if k==43 else 6)*pi/(5 if k==43 else 3):
  tube(G,[(r*sin(t),y,17+r*1.04*cos(t),a)for y,r,a in [(107,132,2.5),(118,129,3),(139,116,3),(158,97,3),(172,72,3),(181,45,2),(185,18,1)]],'b7794c' if k==43 else 'd5a453',5,(cos(t),0,-sin(t)))
 revolve(B,[(179,26),(182,36),(188,36),(190,30)],'ca8a42',18)
 for j in (range(-2,3) if k==43 else []):
  roundform(G,(j*14,193+9*(1-abs(j)/2),17),(13,27-abs(j)*3,32-abs(j)*2),'8a4d30' if j%2 else '995733',9,5,[.15,-.17,.48])
 if k in (44,48):
  # Plume socket and flared cheek plates leave the eyes exposed.
  revolve(B,[(179,24),(189,28),(200,18),(220,12),(222,1)],'d9a456',12)
  for sign in [-1,1]:
   G.tag='blue'
   rows=[]
   for y,x,z,w in [(-117,101,64,5),(-100,114,68,32),(-39,131,60,57),(37,136,58,53),(65,136,58,52)]:
    rows.append([G.pt(sign*(x+20*(1-u*u)),y,z+w*u,'546987' if abs(u)<1 else '27344c') for u in (-1,-.5,0,.5,1)])
   G.grid(rows,sign>0)
   tube(B,[(sign*x,y,z,4) for x,y,z in [(101,-117,69),(114,-100,100),(131,-39,117),(136,37,111),(136,65,110)]],'e7ad58',6)
   roundform(B,(sign*142,14,112),(8,9,8),'e9b35c',6,4)
  G.tag='gold'
  roundform(G,(0,83,164),(14,20,6),'dfab5e',8,4)
  return B,G,len(G.v)
 G.tag='brown'
 # Rolled leather collar sits above the original blue tunic
 seam=len(G.v)
 rows=[]
 for y,w,r,dy,col in [(-194,123,107,49,'502c1b'),(-187,126,109,51,'ae7241'),(-182,124,106,51,'82492d'),(-136,107,92,44,'673922'),(-129,106,91,42,'b87b42'),(-126,103,88,41,'d59b56'),(-128,95,79,40,'6b4128'),(-136,78,68,37,'391f19'),(-117,71,99,19,'432519')]:
  rows.append([G.pt(w*sin(t),y+7-dy*max(cos(t),0)**6,9+r*cos(t),col) for t in np.arange(24)*pi/12])
 G.grid(rows,loop=True)
 return B,G,seam

def save(g,data,m,mi,k):
 p=g['meshes'][mi]['primitives'][0];buf=bytearray(data)
 for key,a in m.items():
  if key=='_DYE':
   p['attributes'][key]=len(g['accessors'])
   g['accessors'].append(dict(componentType=5126,type='VEC3'))
  index=p['indices'] if key=='f' else p['attributes'][key]
  if key=='f':a=a.reshape(-1)
  acc=g['accessors'][index]
  a=np.ascontiguousarray(a,dtype={5126:'<f4',5121:'u1',5123:'<u2'}[acc['componentType']])
  acc['bufferView']=len(g['bufferViews']);acc.pop('byteOffset',None);acc['count']=len(a)
  for prop,fun in [('min',np.min),('max',np.max)]:
   if prop in acc:acc[prop]=np.atleast_1d(fun(a,axis=0)).tolist()
  g['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes,target=34963 if key=='f' else 34962))
  buf+=a.tobytes();buf+=bytes(-len(buf)%4)
 b=bytearray();views=[];seen={}
 for a in g['accessors']:
  old_id=a['bufferView']
  if old_id in seen:
   a['bufferView']=seen[old_id]
   continue
  seen[old_id]=len(views)
  old=g['bufferViews'][old_id]
  res=dict(old,byteOffset=len(b));i=old.get('byteOffset',0);b+=buf[i:i+old['byteLength']];b+=bytes(-len(b)%4)
  a['bufferView']=len(views);views.append(res)
 g['bufferViews']=views;g['buffers'][0]['byteLength']=len(b)
 j=json.dumps(g,ensure_ascii=False,separators=(',',':')).encode()
 j+=b' '*(-len(j)%4)
 (out/f'HEX-0{k}.glb').write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(b),len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b)

def linear(color):
 v=np.frombuffer(bytes.fromhex(color),'u1')/255.
 return np.where(v<=.04045,v/12.92,((v+.055)/1.055)**2.4)

CHANNELS={key:linear(val) for key,val in dict(skin='ce8859',hair='211921',lip='914a37',
 gold='e9b35c',leather='854228',copper='ba7446',brown='88412b',steel='b8cbe4',blue='485d79',
 black='141522',highlight='412a29').items()}
CHANNELS['fixed']=np.full(3,-1.)

def alter(k,mi,m):
 # The source GLBs are static authoring meshes with disconnected ornaments.
 # Keep headwear, plumes, weapons and all their original skin weights where possible.
 p=m['POSITION'];drop=np.zeros(len(p),bool)
 for ix in groups(m):
  x,y,z=p[ix].mean(0)
  col=m['COLOR_0'][ix[0],0]
  if k==49:
   if abs(x)<1 or y<1.34:continue
   if mi==0 and y>1.35 and len(ix)<=300:drop[ix]=True
   if mi==1 and y>1.51:p[ix,1]+=.034
   if mi==2 and y>1.36 and len(ix)<33:p[ix,1]+=.024
   continue
  if abs(x)>.20 or z<-.31 or z>.35:continue
  if k in (44,48):
   offset=0 if k==44 else 1.
   if k==48 and mi==1 and 2.41<y<2.47:p[ix,1]-=.017
   if k==48 and mi==1 and 2.80<y<2.85:p[ix,2]+=.021
   if mi!=2 and 1.48+offset<y<1.80+offset:drop[ix]=True
   continue
  if k==43:
   if mi<2 and y>1.395 and z<.24:drop[ix]=True
  elif k in (45,46):
   if mi==1 and abs(x)<.17 and y>1.47 and z>0:drop[ix]=True
   elif y>1.637 and abs(x)<.165 and mi!=1:p[ix,1]+=.038
   elif y>1.48 and mi==0 and len(ix) in (220,35):p[ix,1]+=.031
  elif k==47:
   if mi==0 and y>2.39 and abs(x)<.145 and 0<z<.25:drop[ix]=True
   if mi==1 and y>2.51 and abs(x)<.16:p[ix,1]+=.033
   if mi==2 and y>2.44:p[ix,1]+=.033
 f=m['f'];m={key:arr[~drop] for key,arr in m.items() if key!='f'}
 m['f']=(np.cumsum(~drop)-1)[f[~np.any(drop[f],axis=1)]]
 return m

def build(k,source):
 g,d,ms=read(k,source)
 metal=next(i for i,mesh in enumerate(g['meshes']) if g['materials'][mesh['primitives'][0]['material']]['pbrMetallicRoughness']['metallicFactor']>.35)
 skin=1 if k<47 else 0
 assert metal!=skin
 for mi in range(3):
  m=alter(k,mi,ms[mi])
  if mi==skin or (mi==metal and k in (43,44,48)):
   m['_DYE']=m['COLOR_0'].copy()
   for side in ([-1,1] if k==49 else [0]):
    trim,head,seam=sculpt(k,side)
    geo=trim if mi==metal else head
    v,n,c,f=geo.geo()
    dye=np.array([CHANNELS[tag] for tag in geo.tags])
    if mi==skin:
     hair=np.array(geo.tags)=='hair'
     if k in (43,47,48):dye[hair&(c[:,0]>.026)]=CHANNELS['highlight']
     dye[hair&(c[:,0]<.024)]=CHANNELS['black']
    if side:
     rot=Rotation.from_euler('y',-side*1.039)
     v=rot.apply((v-[0,-6,37.5])*[.936,.925,.927])+[1254*side,1488,17-320*side];n=rot.apply(n)
    else:v+=[0, {47:2566,48:2604}.get(k,1604),{47:69,48:61}.get(k,0)]
    j=2 if not side else 4 if side<0 else 8
    add=dict(POSITION=v/1000,NORMAL=n,COLOR_0=c,f=f+len(m['POSITION']),JOINTS_0=np.tile([j,0,0,0],(len(v),1)),WEIGHTS_0=np.tile([1,0,0,0],(len(v),1)),_DYE=dye)
    if mi==skin and k==43:add['JOINTS_0'][seam:,0]=1
    m={key:np.concatenate([m[key],extra]) for key,extra in add.items()}
  save(g,d,m,mi,k)
  g,d,ms=read(k,out)
 print(k,sum(len(m['f']) for m in ms))

if __name__=='__main__':
 parser=argparse.ArgumentParser()
 parser.add_argument('source',type=Path)
 parser.add_argument('dest',type=Path)
 args=parser.parse_args()
 out=args.dest
 assert out.resolve()!=args.source.resolve()
 out.mkdir(parents=True,exist_ok=True)
 for k in range(43,50):build(k,args.source)
