"""Bake the approved house and map GLBs into shared batches. Requires NumPy and ffmpeg."""
import json,struct,sys,gzip,subprocess,hashlib
from pathlib import Path
import numpy as np
def read(file):
 d=Path(file).read_bytes();l=struct.unpack_from('<I',d,12)[0]
 return json.loads(d[20:20+l]),d[28+l:]
def block(idx):
 v=src['bufferViews'][idx];i=v.get('byteOffset',0);return data[i:i+v['byteLength']]
def attribute(i):
 a=src['accessors'][i];d=block(a['bufferView'])
 return np.frombuffer(d,{5121:'u1',5125:'<u4',5126:'<f4'}[a['componentType']]).reshape(a['count'],-1)
def push(seq,obj):
 seq.append(obj);return len(seq)-1
def view(d,**kw):
 offset=len(buf);buf.extend(d);buf.extend(b'\0'*(-len(buf)%4));return push(g['bufferViews'],dict(buffer=0,byteOffset=offset,byteLength=len(d),**kw))
def acc(a,k=5126,pos=False):
 a=np.array(a,dtype={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[k])
 r=dict(bufferView=view(a.tobytes(),target=34963 if k in [5123,5125] else 34962),componentType=k,count=len(a),type={1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4'}[a.reshape(len(a),-1).shape[1]])
 if pos:r.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
 if k==5121:r['normalized']=True
 return push(g['accessors'],r)
def mesh(name,attrs,idx,mat):
 prim=dict(attributes=attrs,indices=acc(idx,5123 if idx.max()<65536 else 5125),material=mat)
 g['scenes'][0]['nodes'].append(push(g['nodes'],dict(name=name,mesh=push(g['meshes'],dict(name=name,primitives=[prim])))))
 print(name,len(idx)//3)
src,data=read(sys.argv[1]);buf=bytearray()
g=dict(asset={'version':'2.0'},scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],accessors=[],bufferViews=[],images=[],textures=src['textures'],materials=src['materials'][:2])
if 'samplers' in src:g['samplers']=src['samplers']
for im,w,q in zip(src['images'],[896,1536,1536,768],[5,5,6,9]):
 raw=block(im['bufferView'])
 pic=subprocess.run(['ffmpeg','-loglevel','error','-i','pipe:0','-vf',f'scale={w}:-2:flags=lanczos','-pix_fmt','yuvj444p','-q:v',str(q),'-c:v','mjpeg','-f','image2','pipe:1'],input=raw,capture_output=True,check=True).stdout
 print(im.get('name'),len(pic));g['images'].append(dict(mimeType='image/jpeg',bufferView=view(pic)))
for variant,file in zip(['Near187','Middle187'],sys.argv[1:3]):
 src,data=read(file);rows=[];inds=[];count=0
 for node in src['nodes']:
  m=src['meshes'][node['mesh']];p=m['primitives'][0];attrs=p['attributes'];idx=attribute(p['indices']).reshape(-1)
  if p['material']==1:
   if variant=='Near187':mesh('Clay187',{k:acc(attribute(v),pos=k=='POSITION') for k,v in attrs.items()},idx,1)
   continue
  factor=src['materials'][p['material']]['pbrMetallicRoughness'].get('baseColorFactor',[1,1,1,1])
  pos=attribute(attrs['POSITION'])+np.array(node.get('translation',[0,0,0]))
  rows.append(np.column_stack([pos.round(3),attribute(attrs['TEXCOORD_0']).round(5),np.round(attribute(attrs['COLOR_0'])*factor)]))
  inds.append(idx+count);count+=len(pos)
 points=np.vstack(rows)[np.concatenate(inds)]
 uniq,indices=np.unique(points,axis=0,return_inverse=True)
 print(uniq[:,:3].min(axis=0),uniq[:,:3].max(axis=0),len(uniq))
 mesh(variant,dict(POSITION=acc(uniq[:,:3],pos=True),TEXCOORD_0=acc(uniq[:,3:5]),COLOR_0=acc(uniq[:,5:],5121)),indices.reshape(-1),0)
g['buffers']=[dict(byteLength=len(buf))];j=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode();j+=b' '*(-len(j)%4)
d=struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(buf),len(j),b'JSON')+j+struct.pack('<I4s',len(buf),b'BIN\0')+buf
Path(sys.argv[3]).write_bytes(d);z=gzip.compress(d,7,mtime=0);Path(sys.argv[3]+'.gz').write_bytes(z)
print(len(d),len(z),hashlib.sha256(d).hexdigest(),hashlib.sha256(z).hexdigest())
