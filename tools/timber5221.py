"""Apply a selectively mapped timber finish to private V1.12.1 HEX-049.
Requires Node 24, Python, NumPy and SciPy. Preserve topology and rig ordering.
"""
from pathlib import Path
import argparse
import hashlib
import json
import struct
import subprocess
import numpy as np
from scipy.spatial import cKDTree
from figurines5216 import groups, read
from motion5200 import File


def timber(m):
    p=m['POSITION']
    uv=np.full((len(p),2),(.5,.025),dtype='<f4')
    parts=[]
    for ix in groups(m):
        v=p[ix]
        center=v.mean(0)
        x,y,z=center
        # The winding cord, ties, crew and leather share wood dye IDs.
        # Select by geometry as well as base colour.
        if abs(x)>1 or y>2.38:
            continue
        c=m['COLOR_0'][ix[0]]
        key=np.rint((1.055*c**(1/2.4)-.055)*255).clip(0,255).astype('u1').tobytes().hex()
        extent=np.ptp(v,axis=0)
        beam=key=='88412b' and extent.max()>.81
        boards=key in ('854228','be8650') and extent[2]>2
        brace=key=='be8650' and extent[1]>1 and len(ix)>12
        if not (beam or boards or brace):
            continue
        # A longitudinal coordinate and oblique cross-section work for both
        # faces of a beam without splitting shared bevel vertices.
        basis=np.linalg.svd(v-center,full_matrices=False)[2]
        axis=basis[0]
        if axis[np.abs(axis).argmax()]<0:
            axis=-axis
        across=basis[1]*.81+basis[2]*.59
        projection=np.stack((axis/3.12,across/1.04),axis=1)
        local=(v-center)@projection
        room=np.array([.94,.84])-np.ptp(local,axis=0)
        assert room.min()>0
        shift=np.array([.03,.115])-local.min(0)+room*np.mod(np.array([.619,.391])*(len(parts)+1),1)
        uv[ix]=local+shift
        parts.append((ix,center,projection,shift))
    assert len(parts)==19,len(parts)
    return uv,parts


def material(src,target):
    g,d,ms=read(49,src.parent)
    assert not g.get('textures') and len(ms)==3
    uv,parts=timber(ms[0])
    f=File(src.read_bytes())
    g=f.g
    prim=g['meshes'][0]['primitives'][0]
    prim['attributes']['TEXCOORD_0']=f.add(uv,'VEC2')
    mat=g['materials'][prim['material']]
    assert mat['name']=='Horse & Leather'
    mat['name']='Timber and fittings'
    mat['extras']={'vertexDyeDetail':True}
    pbr=mat['pbrMetallicRoughness']
    pbr.update(roughnessFactor=1.,baseColorTexture={'index':0},metallicRoughnessTexture={'index':1})
    mat['normalTexture']={'index':2,'scale':.76}
    g['images']=[]
    g['textures']=[]
    g['samplers']=[dict(wrapS=33071,wrapT=33071,minFilter=9987,magFilter=9729)]
    data=subprocess.check_output(['node',str(Path(__file__).with_suffix('.mjs'))])
    for i,name in enumerate(('Grain','Roughness','Fibres')):
        n=struct.unpack_from('>I',data)[0]
        png=data[4:4+n]
        data=data[4+n:]
        if i==0:
            grain=png
        assert png[:4]==b'\x89PNG'
        g['images'].append(dict(name=name,bufferView=len(g['bufferViews']),mimeType='image/png'))
        g['textures'].append(dict(source=i,sampler=0))
        g['bufferViews'].append(dict(buffer=0,byteOffset=len(f.b),byteLength=n))
        f.b+=png+bytes(-n%4)
    assert not data
    f.save(target)
    return ms,uv,parts,grain


def bake(ms,uv,parts,grain,target,game):
    # Match each simplified connected island to its own source beam. UVs
    # follow the undeformed geometry so the grain moves with the throwing arm.
    original=np.concatenate([m['POSITION'] for m in ms])
    part_ids=np.zeros(len(original),dtype=int)
    for i,(ix,*_) in enumerate(parts,1):
        part_ids[ix]=i
    result=bytearray(struct.pack('<4sI',b'OAK1',len(grain))+grain)
    for level in ('near','far'):
        raw=(game/f'medium_6_{level}.bin').read_bytes()
        n=struct.unpack_from('<I',raw,4)[0]
        v=np.frombuffer(raw,'<f4',3*n,12).reshape(-1,3)
        u=np.zeros((n,2),'<f4')
        if level=='near':
            assert np.array_equal(original,v)
            u[:len(uv)]=uv
            u[u[:,1]<.1]=0
        else:
            f=np.frombuffer(raw,'<i4',offset=12+n*36).reshape(-1,3)
            nearest=part_ids[cKDTree(original).query(v)[1]]
            for ix in groups(dict(POSITION=v,f=f)):
                code=np.bincount(nearest[ix]).argmax()
                if not code or len(ix)<3:
                    continue
                _,center,projection,shift=parts[code-1]
                u[ix]=np.clip((v[ix]-center)@projection+shift,[.01,.10],[.99,.99])
        print(level,n,'timber vertices',np.count_nonzero(u[:,1]))
        assert np.count_nonzero(u[:,1])>0
        result+=struct.pack('<I',n)+u.tobytes()
    (game/'medium_timber.bin').write_bytes(result)
    # Only the embedded GLB provenance changes. Keep all original skin samples.
    motion=game/'medium_6_motion.bin'
    b=motion.read_bytes()
    h=json.loads(b[4:4+struct.unpack_from('<I',b)[0]])
    assert b.count(h['source'].encode())==1
    motion.write_bytes(b.replace(h['source'].encode(),hashlib.sha256(target.read_bytes()).hexdigest().encode()))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('target',type=Path)
    parser.add_argument('meshes',type=Path)
    args=parser.parse_args()
    assert args.source.name==args.target.name=='HEX-049.glb' and args.source.resolve()!=args.target.resolve()
    bake(*material(args.source,args.target),args.target,args.meshes)
