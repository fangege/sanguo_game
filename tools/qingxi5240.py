"""Bake SCENE-001 geometry from gallery V1.19.0. Usage: python tools/qingxi5240.py ../gallery/tools/art-gallery"""
import sys, struct
from pathlib import Path
import numpy as np
sys.path.insert(0,str(Path(sys.argv[1])/'atelier'/'valley'))
import land as v
# Use local placement on a level patch. The game places the trees on its own
# hex terrain, so don't include the sample's foot trees or its river cut.
v.gap=lambda x,z:0
v.loc=lambda x,z,dy=0:np.array([x,dy,z])
v.rng.seed(5240)
props=[]
def finish(name):
    rows,triangles=[],[]
    offset=0
    for part,(ps,fs,cs,uv,n) in v.batches.items():
        p=np.concatenate(ps)
        f=np.concatenate(fs)
        a,b,d=p[f].transpose(1,0,2)
        fn=np.cross(b-a,d-a)
        good=np.linalg.norm(fn,axis=1)>1.e-9
        f,fn=f[good],fn[good]
        normals=np.zeros_like(p)
        for k in range(3):np.add.at(normals,f[:,k],fn)
        normals[np.linalg.norm(normals,axis=1)<1e-10]=v.up
        normals=v.norm(normals)
        col=np.clip(np.concatenate(cs)/255,0,1)
        mask={'Karst':0,'Wood':.25,'Canopy':.5,'Bamboo':.75,'Bloom':1}[part]
        rows.append(np.column_stack([p,normals,col,np.full(n,mask),np.zeros((n,2))]))
        triangles.append(f[:,::-1]+offset)
        offset+=n
        # Foliage fringe kept thin on large cliff meshes. UV is a corner
        # offset; the vertex shader faces these small leaf clusters to the eye.
        if part=='Canopy':
            idx=np.arange(0,n,5 if name.startswith('peak') else 2)
            quad=np.repeat(idx,4)
            w=.35 if name.startswith('peak') else .245
            corners=np.tile([[-w,-w],[w,-w],[w,w],[-w,w]],(len(idx),1))
            rows.append(np.column_stack([p[quad],normals[quad],col[quad],np.full(len(quad),.5),corners]))
            triangles.append((np.arange(len(idx))[:,None]*4+offset+np.array([0,2,1,0,3,2])).reshape(-1,3))
            offset+=len(quad)
    data=np.concatenate(rows).astype('<f4')
    faces=np.concatenate(triangles).astype('<i4')
    assert np.isfinite(data).all() and faces.max()<len(data)
    props.append(struct.pack('<II',len(data),faces.size)+data.tobytes()+faces.tobytes())
    print(name,len(data),len(faces))
    v.batches.clear()

for i,(rx,rz,h,lean) in enumerate([(6,5.25,15,-.98),(6.4,4.78,13.2,1.5),(5.4,5.6,16.3,.52)]):
    v.mountain(0,0,rx,rz,h,lean,i)
    finish('peak'+str(i))
for i in range(3):
    v.tree(np.zeros(3),3.7)
    finish('tree'+str(i))
v.thicket(0,0,4)
finish('bamboo')
for j in range(4):
    v.rock(v.ring(j*2.4)*.52,.83-j*.128)
finish('rock')
for i in range(14):
    p=v.ring(i*2.4)*(.12+i*.044)
    t=p+v.up*v.r(.18,.56)
    v.stick(p-.08*v.up,t,.024,.016,v.c('789e39'),'Bamboo',3)
    v.clump(t,[.115,.102,.107],v.c('ff9ea9' if i%4 else 'ffedca'),'Bloom',9)
finish('bloom')
for i in range(26):
    a=v.ring(i*2.4)
    p=a*v.r(.02,.53)-v.up*.09
    q=p+a*v.r(.05,.24)+v.up*v.r(.27,.65)
    v.add('Bamboo',[p-a*.06,p+v.ring(i*2.4+1.6)*.11,q],[[0,1,2]],v.c(v.pick(['98c443','76ac44','bfce59'])))
finish('grasses')
Path('game/hex/qingxi.bin').write_bytes(b'QX01'+struct.pack('<I',len(props))+b''.join(props))
