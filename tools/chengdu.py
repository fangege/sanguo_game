"""Build original, Y-up GLBs with embedded tiled stone, timber and roof materials."""
from math import sin,cos,pi,dist
import json,struct,io,random
from pathlib import Path
from collections import defaultdict
from PIL import Image
import numpy as np
out=Path('art/cities')
out.mkdir(parents=True,exist_ok=True)
palette={'wall':'968976','ground':'baaa89','lane':'d6bf97','red':'953e29','dark':'412e25','gold':'d59d4a','white':'e6d1aa','roof':'384752','jade':'305856','tile':'535b63','shade':'34281e','light':'ffca68','water':'4c9293','pine':'305139','leaf':'537742','willow':'77913e','plum':'b65b46','bark':'614328'}
def texture(name):
 col=np.array(list(bytes.fromhex(palette[name])))
 y,x=np.indices((256,256))
 v=np.random.randn(256,256)*4
 if name in ['roof','jade','tile']:
  v+=12*np.cos(2*pi*x/16)+5*np.sin(4*pi*x/16)-15*(y%32<2)+7*(y%32==2)
 elif name in ['wall','ground','lane']:
  j=16 if name=='wall' else 32
  a=(x+y//j*32)%256
  v+=np.random.randn(256//j,4)[y//j,a//64]*7-23*((y%j<1)|(a%64<2))+14*((y%j==1)|(a%64==2))
 elif name=='red':v+=np.random.randn(1,256)*6
 else:v*=.5
 img=Image.fromarray(np.uint8(np.clip(col+v[...,None],0,255)))
 b=io.BytesIO();img.save(b,format='PNG')
 return b.getvalue()
def export(name):
 blob=bytearray()
 doc=dict(asset=dict(version='2.0',generator='Shu courtyard builder'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='Chengdu')],meshes=[dict(primitives=[])],materials=[],images=[],textures=[],accessors=[],bufferViews=[])
 def view(b):
  doc['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=len(b)))
  blob.extend(b);blob.extend(bytes(-len(blob)%4))
  return len(doc['bufferViews'])-1
 def array(a,typ):
  a=np.ascontiguousarray(a,dtype='<u4' if typ=='SCALAR' else '<f4')
  ob=dict(bufferView=view(a.tobytes()),componentType=5125 if typ=='SCALAR' else 5126,count=len(a),type=typ)
  if typ=='VEC3':ob.update(min=a.min(0).tolist(),max=a.max(0).tolist())
  doc['accessors'].append(ob)
  return len(doc['accessors'])-1
 for i,(mat,quads) in enumerate(parts.items()):
  doc['images'].append(dict(bufferView=view(texture(mat)),mimeType='image/png',name=name+'_'+mat))
  doc['textures'].append(dict(source=i))
  doc['materials'].append(dict(name=mat,doubleSided=True,pbrMetallicRoughness=dict(baseColorTexture=dict(index=i),metallicFactor=0,roughnessFactor=.48 if mat in ['gold','water','jade'] else .86)))
  p=np.array(quads)
  u=np.linalg.norm(p[:,1]-p[:,0],axis=1)/(1.35 if mat=='wall' else 1.05)
  v=np.linalg.norm(p[:,3]-p[:,0],axis=1)/1.15
  uv=np.zeros((len(p),4,2));uv[:,1:3,0]=u[:,None];uv[:,2:,1]=v[:,None]
  if mat in ['jade','tile','roof']:
   for j,k in enumerate(tiles[mat]):
    if k is not None:uv[j]=k
  ix=(np.arange(len(p))[:,None]*4+[0,1,2,0,2,3]).ravel()
  n=np.cross(p[:,1]-p[:,0],p[:,3]-p[:,0]);n/=np.maximum(np.linalg.norm(n,axis=1)[:,None],1e-10)
  doc['meshes'][0]['primitives'].append(dict(material=i,attributes=dict(POSITION=array(p.reshape(-1,3),'VEC3'),NORMAL=array(n.repeat(4,axis=0),'VEC3'),TEXCOORD_0=array(uv.reshape(-1,2),'VEC2')),indices=array(ix,'SCALAR')))
 doc['buffers']=[dict(byteLength=len(blob))]
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
 (out/(name+'.glb')).write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(j)+len(blob),len(j),0x4e4f534a)+j+struct.pack('<II',len(blob),0x004e4942)+blob)
 print(name,sum(len(a)*2 for a in parts.values()),'triangles')
def face(m,verts,uv=None):
 parts[m].append(verts)
 if m in ['jade','tile','roof']:tiles[m].append(uv)
def box(m,x,y,z,w,h,d):
 a,b=x-w/2,x+w/2;c,e=z-d/2,z+d/2;t=y+h
 p=[(a,y,c),(a,y,e),(b,y,e),(b,y,c),(a,t,c),(a,t,e),(b,t,e),(b,t,c)]
 for q in [(4,5,6,7),(1,2,6,5),(3,0,4,7),(0,1,5,4),(2,3,7,6),(0,3,2,1)]:face(m,[p[i] for i in q])
def roundform(m,x,y,z,w,h,d,steps=7):
 rings=[]
 for j,r in enumerate([.13,.95,1,.62,.08]):
  rings.append([(x+w*r*cos(i*2*pi/steps),y+j*h/4,z+d*r*sin(i*2*pi/steps)) for i in range(steps)])
 for a,b in zip(rings,rings[1:]):
  for k in range(steps):face(m,[a[k],a[k-1],b[k-1],b[k]])
def roof(x,y,z,w,d,h,m):
 # Four concave slopes meet at raised, sweeping hip ridges.
 a,b=w*.5,d*.5
 def pt(i,u,t):
  X=a*(1-t)+max(.015,a-.78*b)*t
  Z=b*(1-t)+.012*t
  px,pz=[(X*u,Z),(X,-Z*u),(-X*u,-Z),(-X,Z*u)][i]
  return x+px,y+h*(.57*t+.43*t*t+(.28*(1-t)+.095*t)*(abs(px)/X)**3*(abs(pz)/Z)**3),z+pz
 N,K=(4,2) if far else (12,5)
 for i in range(4):
  for j in range(N):
   u=j*2/N-1;v=(j+1)*2/N-1
   for k in range(K):
    p,q=k/K,(k+1)/K
    edge=a if i%2==0 else b
    face(m,[pt(i,u,p),pt(i,v,p),pt(i,v,q),pt(i,u,q)],[(r*edge,s*h*2) for r,s in [(u,p),(v,p),(v,q),(u,q)]])
   A,B=pt(i,u,0),pt(i,v,0)
   for t,col,dh in [(0,'gold',.033),(.033,'dark',.065)]:
    if far and t:continue
    face(col,[(P[0],P[1]-dy,P[2]) for P,dy in [(A,t),(B,t),(B,t+dh),(A,t+dh)]])
  if not far:
   for k in range(K):
    A,B=pt(i,1,k/K),pt(i,1,(k+1)/K)
    face('gold',[(p[0]+e,p[1]+.018,p[2]+e*.4) for p,e in [(A,-.029),(B,-.029),(B,.029),(A,.029)]])
 ridge=max(.1,a-.78*b)
 box('dark',x,y+h,z,2*ridge+.16,.085,.11)
 if not far:
  for s in [-1,1]:roundform('gold',x+s*ridge,y+h,z,.064,.19,.064,5)
def hall(x,y,z,w,d,levels=1,rich=False):
 h=min(1.13,w*.29) if rich else .53
 box('wall',x,y,z,w+.18,.12,d+.18)
 y+=.12
 for k in range(levels):
  W=w*(1-.12*k);D=d*(1-.1*k)
  box('red' if rich else 'white',x,y,z,W,h,D)
  if not far:
   for side in [-1,1]:
    zz=z+side*D*.501
    bays=7 if W>3 else 5 if W>1.65 else 3
    for j in range(bays):
     xx=x+W*((j+.5)/bays-.5)
     box('dark',xx,y+.05,zz,W/bays*.82,h*.79,.04)
     box('light' if rich else 'shade',xx,y+h*.33,zz+side*.022,W/bays*.62,h*.42,.021)
     if rich:
      for dx in [-.08,0,.08]:box('dark',xx+dx,y+h*.31,zz+side*.04,.024,h*.47,.024)
    for j in range(bays+1):
     xx=x+W*(j/bays-.5)
     box('red',xx,y,zz+side*.085,.072,h,.083)
     if rich:
      box('gold',xx,y+h*.79,zz+side*.09,.12,.047,.15)
      box('jade',xx,y+h*.86,zz+side*.1,.23,.083,.28)
    for l in range(3):box('dark',x+side*W/2,y,z+D*(l/2-.5),.08,h,.067)
   box('dark',x,y+h-.055,z,W+.28,.09,D+.28)
   if k>0:
    box('red',x,y,z,W+.48,.09,D+.53)
    for s in [-1,1]:
     box('gold',x,y+.29,z+s*(D/2+.21),W+.43,.045,.05)
     for j in range(11):box('red',x+(W+.38)*(j/10-.5),y,z+s*(D/2+.21),.035,.28,.04)
  y+=h
  roof(x,y,z,W*1.18+.47,D*1.17+.43,h*.85,'jade' if rich else random.choice(['roof','tile']))
  y+=h*.48
def tree(x,z,r):
 box('bark',x,0,z,.075,r*1.45,.075)
 if far:roundform('pine',x,r*.52,z,r,r*1.7,r,5);return
 color=random.choice(['leaf','pine','willow','plum','leaf'])
 for i in range(10):
  s=r*(.55-i*.023)
  roundform('pine' if i==0 else color,x+r*.41*sin(i*2.4),r*(.53+i*.13),z+r*.39*cos(i*2.4),s,s*1.55,s,6)
for theme,far in [(n,f) for n in ["chengdu","xuchang","jianye"] for f in [True,False]]:
 if theme=="xuchang":palette.update(jade="344353",wall="99846d",red="742d24",roof="4c4540",white="d1b493",gold="d99f3d")
 if theme=="jianye":palette.update(jade="265358",wall="a19c8f",red="6c3627",roof="394d54",white="fff9e1",gold="c4995d")
 random.seed(187);np.random.seed(285)
 parts=defaultdict(list);tiles=defaultdict(list)
 box('wall',0,-1.2,0,15.85,1.19,14.8)
 box('ground',0,-.02,0,15.72,.04,14.75)
 box('lane',0,.021,1,1.65,.015,12.5)
 box('lane',0,.021,1,14,.015,.85)
 for side in [-1,1]:
  for half in [-1,1]:
   box('wall',half*4.2,0,side*6.28,6.78,1.23,.56)
   box('wall',side*7.31,0,half*3.62,.56,1.21,5.63)
   for i in range(15 if not far else 0):
    box('wall',half*(.97+i*.44),1.23,side*6.48,.265,.23,.2)
    box('wall',side*7.5,1.21,half*(.91+i*.367),.17,.22,.23)
   x,z=side*7.26,half*6.24
   box('wall',x,0,z,1.46,1.54,1.46)
   hall(x,1.54,z,1.21,1.05,1,True)
  box('wall',0,1.04,side*6.28,2.96,.36,1.14)
  box('wall',side*7.31,1.04,0,1.05,.30,2.25)
  hall(0,1.4,side*6.28,2.54,1.26,2,True)
  hall(side*7.31,1.34,0,1.23,1.31)
  if theme=="xuchang":
   hall(side*4.43,0,-3.82,2.77,1.65,2,True)
   hall(side*4.43,0,-1.28,2.71,1.41,1,True)
   for step in range(4):box('wall',side*4.43,.05+step*.042,.19-.12*step,1.53,.07,.12)
  if theme=="jianye":
   box('water',side*4.36,.05,0,1.09,.025,11.47)
   for zz in [-3.,1.,3.65]:
    box('lane',side*4.36,.1,zz,1.53,.15,.64)
    for d in [-1,1]:box('red',side*4.36,.23,zz+.31*d,1.53,.12,.04)
  for x in [1.51,3.34,5.44]:
   for j,z in enumerate([-4.76,-2.8,-.75,2.17,4.38]):
    if x<2 and z<1:continue
    if theme=="xuchang" and z<1:continue
    if theme=="jianye" and x==3.34:
     tree(side*3.21,z,.5)
     continue
    if x==3.34 and j in [1,3]:tree(side*x,z,.7);continue
    hall(side*x,0,z,1.22 if x<4 else 1.59,1.03,2 if j==0 or (j==4 and x>4) else 1)
  for x,z in [(2.7,4.82),(5.1,3.3),(6.6,-2.4),(4.3,-4.9),(6.42,1.2),(2.8,-.87),(4.3,.19),(2.2,2.85)]:tree(x*side,z,.48)
  for j in range(6):
   box('wall',0,.04+j*.09,-.32-j*.175,2.27,.1,.19)
  if not far:
   for j in range(8):
    x,z=side*.89,1.47+j*.59
    box('dark',x,0,z,.045,.7,.045)
    roundform('plum',x,.66,z,.1,.22,.1)
    box('gold',x,.83,z,.16,.045,.16)
 box('wall',0,0,-3.16,4.71,.57,3.94)
 hall(0,.57,-3.13,3.94,2.26,2 if theme=="xuchang" else 3,True)
 if theme=="xuchang":
  for side in [-1,1]:
   box('wall',side*1.34,0,1.6,.53,.48,.53)
   box('red',side*1.34,.48,1.6,.29,1.87,.29)
   roof(side*1.34,2.35,1.6,.92,.92,.53,'jade')
 box('water',0,.031,7.09,13,.025,.59)
 for side in [-1,1]:
  box('wall',side*3.73,.04,7.46,5.93,.11,.14)
  for i in range(15):
   box('wall',side*(1.+i*.386),.065,7.46,.095,.22,.095)
  box('dark',side*1.22,1.26,6.98,.035,1.09,.035)
  box('plum',side*1.22,1.61,6.98,.21,.67,.037)
  box('gold',side*1.22,2.23,6.98,.24,.047,.044)
  for j in range(6):
   h=.026+.125*sin(pi*j/5)
   box('wall',side*.725,h,6.55+j*.248,.062,.37,.062)
   box('wall',side*.725,h+.31,6.55+j*.248,.054,.057,.255)
 for j in range(11):
  box('wall',0,.026+.125*sin(pi*j/10),6.55+j*.124,1.48,.1,.125)
 export(theme+('_far' if far else ''))
