"""blender -b -t 4 --python-exit-code 1 -P tools/bake5199.py -- /path/to/final
Bake local, private HEX-043..049 files into two runtime meshes per role.
"""
from pathlib import Path
import json
import os
import struct
import sys

import bpy
import numpy as np


def components(faces, count):
    # Assign one pivot per connected part, keeping trim and both sides of a blade together.
    roots = np.arange(count)
    for _ in range(count):
        old = roots.copy()
        low = roots[faces].min(axis=1)
        np.minimum.at(roots, faces.ravel(), np.repeat(low, 3))
        roots = roots[roots]
        if np.array_equal(old, roots):
            break
    return roots


def rig(k, part):
    low, high = part.min(axis=0), part.max(axis=0)
    x,y,z = (high+low)*.5
    if k == 6:
        if .22<abs(x)<.39 and low[2]<-1.1 and high[1]>1.94 and low[1]<.74:
            return 7  # sling stays attached at the frame
        if abs(x)<.23 and z<-.9 and y>2.45:
            return 4 if high[1]>2.73 else 3  # loaded stone / cup
        if high[2]-low[2]<2. and abs(x)<.2 and ((low[2]<-1 and high[1]>1.9) or
                          (abs(y-(.79+(-z-.174)*1.36))<.20 and z<.11)):
            return 3
        if .71<abs(x)<1.05 and y<.84 and abs(z)>.36:
            return 5
        return 6 if abs(x)>.92 else 0
    if k in (4,5):
        if x<-.39 and y>1.68 and (z>.45 or high[2]>1.24 or (k==5 and z<.18 and y<2.03)):
            return 2
        return 0
    if k==2 and x>.32 and z>.035 and y<.8:
        return 2
    if y<.69 and high[1]<1.02 and z<.387 and abs(x)<.32:
        return 1
    if (low[2]>.19 or z>.29 or (abs(x)>.265 and y>.81) or
            (k==2 and high[1]>2.2) or (k==1 and x<-.32)):
        return 2
    return 0


def read(path, k):
    data=path.read_bytes()
    size=struct.unpack_from('<I', data,12)[0]
    scene=json.loads(data[20:20+size])
    assert len(scene['meshes'])==3 and sum('mesh' in n for n in scene['nodes'])==3
    def get(i):
        a=scene['accessors'][i]
        b=scene['bufferViews'][a['bufferView']]
        fmt=np.dtype({5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
        cols=3 if a['type']=='VEC3' else 1
        offset=28+size+b.get('byteOffset',0)+a.get('byteOffset',0)
        return np.ndarray((a['count'],cols),fmt,data,offset,
                          (b.get('byteStride',fmt.itemsize*cols),fmt.itemsize))
    vertices, normals, faces, colors, joints=[],[],[],[],[]
    for mesh in scene['meshes']:
        prim,=mesh['primitives']
        attr=prim['attributes']
        v=get(attr['POSITION'])
        f=get(prim['indices']).astype(np.int32).reshape(-1,3)
        groups=components(f,len(v))
        tag=np.zeros(len(v),np.float32)
        for group in np.unique(groups):
            ids=np.flatnonzero(groups==group)
            tag[ids]=rig(k,v[ids])
        c=get(attr['COLOR_0'])
        rgb=np.round((1.055*c**(1/2.4)-.055)*255).clip(0,255).astype('u1')
        metal=scene['materials'][prim['material']]['pbrMetallicRoughness']['metallicFactor']>.35
        colors.append(np.column_stack([rgb,np.full(len(v),255 if metal else 0,'u1')]))
        joints.append(tag)
        faces.append(f+sum(map(len,vertices)))
        vertices.append(v)
        normals.append(get(attr['NORMAL']))
    return tuple(map(np.concatenate,[vertices,normals,faces,colors,joints]))


def simplify(k,v,n,f,c,j):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m=bpy.data.meshes.new('distant')
    m.from_pydata(v.tolist(),[],f.tolist())
    # Propagate the connected component through simplification. Nearby
    # independent pieces (cloak/tail, legs/cloth) cannot share weights.
    islands=m.attributes.new('source_island','INT','POINT')
    islands.data.foreach_set('value',np.ascontiguousarray(components(f,len(v)),dtype=np.int32))
    obj=bpy.data.objects.new('rank',m)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    palette,indices=np.unique(np.column_stack((c,j)),axis=0,return_inverse=True)
    for i in range(len(palette)):
        m.materials.append(bpy.data.materials.new(str(i)))
    m.polygons.foreach_set('material_index',np.ascontiguousarray(indices.ravel()[f[:,0]],dtype=np.int32))
    d=obj.modifiers.new('Distance','DECIMATE')
    d.ratio=(.14 if k<4 else .19)*min(original[k],len(f))/len(f)
    d.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier=d.name)
    m=obj.data
    if os.environ.get('LOD_CACHE'):
        ids=np.array([item.value for item in m.attributes['source_island'].data])
        np.save(Path(os.environ['LOD_CACHE'])/f'{k}.npy',ids)
    v=np.array([tuple(x.co) for x in m.vertices])
    # Quadric collapse can push a sole below the original support plane.
    v[:,1]=np.maximum(0,v[:,1])
    n=np.array([tuple(x.normal) for x in m.vertices])
    m.calc_loop_triangles()
    f=np.array([tuple(x.vertices) for x in m.loop_triangles])
    keep=np.array([x.material_index for x in m.loop_triangles])
    slots=np.zeros(len(v),dtype=np.int32)
    slots[f.ravel()]=np.repeat(keep,3)
    return v,n,f,palette[slots,:4].astype('u1'),palette[slots,4]


def write(target,data):
    v,n,f,c,j=data
    # UV.x motion group, UV.y strength of the faction paint.
    shades={'bd1232':1.,'245cc1':1.,'680e23':.48,'142c66':.55,'eb2639':1.23}
    uv=np.column_stack((j,[shades.get(bytes(x[:3]).hex(),0.) for x in c]))
    assert uv[:,1].max()>=1 and np.isfinite(v).all() and f.max()<len(v)
    target.write_bytes(struct.pack('<4sII',b'ERA1',len(v),len(f)*3)+v.astype('<f4').tobytes()+
                       n.astype('<f4').tobytes()+c.tobytes()+uv.astype('<f4').tobytes()+
                       f[:,::-1].astype('<i4').tobytes())
    print(target,len(f),np.unique(j,return_counts=True))


original=[15836,18674,16188,15596,21355,24693,27853]
updated=[17826,19516,17788,16956,23125,27279,30949]
masked=[12968,16030,14314,13722,20777,24885,26267]
gait=[12968,16030,14314,13722,21519,25365,26267]
for k,total in enumerate(gait):
    full=read(Path(sys.argv[-1])/('HEX-%03d.glb'%(43+k)),k)
    assert len(full[2]) in (total,original[k],updated[k],masked[k])
    for level,shape in [('near',full),('far',simplify(k,*full))]:
        write(Path('game/themes')/('medium_%s_%s.bin'%(k,level)),shape)
