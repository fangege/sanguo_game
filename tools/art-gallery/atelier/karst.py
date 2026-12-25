"""Deterministic medium-detail karst peaks for the private gallery (ENV-049..054).
Run in tools/art-gallery. Coordinates are z-up until the shared GLB writer.
The reference informs the silhouettes, exposed limestone and vegetation layout;
all meshes and colors are generated from scratch, with no reference pixels embedded.
"""
from pathlib import Path
from math import sin, cos, pi, exp
import argparse, random, json, struct, io
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
import numpy as np
import wilds as w

V=np.array
UP=V([0.,0.,1.])
TAU=2*pi
ROCK='Base · 风化石灰岩'
CROWN='Leaf · 峰顶阔叶林'
VINE='Leaf · 崖缝灌木'
FOOT='Grass · 山脚灌丛'
# Stable dye keys retain shading and match the gallery's palette implementation.
w.dyes.update({ROCK:'737b80',CROWN:'328c27',VINE:'3a8528',FOOT:'426d32'})

def foliage_atlas():
 # Four irregular broadleaf sprays; procedural grayscale detail + alpha, no photo source.
 # 2px gutters and inset UVs prevent inter-tile bleeding.
 rng=np.random.default_rng(7441); atlas=Image.new('RGBA',(512,512),(255,255,255,0))
 for tile in range(4):
  layer=Image.new('RGBA',(256,256),(255,255,255,0)); d=ImageDraw.Draw(layer)
  center=np.array([128.,128.]); phase=rng.uniform(0,TAU)
  for j in range(18):
   a=j*2.399963+phase; v=np.array([cos(a),sin(a)]); side=np.array([-v[1],v[0]])
   length=rng.uniform(45,105); root=center+v*rng.uniform(0,25)
   dst=root+length*v
   d.line([tuple(root),tuple(dst)],fill=(102,102,102,255),width=2)
   for k in range(12):
    z=(k+.5)/12; mid=root+v*length*z+side*rng.uniform(-15,15)
    for sign in (-1,1):
     direction=v*rng.uniform(.25,.9)+side*sign*rng.uniform(.6,1.3);direction/=np.linalg.norm(direction)
     length2=rng.uniform(7,15); width=length2*rng.uniform(.33,.58); across=np.array([-direction[1],direction[0]])
     start=mid+side*sign*rng.uniform(0,5); tip=start+direction*length2*1.35
     pts=[start,start+direction*length2*.30+across*width,start+direction*length2*.76+across*width*.75,tip,start+direction*length2*.76-across*width*.70,start+direction*length2*.30-across*width]
     tone=int(rng.uniform(135,255)); d.polygon([tuple(pt) for pt in pts],fill=(tone,tone,tone,255))
     d.line([tuple(start),tuple(tip)],fill=(min(255,tone+14),)*3+(255,),width=1)
  # Smaller leaves between branches fill holes without making the sprite a circle.
  for k in range(160):
   a=rng.uniform(0,TAU);r=np.sqrt(rng.random())*(89+9*sin(a*5+phase));xy=center+r*np.array([cos(a),sin(a)])
   L=rng.uniform(4.5,9); v=np.array([cos(a+.5),sin(a+.5)]); side=np.array([-v[1],v[0]])
   tone=int(rng.uniform(154,246));d.polygon([tuple(xy-v*L*.7),tuple(xy+side*L*.48),tuple(xy+v*L),tuple(xy-side*L*.48)],fill=(tone,)*3+(255,))
  # Clear border for bilinear filtering. Keep RGB neutral in transparent pixels.
  d.rectangle((0,0,255,2),fill=(255,255,255,0));d.rectangle((0,253,255,255),fill=(255,255,255,0));d.rectangle((0,0,2,255),fill=(255,255,255,0));d.rectangle((253,0,255,255),fill=(255,255,255,0))
  atlas.paste(layer,((tile%2)*256,(tile//2)*256))
 buf=io.BytesIO();atlas.save(buf,format='PNG',optimize=True);return buf.getvalue()

def limestone_maps():
 # Procedural mineral texture, assembled from multi-scale anisotropic fields.
 rng=np.random.default_rng(34921); W,H=896,768
 def field(x,y):
  a=rng.random((y,x)).astype('float32'); im=Image.fromarray(a,mode='F').resize((W,H),Image.Resampling.BICUBIC)
  return np.array(im)-.5
 b=field(41,10)*.36+field(84,23)*.23+field(29,43)*.19+field(130,100)*.20+field(380,310)*.13+field(W,H)*.10
 # Mineral fractures generally run down the exposed cliff, with small jogs and branches.
 cracks=Image.new('L',(W,H),128);draw=ImageDraw.Draw(cracks)
 for i in range(94):
  x=rng.uniform(0,W);y=rng.uniform(-50,H);length=rng.uniform(35,230); count=int(length/7)+2
  points=[]
  for j in range(count):
   x+=rng.uniform(-4,4)+sin(j*.8+i)*1.3;points.append((x,y+j*7))
  draw.line(points,fill=int(rng.uniform(37,111)),width=int(rng.integers(1,4)))
  if i%4==0:draw.line([(x+3,y+length-80),(x+18,y+length-52),(x+22,y+length-16)],fill=93,width=1)
 frac=(np.array(cracks,dtype=np.float32)-128)/255
 b+=gaussian_filter(frac,.74)*.60
 diffuse=np.clip(.86+b*1.12,.43,1); pix=np.rint(diffuse*255).astype('uint8')
 # Local normal perturbation makes granular streaks read at close range. No directional lighting is baked.
 height=gaussian_filter(b,.72); dy,dx=np.gradient(height);norm=np.dstack((-dx*6,-dy*6,np.ones_like(dx)));norm=w.unit(norm)
 n=np.rint((norm*.5+.5)*255).astype('uint8')
 def jpg(a,quality):
  buf=io.BytesIO();Image.fromarray(a).save(buf,format='JPEG',quality=quality,subsampling=0,optimize=True);return buf.getvalue()
 return jpg(np.repeat(pix[:,:,None],3,axis=2),90),jpg(n,92)

class KarstModel(w.Model):
 def __init__(self):super().__init__();self.uvs={}
 def add_uv(self,mat,p,f,c,uv):
  self.add(mat,p,f,c);self.uvs.setdefault(mat,[]).append(np.array(uv,dtype=np.float32))
 def write(self,key):
  # Standard indexed GLB. The rock uses opaque vertex color, foliage uses one
  # shared alpha-masked atlas and stable dye channels. Do not bake cards as opaque
  # occluders; individual spray colors provide contact shading, live lights add shadow.
  data=bytearray();g=dict(asset=dict(version='2.0',generator='Sanguo / Karst Peaks'),scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],materials=[],accessors=[],bufferViews=[])
  def append(raw):
   idx=len(g['bufferViews']);g['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=len(raw)));data.extend(raw);data.extend(bytes(-len(data)%4));return idx
  def put(a,typ,code,**kw):
   idx=len(g['accessors']);g['accessors'].append(dict(bufferView=append(a.tobytes()),componentType=code,count=len(a),type=typ,**kw));return idx
  atlas=foliage_atlas(); diff,norm=limestone_maps();g['images']=[dict(bufferView=append(im),mimeType='image/png' if i==0 else 'image/jpeg') for i,im in enumerate((atlas,diff,norm))];g['samplers']=[dict(magFilter=9729,minFilter=9987,wrapS=33071,wrapT=33071)];g['textures']=[dict(sampler=0,source=i) for i in range(3)]
  tris=0
  for i,(name,(ps,fs,cs,n)) in enumerate(self.groups.items()):
   p=np.concatenate(ps)[:,[1,2,0]].astype('<f4');f=np.concatenate(fs);c=np.concatenate(cs)
   q=p[f];fn=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]);valid=np.linalg.norm(fn,axis=1)>1.e-10;f,fn=f[valid],fn[valid]
   normals=np.zeros_like(p)
   for j in range(3):np.add.at(normals,f[:,j],fn)
   normals[np.linalg.norm(normals,axis=1)<1.e-12]=[0,1,0];normals=w.unit(normals).astype('<f4')
   col=np.column_stack((np.rint(w.lin(c)*255),np.full(n,255))).astype('u1');dye=np.broadcast_to(w.lin(rgb(w.dyes[name])),p.shape).astype('<f4')
   attrs=dict(POSITION=put(p,'VEC3',5126,min=p.min(0).tolist(),max=p.max(0).tolist()),NORMAL=put(normals,'VEC3',5126),COLOR_0=put(col,'VEC4',5121,normalized=True),_DYE=put(dye,'VEC3',5126))
   material=dict(name=name,doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.97))
   if name in self.uvs:
    attrs['TEXCOORD_0']=put(np.concatenate(self.uvs[name]).astype('<f4'),'VEC2',5126)
    if name==ROCK:
     material['pbrMetallicRoughness']['baseColorTexture']=dict(index=1);material['normalTexture']=dict(index=2,scale=.65)
    else:
     material['pbrMetallicRoughness']['baseColorTexture']=dict(index=0);material['alphaMode']='MASK';material['alphaCutoff']=.39
   idx=put(f.ravel().astype('<u2' if n<65535 else '<u4'),'SCALAR',5123 if n<65535 else 5125)
   g['scenes'][0]['nodes'].append(i);g['nodes'].append(dict(name=name,mesh=i));g['meshes'].append(dict(primitives=[dict(attributes=attrs,indices=idx,material=i)]));g['materials'].append(material);tris+=len(f)
  g['buffers']=[dict(byteLength=len(data))];js=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode();js+=b' '*(-len(js)%4)
  path=Path('assets')/(key+'.glb');path.write_bytes(struct.pack('<4s3I4s',b'glTF',2,28+len(js)+len(data),len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
  print(key,tris,'triangles',len(self.groups),'materials',path.stat().st_size,'bytes')

# height, east-west radius, depth radius, top shift, flank vegetation, seed
SPECS=[
 ('ENV-049','翠屏矮丘',1.25,1.14,.91,(-.03,.05),.47,49013),
 ('ENV-050','叠翠宽峰',2.24,1.24,.88,(-.03,-.39),.47,50109),
 ('ENV-051','云壁立峰',2.77,.91,.80,(.04,-.05),.22,51131),
 ('ENV-052','碧岩圆峰',2.37,.96,.78,(-.13,-.03),.36,52127),
 ('ENV-053','青锋尖峰',2.66,.84,.71,(.05,-.13),.30,53197),
 ('ENV-054','斜翠屏峰',2.51,1.03,.82,(.04,-.29),.35,54169),
]

def unit(a):
 return a/max(np.linalg.norm(a),1e-10)

def rgb(code): return w.rgb(code)
def angle_dist(a,b): return (a-b+pi)%TAU-pi

class Peak:
 def __init__(self,index,spec):
  self.i=index; self.key,self.name,self.H,self.W,self.D,self.shift,self.cover,self.seed=spec
  self.rng=np.random.default_rng(self.seed)
  self.phase=self.rng.uniform(0,TAU,10)
  self.clefts=[(float(a),float(d),float(q),float(k)) for a,d,q,k in zip(
      np.arange(10)*TAU/10+self.rng.uniform(-.17,.17,10),
      self.rng.uniform(.10,.29,10),self.rng.uniform(.055,.15,10),self.rng.uniform(-.22,.22,10))]
  self.levels=np.array([0,.045,.12,.25,.42,.58,.72,.82,.9,.955,.985,1.])
  profiles=[
   [1,.99,.96,.89,.77,.71,.63,.54,.42,.26,.12,0],
   [1,.96,.88,.79,.74,.72,.69,.64,.54,.40,.19,0],
   [1,.95,.81,.76,.76,.75,.73,.68,.59,.44,.22,0],
   [1,.95,.83,.76,.71,.70,.69,.65,.58,.40,.19,0],
   [1,.94,.84,.73,.69,.65,.62,.56,.45,.32,.15,0],
   [1,.96,.84,.73,.69,.68,.72,.66,.54,.37,.17,0],
  ]
  self.profile=profiles[index]
  self.m=KarstModel()
 def pos(self,a,u):
  # Long, subtly meandering fissures alternate with broad stone buttresses.
  r=np.interp(u,self.levels,self.profile)
  p=self.phase
  warp=a+.037*sin(u*7+p[0])+.021*sin(u*18+p[1])
  bulge=(1+.09*sin(warp*3+p[2])+.055*cos(warp*5+p[3])+.036*sin(warp*9+p[4])
         +.039*cos(warp*16+p[5]+u*4)+.018*sin(warp*23+u*19+p[6])+.020*sin(warp*37+u*38+p[0]))
  slots=sum(d*max(0,1-abs(angle_dist(warp,b+k*(u-.5)+.018*sin(u*12+p[7]))/q))**.68
            for b,d,q,k in self.clefts)
  rr=r*(bulge-slots*(.60+.40*sin(pi*u)))
  seam=.025*sin(30*u+1.9*sin(a*3+p[0]))+.017*cos(82*u+a*5)+.009*sin(a*57+u*108)
  rr*=1+seam
  # Shift top and vary the shoulders, including a distinct descending ridge.
  cx=self.shift[0]*u**1.25+.045*sin(pi*u)*sin(p[1]); cy=self.shift[1]*u**1.35
  z=self.H*u
  tilt=(.11 if self.i in (1,5) else .045)*sin(a)*sin(pi*u)**1.4
  z+=self.H*(tilt+.026*sin(pi*u)*sin(3*a+p[3])+.009*sin(u*30+a*5)*sin(pi*u))
  return V([cx+self.D*rr*cos(a),cy+self.W*rr*sin(a),max(0,z)])
 def normal(self,a,u):
  da=self.pos(a+.002,u)-self.pos(a-.002,u)
  du=self.pos(a,min(.9998,u+.002))-self.pos(a,max(0,u-.002))
  return unit(np.cross(da,du))
 def rock_color(self,a,u):
  p=self.phase
  slot=sum(d*exp(-.5*(angle_dist(a,b+k*(u-.5))/q)**2) for b,d,q,k in self.clefts)
  striae=.17*sin(a*22+p[5]+u*5)+.080*sin(a*43+u*14+p[4])
  mineral=.10*sin(a*6+p[0]+u*17)+.078*sin(a*17-u*58+p[3])+.085*sin(a*51+u*101)+.07*sin(a*97-u*179)
  strata=.045*cos(u*48+sin(a*4)*1.5)
  # Grey limestone; dark water streaks and subtly warm weathered shoulders.
  c=rgb('777d83')*(1+striae+mineral+strata-1.7*slot)
  c+=V([3,1,-1])*sin(a*4+p[2]+u*8)+V([-5,-1,3])*(.5+.5*sin(a*9+p[1]))
  return np.clip(c,35,177)
 def rock(self):
  n,h=96,43
  rings=[]; colors=[]; tex=[]
  for j,u in enumerate(np.linspace(0,.992,h)):
   a=np.arange(n+1)*TAU/n+(.5*(j%2))*TAU/n
   rings.append([self.pos(t,u) for t in a]);colors.append([self.rock_color(t,u) for t in a]);tex.extend([[k/n,1-u] for k in range(n+1)])
  rings=np.array(rings);colors=np.array(colors)
  faces=[]; stride=n+1
  for j in range(h-1):
   for k in range(n):
    a=j*stride+k;b=a+1;c=a+stride;d=b+stride
    faces.extend([(a,b,c),(b,d,c)] if j%2==0 else [(a,b,d),(a,d,c)])
  verts=rings.reshape(-1,3);col=colors.reshape(-1,3);count=h*stride
  base=V([[0,0,0],self.pos(0,1)])
  verts=np.vstack([verts,base]);col=np.vstack([col,[78,84,86],[100,110,94]]);tex.extend([[.5,1],[.5,0]])
  for k in range(n):faces.extend([(count,k+1,k),((h-1)*stride+k,(h-1)*stride+k+1,count+1)])
  self.m.add_uv(ROCK,verts,faces,col,tex)
 def lump(self,center,radius,category,brightness=1.,flatten=1.):
  rng=self.rng
  dims=V([radius*rng.uniform(.86,1.20),radius*rng.uniform(.89,1.23),radius*flatten*rng.uniform(.74,1.03)])
  tint={'Leaf · 峰顶阔叶林':rgb('358f25'),'Leaf · 崖缝灌木':rgb('378827'),'Grass · 山脚灌丛':rgb('407d2d')}[category]
  tint=tint*brightness*rng.uniform(.83,1.18)
  points=[];tri=[];cols=[];uv=[];phase=rng.uniform(0,TAU)
  # Many bent, mutually intersecting sprays. No opaque ball at the center.
  N=36 if radius>.12 else 28
  for k in range(N):
   z=2*(k+.5)/N-1; a=phase+k*2.399963+rng.uniform(-.28,.28)
   radial=V([cos(a)*np.sqrt(1-z*z),sin(a)*np.sqrt(1-z*z),z])
   if category==FOOT and z<-.82:continue
   d=rng.uniform(.28,1.02);q=center+radial*dims*d
   normal=unit(radial*.72+UP*.34+rng.normal(0,.35,3))
   t=unit(np.cross(normal,V([0,1,0]) if abs(normal[1])<.9 else V([1,0,0])))
   b=unit(np.cross(normal,t));rot=rng.uniform(0,TAU);long=cos(rot)*t+sin(rot)*b;side=unit(np.cross(normal,long))
   L=radius*rng.uniform(.32,.54);W=L*rng.uniform(.77,1.1)
   # 3x3 bent sheet, even the leaf sprays have non-flat surfaces in side view.
   o=len(points);tile=int(rng.integers(0,4));ox=(tile%2)*.5;oy=(tile//2)*.5
   c=tint*rng.uniform(.70,1.41)*(.80+.27*d+.17*max(0,z));c=np.clip(c,8,232)
   for x,y in [(-1,-1),(1,-1),(1,1),(-1,1),(0,0)]:
    pt=q+side*x*W+long*y*L+normal*(.14-.13*x*x-.11*y*y)*L
    points.append(pt);cols.append(np.clip(c*(.95+.08*(y+1)+.04*rng.random()),0,255));uv.append([ox+.25+x*.242,oy+.25+y*.242])
   tri.extend([(o,o+1,o+4),(o+1,o+2,o+4),(o+2,o+3,o+4),(o+3,o,o+4)])
  self.m.add_uv(category,points,tri,cols,uv)
 def plant(self,a,u,radius,cat,bright=1.,flatten=1.):
  p=self.pos(a,u);n=self.normal(a,u)
  # The root is fixed into a ledge; the foliage is offset only slightly outward.
  center=p+n*radius*.28+UP*radius*.35
  center[2]=max(center[2],radius*.64)
  self.lump(center,radius,cat,bright,flatten)
 def vegetation(self):
  rng=self.rng; W=self.W; H=self.H; spread=(self.W+self.D)/2
  # Top cap: an overlapping stand of varied crowns on every side, with a ragged edge.
  for u,n in [(.74,30),(.80,32),(.86,30),(.916,25),(.965,15),(.988,6)]:
   for j in range(n):
    a=j*TAU/n+rng.uniform(-.16,.16)+u*7
    # Scallop the line, so the forest spills down some faces but exposes others.
    ragged=.04*sin(a*3+self.phase[2])+.025*sin(a*7+self.phase[7])
    level=np.clip(u+ragged*(1 if u<.9 else .38)+rng.uniform(-.022,.025),.69,.99)
    if u==.74 and sin(a*4+self.phase[4])<-.74 and rng.random()<.58:continue
    size=spread*rng.uniform(.099,.153)*(1.08 if u>.9 else 1)
    self.plant(a,level,size,CROWN,rng.uniform(.85,1.20),rng.uniform(.83,1.08))
  self.lump(self.pos(0,1)+UP*spread*.055,spread*.116,CROWN,1.13,.97)
  # Cliff scrub grows in scattered connected ledge patches, rather than a uniform coating.
  for n in range(8+round(18*self.cover)):
   a=rng.uniform(0,TAU);u=rng.uniform(.25,.76)
   if self.i==2 and n%2==0:u=rng.uniform(.51,.76)
   if self.i in (1,5) and sin(a)>.05:u=max(.30,u-.11)
   ncl=4 if n%4 else 6
   for k in range(ncl):
    aa=a+rng.uniform(-.19,.19); uu=np.clip(u+rng.uniform(-.042,.045),.20,.77)
    size=spread*rng.uniform(.064,.112)*(1.15 if self.i in (0,1,3) else .90)
    self.plant(aa,uu,size,VINE,rng.uniform(.79,1.03),rng.uniform(.68,1.04))
  # Dense uneven foot growth follows the ground, leaving breaks in the rock face.
  for j in range(35):
   a=j*TAU/35+rng.uniform(-.15,.15)
   if j%7==3:continue
   u=rng.uniform(.02,.12)
   size=spread*rng.uniform(.095,.145)
   self.plant(a,u,size,FOOT,rng.uniform(.89,1.14),rng.uniform(.72,.98))
   if j%3!=1:self.plant(a+rng.uniform(-.1,.1),u+rng.uniform(.04,.13),size*.83,VINE,.94,.86)
  # Crop invisible lowest tips to the common ground contact plane, not a platform.
  for mat in (CROWN,VINE,FOOT):
   ps=self.m.groups[mat][0]
   for p in ps:p[:,2]=np.maximum(p[:,2],.001)
 def build(self):
  self.rock();self.vegetation();self.m.write(self.key)

if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('ids',nargs='*');args=parser.parse_args()
 Path('assets').mkdir(exist_ok=True)
 for i,spec in enumerate(SPECS):
  if not args.ids or spec[0] in args.ids:Peak(i,spec).build()
