"""Generate skinned glTF 2.0 and the Godot crowd texture from the same tracks.
Run after bake5199.py. Requires Python, numpy, scipy. Input: original 1.9.4 GLBs.
"""
import os
import argparse, hashlib, json, math, struct
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation, Slerp
from scipy.spatial import cKDTree

MESH=Path(__file__).resolve().parents[1]/'game/themes'
TAU=2*math.pi
N=50
ATTACK=['挥锤','盾击','突刺','射击','挥刀','冲锋','发射']
WALK=['行走','行军','行军','行军','奔跑','奔跑','移动']
EXTRA=[[],[('举盾',1.3)],[('架枪',1.25)],[('瞄准',1.35),('装填',1.25)],[('冲锋',.98)],[('压枪',1.3)],[('装填',1.6)]]
def clips(k):
    return [('待机',2.4),(WALK[k],.64 if k in (4,5) else 1.2 if k==6 else .84),
            (ATTACK[k],[.8,.84,.86,1.02,.98,.98,1.22][k]),('受击',.42),
            ('损毁' if k==6 else '倒地',1.1)]+EXTRA[k]

def mesh(k,level):
    b=(MESH/f'medium_{k}_{level}.bin').read_bytes()
    n=struct.unpack_from('<I',b,4)[0]
    return (np.frombuffer(b,'<f4',3*n,12).reshape(-1,3),
            np.frombuffer(b,'<f4',2*n,12+28*n).reshape(-1,2)[:,0].astype(int))

def skeleton(k,v,t):
    # Rest positions in model space. Paired grip for weapons held by both hands.
    names=[]; parents=[]; pivots=[]
    j=np.zeros((len(v),2),'u1')
    w=np.zeros(len(v))
    x,y,z=v.T
    def bone(name,parent,pivot):
        names.append(name);parents.append(parent);pivots.append(pivot)
        return len(names)-1
    def bind(mask,b,alternate=0,a=0.):
        j[mask,0]=b;j[mask,1]=alternate
        w[mask]=np.broadcast_to(a,len(x))[mask].clip(0,1)
    bone('Root',-1,[0,0,0])
    if k<4:
        body=bone('Spine',0,[0,.91,0])
        head=bone('Head',body,[0,1.48,0])
        bind(t!=1,body,0,(.99-y)/.30)
        bind((y>1.47)&(t==0)&(abs(x)<.325),head,body,(1.59-y)/.12)
        for side,s in enumerate([-1,1]):
            leg=bone(['LeftThigh','RightThigh'][side],0,[.13*s,.86,0])
            shin=bone(['LeftShin','RightShin'][side],leg,[.15*s,.49,.12*s])
            mask=(x*s>0)&((t==1)|((y<.82)&(abs(x)<.27)&(abs(z)<.28)&(t==0)))
            bind(mask,leg,0,(y-.73)/.14)
            bind(mask&(y<.56),shin,leg,(y-.43)/.13)
        weapon=bone('Weapon',body,[0,1.315,0])
        bind(t==2,weapon)
        if k<2:
            arm=bone('OffHand',body,[.23,1.315,0])
            bind((t==2)&((x>0) if not k else ((z>.38)&(x>-.215))|(x>.10)),arm)
    elif k<6:
        body=bone('Saddle',0,[0,1.26,0])
        rider=bone('Rider',body,[0,1.72,-.05])
        neck=bone('Neck',body,[0,1.5,.57])
        tail=bone('Tail',body,[0,1.52,-1.01])
        bind(y>=0,body)
        bind((y>1.68)&(z<.62),rider,body,(1.91-y)/.23)
        bind((z>.55)&(y>1.31),neck,body,(.81-z)/.26)
        bind((z<-1.01)&(y<1.74),tail,body,(z+1.28)/.27)
        for a,s in enumerate([-1,1]):
            for b,d in enumerate([1,-1]):
                suffix=str(2*a+b)
                thigh=bone('Leg'+suffix,body,[.19*s,1.20,.67*d])
                shin=bone('Pastern'+suffix,thigh,[.19*s,.67,.74*d])
                mask=(x*s>0)&(z*d>.31)&(y<1.22)&(z>-1.09)&(abs(x)<.37)
                bind(mask,thigh,body,(y-.93)/.29)
                bind(mask&(y<.755),shin,thigh,(y-.55)/.205)
        hand=bone('Weapon',rider,[-.493,2.132,.316] if k==5 else [-.5,2.13,.43])
        bind(t==2,hand)
    else:
        arm=bone('Lever',0,[0,.786,-.174])
        stone=bone('Stone',arm,[0,2.519,-1.294])
        bind(t==3,arm);bind(t==4,stone);bind(t==7,arm,0,(2.08-y)/1.38)
        for a,s in enumerate([-1,1]):
            wheel=bone('Wheel'+str(a),0,[0,.402,.809 if s>0 else -.763])
            bind((t==5)&(z*s>0),wheel)
            torso=bone('Loader'+str(a),0,[1.284*s,.86,-s*.32])
            bind((t==6)&(x*s>0),torso,0,(1.-y)/.48)
            for b,d in enumerate([-1,1]):
                foot=bone('CrewLeg'+str(2*a+b),0,[1.284*s,.76,-s*.32])
                mask=(t==6)&(x*s>0)&(y<.82)&((.505*(x-1.284*s)-.862*s*(z+.32*s))*d>0)
                bind(mask,foot,0,(y-.52)/.30)
    return names,parents,np.array(pivots,float),j,w

def smooth(a,b,t):
    p=min(1.,max(0.,(t-a)/(b-a)))
    return p*p*(3-2*p)

def pose(k,label,u,names):
    moves=np.zeros((len(names),3));angles=moves.copy();scales=moves.copy()+1
    def key(name,rx=0.,ry=0.,rz=0.,x=0.,y=0.,z=0.):
        i=names.index(name);angles[i]=rx,ry,rz;moves[i]=x,y,z
    idle=label=='待机';walk=label==WALK[k];hit=label=='受击'
    dead=label in ('倒地','损毁')
    attack=label==ATTACK[k] or label=='冲锋'
    wave=math.sin(u*TAU);pulse=math.sin(u*math.pi)**2
    breath=wave if idle else 0.
    fall=smooth(.08,.78,u) if dead else 0.
    recoil=(smooth(0,.17,u)-smooth(.21,1,u)) if hit else 0.
    impact=.5 if k>=4 else .48
    swing=(smooth(impact-.23,impact,u)-smooth(impact+.08,.94,u)
           -.33*(smooth(.0,.16,u)-smooth(.16,.34,u))) if attack else 0.
    hold=(smooth(0.,.28,u)-smooth(.74,1.,u)) if label in ('架枪','举盾','瞄准','压枪') else 0.
    load=pulse if label=='装填' else 0.
    if k<4:
        stride=wave if walk else 0.
        if k==3 and attack:
            swing=(smooth(0,.115,u)-smooth(.18,.31,u))-.31*(smooth(.12,.17,u)-smooth(.18,.39,u))
            load=smooth(.38,.64,u)-smooth(.66,.99,u)
        key('Root',-1.49*fall,0,.1*fall,y=.048*abs(stride)+.168*fall,z=-.17*fall)
        key('Spine',.028*breath+.104*swing-.225*recoil+.22*load,
            .085*stride+[-.30,.28,.1,-.14][k]*swing,.04*stride,
            y=.016*breath-.08*fall,z=.06*swing-.08*recoil)
        key('Head',-.024*breath+.11*recoil-.032*swing,.125*breath-.045*stride)
        for side,s in enumerate([-1,1]):
            bend=max(0.,-s*math.cos(u*TAU)) if walk else 0.
            key(['LeftThigh','RightThigh'][side],s*.43*stride-.21*bend-.23*fall)
            key(['LeftShin','RightShin'][side],.58*bend+.34*fall)
        a=[.87,-.28,.74,-.22][k]*swing
        key('Weapon',a+(.50 if k==2 else -.23)*hold+.32*load+.018*breath+.09*stride,
            -.28*swing if k==0 else -.14*load,z=.115*swing if k==2 else .025*swing)
        if k<2:key('OffHand',-.18*swing-.37*hold-.17*stride,z=.086*swing+.085*hold)
    elif k<6:
        weight=1. if walk else (smooth(0,.15,u)-smooth(.77,1,u)) if attack else 0.
        dash=k==4 and label=='冲锋'
        phase=u*TAU*(3 if dash else 2 if attack else 1)
        cycle=math.sin(phase)*weight
        key('Root',0,0,1.51*fall,y=.38*fall)
        key('Saddle',.046*cycle+.013*breath,y=.066*abs(cycle)+.011*breath)
        key('Rider',(.26 if dash else .12)*swing+.087*cycle-.23*recoil+.025*breath+.10*hold,
            -.24*swing if k==4 else .045*breath,y=.046*abs(cycle))
        key('Neck',.096*cycle-.12*recoil+.061*breath+.09*swing,.064*breath)
        key('Tail',-.09*cycle,.19*wave*(1-fall))
        for i in range(4):
            sign=1 if i in (0,3) else -1
            bend=max(0.,sign*math.cos(phase))*weight
            key('Leg'+str(i),sign*cycle*.42-.15*bend)
            key('Pastern'+str(i),bend*(.56 if i%2==0 else -.46))
        key('Weapon',(.41 if dash else .48 if k==5 else .95)*swing+.50*hold+.041*cycle,
            -.38*swing if dash else .17*swing if k==4 else 0.,-.26*swing if k==4 else 0.)
    else:
        push=(smooth(.035,.18,u)-smooth(.25,.73,u)) if attack else 0.
        key('Root',-.125*recoil,0,.42*fall,y=.049*recoil+.015*breath)
        key('Lever',1.2*push-.20*load+.64*fall+.024*breath)
        if attack:
            size=1-.999*(smooth(.18,.2,u)-smooth(.79,.95,u))
            scales[names.index('Stone')]=size
        if load:key('Stone',y=.16*load)
        for i,s in enumerate([-1,1]):
            key('Wheel'+str(i),TAU*u if walk else 0.)
            key('Loader'+str(i),.24*load-.16*push+.045*breath+.55*fall,
                .20*load*s,.24*load*s+.065*wave*(1-fall))
            for b,d in enumerate([-1,1]):
                key('CrewLeg'+str(i*2+b),d*.45*wave if walk else 0.)
    return moves,Rotation.from_euler('xyz',angles).as_quat(),scales

class File:
    def __init__(self,raw):
        size=struct.unpack_from('<I',raw,12)[0]
        self.g=json.loads(raw[20:20+size]);self.b=bytearray(raw[28+size:])
    def get(self,i):
        a=self.g['accessors'][i];view=self.g['bufferViews'][a['bufferView']]
        cols={'VEC3':3,'VEC4':4,'SCALAR':1,'MAT4':16}[a['type']]
        f=np.dtype({5126:'<f4',5121:'u1'}[a['componentType']])
        return np.ndarray((a['count'],cols),dtype=f,buffer=self.b,
            offset=view.get('byteOffset',0)+a.get('byteOffset',0),strides=(view.get('byteStride',f.itemsize*cols),f.itemsize)).copy()
    def add(self,val,typ,byte=False,index=False):
        a=np.asarray(val,dtype='u1' if byte else '<u2' if index else '<f4')
        raw=a.tobytes()
        view={'buffer':0,'byteOffset':len(self.b),'byteLength':len(raw)}
        self.b+=raw+bytes(-len(raw)%4)
        item={'bufferView':len(self.g['bufferViews']),'count':len(a),'componentType':5121 if byte else 5123 if index else 5126,'type':typ}
        if typ=='SCALAR':item.update(min=[float(a.min())],max=[float(a.max())])
        self.g['bufferViews'].append(view);self.g['accessors'].append(item)
        return len(self.g['accessors'])-1
    def save(self,path):
        self.g['buffers'][0]['byteLength']=len(self.b)
        data=json.dumps(self.g,ensure_ascii=False,separators=(',',':')).encode()
        data+=b' '*(-len(data)%4)
        path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(data)+len(self.b),len(data),b'JSON')+data+struct.pack('<I4s',len(self.b),b'BIN\0')+self.b)

def animate(k,src,path):
    file=File(src.read_bytes());g=file.g
    assert not g.get('skins') and len(g['nodes'])==3
    v,t=mesh(k,'near')
    names,parents,pivots,j,w=skeleton(k,v,t)
    first=0
    for i,model in enumerate(g['meshes']):
        g['nodes'][i]['skin']=0
        a=model['primitives'][0]['attributes']
        pos=file.get(a['POSITION']);last=first+len(pos)
        assert np.allclose(pos,v[first:last])
        a['JOINTS_0']=file.add(np.pad(j[first:last],((0,0),(0,2))),'VEC4',True)
        a['WEIGHTS_0']=file.add(np.column_stack((1-w,w,w*0,w*0))[first:last],'VEC4')
        first=last
    assert first==len(v)
    write_tracks(file,k,path,names,parents,pivots,pose)

def write_tracks(file,k,path,names,parents,pivots,sample):
    g=file.g
    start=len(g['nodes'])
    rest=[]
    for i,name in enumerate(names):
        parent=parents[i]
        offset=pivots[i]-(pivots[parent] if parent>=0 else 0)
        rest.append(offset)
        node={'name':name,'translation':offset.tolist()}
        if parent>=0:g['nodes'][parent+start].setdefault('children',[]).append(i+start)
        g['nodes'].append(node)
    g['scenes'][0]['nodes'].append(start)
    inv=np.tile(np.eye(4),(len(names),1,1))
    inv[:,3,:3]=-pivots
    g['skins']=[{'name':'HeroEra','inverseBindMatrices':file.add(inv,'MAT4'),'skeleton':start,'joints':list(range(start,start+len(names)))}]
    g['animations']=[]
    for label,duration in clips(k):
        steps=N
        anim={'name':label,'channels':[],'samplers':[]}
        times=file.add(np.linspace(0,duration,steps+1),'SCALAR')
        trans,rot,scale=[np.stack(z) for z in zip(*(sample(k,label,u,names) for u in np.linspace(0,1,steps+1)))]
        trans+=np.array(rest)[None,:,:]
        for kind,values,typ in [('rotation',rot,'VEC4'),('translation',trans,'VEC3'),('scale',scale,'VEC3')]:
            for i in range(len(names)):
                data=values[:,i,:]
                if np.ptp(data,axis=0).max()<1e-7:continue
                anim['channels'].append({'sampler':len(anim['samplers']),'target':{'node':start+i,'path':kind}})
                anim['samplers'].append({'input':times,'output':file.add(data,typ),'interpolation':'LINEAR'})
        assert anim['channels']
        g['animations'].append(anim)
    file.save(path)

def bake(k,path):
    # Re-read the standard glTF tracks. Renderers never reimplement the choreography.
    raw=path.read_bytes()
    f=File(raw);g=f.g;skin=g['skins'][0];ids=skin['joints']
    parents={i:node for node in ids for i in g['nodes'][node].get('children',[])}
    inv=f.get(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    def attr(key):
        return np.concatenate([f.get(m['primitives'][0]['attributes'][key]) for m in g['meshes']])
    v=attr('POSITION');j=attr('JOINTS_0');w=attr('WEIGHTS_0')
    assert np.allclose(w.sum(axis=1),1.) and not w[:,2:].any() and j.max()<len(ids)
    atlas=[];meta=[]
    for anim in g['animations']:
        duration=g['accessors'][anim['samplers'][0]['input']]['max'][0]
        meta.append([anim['name'],duration])
        samples=np.linspace(0,duration,N+1)
        r=np.tile(np.eye(3),(N+1,len(ids),1,1))
        p=np.tile([g['nodes'][node]['translation'] for node in ids],(N+1,1,1)).astype(float)
        s=np.ones_like(p)
        for channel in anim['channels']:
            a=anim['samplers'][channel['sampler']]
            node=ids.index(channel['target']['node']);kind=channel['target']['path']
            times=f.get(a['input']).ravel()
            data=f.get(a['output'])
            if kind=='rotation':
                r[:,node]=Slerp(times,Rotation.from_quat(data))(samples).as_matrix()
            else:
                dest=p if kind=='translation' else s
                for h in range(3):dest[:,node,h]=np.interp(samples,times,data[:,h])
        glob=np.tile(np.eye(4),(N+1,len(ids),1,1))
        glob[:,:,:3,:3]=r*s[:,:,None,:]
        glob[:,:,:3,3]=p
        for i,node in enumerate(ids):
            if node in parents:glob[:,i]=glob[:,ids.index(parents[node])]@glob[:,i]
        world=glob@inv
        assert np.isfinite(world).all()
        atlas.append(world[:,:,:3,:].astype('<f4'))
    header=json.dumps(dict(source=hashlib.sha256(raw).hexdigest(),clips=meta,steps=N,joints=len(ids)),ensure_ascii=False).encode()
    out=struct.pack('<I',len(header))+header+np.stack(atlas).tobytes()
    for level in ('near','far'):
        pos,t=mesh(k,level)
        if level=='near':
            assert np.array_equal(pos,v)
            ix=np.arange(len(pos))
        else:
            ix=np.zeros(len(pos),int)
            if os.environ.get('LOD_CACHE'):
                from scipy.sparse import coo_matrix
                from scipy.sparse.csgraph import connected_components
                raw_near=(MESH/f'medium_{k}_near.bin').read_bytes()
                fidx=np.frombuffer(raw_near,'<i4',offset=12+len(v)*36).reshape(-1,3)
                edges=(fidx.ravel(),np.roll(fidx,1,axis=1).ravel())
                _,islands=connected_components(coo_matrix((np.ones(len(edges[0])),edges),shape=(len(v),len(v))),directed=False)
                roots=np.load(Path(os.environ['LOD_CACHE'])/f'{k}.npy')
                assert len(roots)==len(pos) and roots.min()>=0 and roots.max()<len(v)
                tags=islands
                t=islands[roots]
            else:
                tags=mesh(k,'near')[1]
            for tag in np.unique(t):
                bank=np.flatnonzero(tags==tag)
                ix[t==tag]=bank[cKDTree(v[bank]).query(pos[t==tag])[1]]
        out+=struct.pack('<I',len(ix))+np.column_stack([j[ix,0],j[ix,1],np.round(w[ix,1]*255)]).astype('u1').tobytes()
    (MESH/f'medium_{k}_motion.bin').write_bytes(out)
    print(path.name,len(raw),len(ids),'bones',len(meta),[x[0] for x in meta])

if __name__=='__main__':
    args=argparse.ArgumentParser()
    args.add_argument('source',type=Path)
    args.add_argument('destination',type=Path)
    args.add_argument('--bake-only',action='store_true')
    opt=args.parse_args()
    opt.destination.mkdir(exist_ok=True,parents=True)
    for k in range(7):
        dst=opt.destination/('HEX-%03d.glb'%(43+k))
        if not opt.bake_only:animate(k,opt.source/dst.name,dst)
        bake(k,dst)
