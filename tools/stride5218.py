"""Verify the private roster against the final baked animation atlases.
Usage: python tools/stride5218.py GLB_DIRECTORY [--exe WINDOWS_EXE]
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import numpy as np
from figurines5216 import read
from motion5200 import MESH


def check(k, source, fetch):
    data=fetch(f'medium_{k}_motion.bin')
    off=4+struct.unpack_from('<I',data)[0]
    info=json.loads(data[4:off])
    path=source/f'HEX-0{43+k}.glb'
    assert info['source']==hashlib.sha256(path.read_bytes()).hexdigest()
    n=info['joints']
    count=len(info['clips'])
    assert info['steps']==50 and n==[9,9,8,8,18,18,11][k]
    matrices=np.frombuffer(data,'<f4',count*51*n*12,off).reshape(count,51,n,3,4)
    off+=matrices.nbytes
    assert np.isfinite(matrices).all()
    assert np.max(abs(matrices[1,0]-matrices[1,-1]))<1.e-5
    # Game stores its animation texture at half precision and linearly
    # interpolates between rows. Sample each row and its half interval.
    q=matrices.astype('f2').astype('f4')
    atlas=np.zeros((count,101,n,3,4),'f4')
    atlas[:,::2]=q
    atlas[:,1::2]=.5*(q[:,1:]+q[:,:-1])
    for level in ['near','far']:
        buf=fetch(f'medium_{k}_{level}.bin')
        magic,num,ic=struct.unpack_from('<4sII',buf)
        assert magic==b'ERA1' and num==struct.unpack_from('<I',data,off)[0]
        xyz=np.frombuffer(buf,'<f4',3*num,12).reshape(num,3)
        f=np.frombuffer(buf,'<i4',ic,12+36*num).reshape(-1,3)
        rig=np.frombuffer(data,'u1',num*3,off+4).reshape(num,3)
        off+=4+3*num
        assert rig[:,:2].max()<n and f.max()<num and f.min()>=0
        if level=='near':
            _,_,ms=read(43+k,source)
            attr=lambda name: np.concatenate([m[name] for m in ms])
            assert np.array_equal(xyz,attr('POSITION'))
            assert np.array_equal(rig[:,:2],attr('JOINTS_0')[:,:2])
            assert np.max(abs(rig[:,2]/255-attr('WEIGHTS_0')[:,1]))<.002
            assert np.allclose(attr('WEIGHTS_0').sum(axis=1),1)
            inspect(k,'glb',xyz,f,rig[:,:2],attr('WEIGHTS_0')[:,1],matrices)
        inspect(k,level,xyz,f,rig[:,:2],rig[:,2].astype('f4')/255,atlas)
    assert off==len(data)
    return count


def inspect(k,level,v,f,j,w,atlas):
    # Uniform rigid elements have the same transform at both edge endpoints.
    # Measure every deformable edge, including seams and blended vertices.
    edges=np.sort(np.column_stack((f.ravel(),np.roll(f,1,1).ravel())),axis=1)
    a,b=np.unique(edges,axis=0).T
    mask=(j[a,0]!=j[b,0])|(w[a]>0)|(w[b]>0)
    a,b=a[mask],b[mask]
    # The two catapult elastic cords deliberately span frame and moving lever.
    if k==6:
        cords=(j[a,0]==1)&(j[b,0]==1)&(v[a,2]<-.9)&(v[b,2]<-.9)&(w[a]+w[b]>0)
        a,b=a[~cords],b[~cords]
    mat=atlas.reshape(-1,atlas.shape[2],3,4).transpose(1,0,2,3)
    def pose(ids):
        pts=np.column_stack([v[ids],np.ones(len(ids),'f4')])
        proj=lambda column:np.einsum('itxy,iy->itx',mat[j[ids,column]],pts)
        t=w[ids,None,None]
        return proj(0)*(1-t)+proj(1)*t
    longest=0.
    for i in range(0,len(a),768):
        x,y=a[i:i+768],b[i:i+768]
        delta=np.linalg.norm(pose(x)-pose(y),axis=2)-np.linalg.norm(v[x]-v[y],axis=1)[:,None]
        assert np.isfinite(delta).all()
        longest=max(longest,float(delta.max()))
    print(k+43,level,'max edge gain',round(longest,5),flush=True)
    assert longest<.13
    if k in (4,5):
        spans=[]
        for hoof in range(14,18):
            take=np.flatnonzero(j[:,0]==hoof)
            ids=take[v[take,1]<.12]
            assert len(ids)>=3 and np.all(w[ids]==0)
            assert np.ptp(v[ids,2])<.24
            # Verify rigid shoe size under all tracks, including texture interpolation.
            r=mat[hoof,:,:,:3]
            singular=np.linalg.svd(r,compute_uv=False)
            assert np.max(abs(singular-1))<.012
            y=pose(ids)[:,:,1].min(axis=0).reshape(atlas.shape[:2])
            run=y[1]
            assert -.015<run.min()<.025 and run.max()>.095
            spans.append(run)
            if level!='far':
                assert y[0].max()<.002 and y[1].min()>-.002
                assert y[5 if k==4 else 2].min()>-.002
        for l,r in ((0,2),(1,3)):
            assert np.max(abs(np.roll(spans[l][:-1],(len(spans[l])-1)//2)-spans[r][:-1]))<(.035 if level=='far' else .002)
    else:
        for shin in ([4,6] if k<4 else [5,6,9,10]):
            ids=np.flatnonzero((j[:,0]==shin)&(v[:,1]<.14))
            assert len(ids)>2 and np.all(w[ids]==0)
            y=pose(ids)[:,:,1].min(axis=0).reshape(atlas.shape[:2])[1]
            assert -.025<y.min()<.03 and y.max()>.07


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('--exe',type=Path)
    args=parser.parse_args()
    if args.exe:
        from repack5911 import entries
        raw=args.exe.read_bytes()
        size,magic=struct.unpack_from('<Q4s',raw,len(raw)-12)
        assert magic==b'GDPC'
        files=entries(raw[-size-12:-12])
        fetch=lambda name: files['game/themes/'+name]
    else:
        fetch=lambda name: (MESH/name).read_bytes()
    total=sum(check(k,args.source,fetch) for k in range(7))
    assert total==42
    print('PASS',total,'clips',total*51,'GLB samples',total*101*2,'game near/far samples')
