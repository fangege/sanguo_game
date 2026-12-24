"""Rebind the masked V1.12.0 GLBs. All coordinates in model space, +Z forward.
python tools/gait5218.py ORIGINALS OUTPUT
"""
import argparse
from math import acos, atan2, cos, hypot, pi, sin
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
import figurines5216 as geo
import motion5200 as motion

# shoulder/hip, carpus/hock, fetlock. Shapes and joint axes share a rest frame.
def leg(i):
    x = -.19 if i < 2 else .19
    z = [.66,.70,.655] if i%2==0 else [-.69,-.835,-.79]
    return np.column_stack(([x]*3,[1.14,.61,.15],z))


def bind(m,ix,b,alt=0,weight=0.):
    w=np.clip(np.broadcast_to(weight,(len(ix),)),0.,1.)
    m['JOINTS_0'][ix]=[b,alt,0,0]
    m['WEIGHTS_0'][ix]=np.column_stack([1-w,w,np.zeros((len(ix),2))])


def infantry(m):
    for ix in geo.groups(m):
        v=m['POSITION'][ix]
        x,y,z=v.mean(0)
        if v[:,1].min()>.84 or not np.isin(m['JOINTS_0'][ix,0],[3,4,5,6]).any():
            continue
        # A hem spanning both legs belongs to the pelvis, never to opposite knees.
        if np.ptp(v[:,0])>.39:
            bind(m,ix,0,1,(v[:,1]-.65)/.32)
            continue
        thigh=3 if x<0 else 5
        if v[:,1].max()<.47:
            bind(m,ix,thigh+1)
        elif v[:,1].max()<.64:
            bind(m,ix,thigh+1,thigh,(v[:,1]-.43)/.14)
        else:
            bind(m,ix,thigh,0,(v[:,1]-.68)/.20)


def crew(m):
    for ix in geo.groups(m):
        v=m['POSITION'][ix]
        x,y,z=v.mean(0)
        if not np.isin(m['JOINTS_0'][ix,0],[4,5,6,8,9,10]).any():
            continue
        body=4 if x<0 else 8
        if y>.76 or np.ptp(v[:,0])>.42:
            bind(m,ix,body,0,(v[:,1]-.66)/.25 if y<.85 else 0.)
        else:
            # Signed distance along the local lateral axis, evaluated once per
            # connected piece. The two loaders face different directions.
            side=-1 if x<0 else 1
            lateral=.505*(x-1.284*side)+.862*side*(z+.32*side)
            bind(m,ix,body+(1 if lateral<0 else 2),0,(v[:,1]-.53)/.30)


def append(m,a):
    a['f']=a['f']+len(m['POSITION'])
    return {key:np.concatenate([arr,a[key]]) for key,arr in m.items()}


def subset(m,keep):
    f=m['f']
    result={key:a[keep] for key,a in m.items() if key!='f'}
    result['f']=(np.cumsum(keep)-1)[f[keep[f].all(axis=1)]]
    return result


def new_leg(i,color):
    # Muscle bellies, cannon, fetlock and short pastern above the rigid shoe.
    p=leg(i)
    g=geo.Geo()
    front=i%2==0
    rings=[(.077, .066,.075,.037),(.118,.068,.074,.016),(.15,.076,.079,.002),
           (.195,.071,.073,-.006),(.26,.055,.062,-.005),(.42,.056,.068,0),
           (.535,.069,.08,0),(.585,.082,.094,0),(.625,.085,.096,0),
           (.665,.081,.093,0),(.73,.087,.101,.01),(.82,.112,.133,.013),
           (.92,.132,.158,0),(1.04,.151,.174,0),(1.145,.133,.148,0),
           (1.218,.088,.103,0),(1.25,0,0,0)]
    rows=[]
    for y,rx,rz,shift in rings:
        z=np.interp(y,p[::-1,1],p[::-1,2])+shift
        if not front and y>.68:
            t=min(1,(y-.68)/.23)
            rz+=.060*t
            rx+=.024*t
            z+=.054*sin(pi*min(1,(y-.68)/.4))
        rows.append([g.pt(p[0,0]+rx*sin(a),y,z+rz*cos(a),color)
                     for a in np.arange(12)*pi/6])
    g.grid(rows,loop=True)
    v,n,c,f=g.geo()
    a=dict(POSITION=v,NORMAL=n,COLOR_0=c,_DYE=c.copy(),f=f,
           JOINTS_0=np.zeros((len(v),4),'u1'),WEIGHTS_0=np.zeros((len(v),4)))
    y=v[:,1]
    for mask,b,alt,w in [(y>.81,5+2*i,1,(y-.84)/.34),
                         ((y<=.81)&(y>.32),6+2*i,5+2*i,(y-.53)/.16),
                         (y<=.32,14+i,6+2*i,(y-.12)/.095)]:
        bind(a,np.flatnonzero(mask),b,alt,w[mask])
    return a


def horse(m,mi):
    v=m['POSITION']
    keep=np.ones(len(v),bool)
    pieces=[]
    for ix in geo.groups(m):
        pos=v[ix];x,y,z=pos.mean(0)
        low=pos.min(0);high=pos.max(0)
        if low[1]<.1 and high[1]>2:
            color=m['COLOR_0'][ix[0]]
            # At this level the belly and all four limbs are separate islands.
            # Keep the belly, close only the four openings under the shoulder/hip.
            bind(m,ix,1)
            neck=ix[(pos[:,2]>.54)&(pos[:,1]>1.31)]
            bind(m,neck,3,1,np.maximum((.84-v[neck,2])/.30,(1.66-v[neck,1])/.35))
            below=np.zeros(len(v),bool)
            below[ix[pos[:,1]<.915]]=True
            for nodes in geo.groups(subset(m,below)):
                ids=np.flatnonzero(below)[nodes]
                if abs(v[ids,2].mean())>.42:
                    keep[ids]=False
            continue
        if high[1]<.55 and abs(x)<.3 and abs(z)>.38:
            keep[ix]=False
            if x<0 and z>0:
                # Use the flat hoof, coronet and shoe as one rigid assembly.
                for i in range(4):
                    a=subset(m,np.isin(np.arange(len(v)),ix))
                    a['POSITION']+=leg(i)[2]-[-.19,.15,.745]
                    bind(a,np.arange(len(ix)),14+i)
                    pieces.append(a)
            continue
        ids=m['JOINTS_0'][ix,0]
        if low[2]<-1.45 and high[1]<1.62:
            bind(m,ix,4,1,(pos[:,2]+1.30)/.29)
        elif low[2]<-1.45 and high[1]>1.62:
            bind(m,ix,2)  # cloak and its trim, including the trailing edge
        elif 13 in ids:
            bind(m,ix,13)
        elif high[1]<1.32 or low[1]<1.15 or (z<0 and y<1.64):
            bind(m,ix,1)
        elif 3 in ids and 2 in ids:
            # Reins and mane near the rider. Avoid a discontinuous neck boundary.
            bind(m,ix,3,2,(.77-pos[:,2])/.48)
        elif 3 in ids:
            bind(m,ix,3,1,np.maximum((.84-pos[:,2])/.34,(1.66-pos[:,1])/.35))
        elif 4 in ids or np.any((ids>=5)&(ids<=12)):
            bind(m,ix,1)
    f=m['f']
    mixed=f[np.sum(~keep[f],axis=1)==1]
    # Each old leg terminates inside the new rounded muscle. Close its cut rim.
    if mi==0:
        for i in range(4):
            pivot=leg(i)[0]
            part=mixed[(v[mixed,0].mean(1)*pivot[0]>0)&(v[mixed,2].mean(1)*pivot[2]>0)]
            rim=np.array([(t[(j+1)%3],t[(j+2)%3]) for t in part
                          for j in range(3) if not keep[t[j]]])
            assert len(rim)>=6 and set(rim[:,0])==set(rim[:,1])
            # Draw the old, asymmetric shoulder edge inside the new muscle.
            edge_ids=np.unique(rim)
            v[edge_ids,2]=pivot[2]+.31*(v[edge_ids,2]-pivot[2])
            v[edge_ids,0]=pivot[0]+.62*(v[edge_ids,0]-pivot[0])
            center=int(rim[0,0])
            cap=np.column_stack([rim,np.full(len(rim),center)])
            cap=cap[(rim!=center).all(axis=1)]
            m['f']=np.concatenate([m['f'],cap])
            pieces.append(new_leg(i,color))
    m=subset(m,keep)
    for piece in pieces:
        m=append(m,piece)
    return m


def gait(k,label,u,names):
    move,q,sc=motion.pose(k,label,u,names)
    if k not in (4,5):
        return move,q,sc
    run=label=='奔跑'
    attack=label in ('冲锋','挥刀')
    if not run and not attack:
        # Keep all four feet planted during breathing and weapon preparation.
        move[1]=0
        q[1]=[0,0,0,1]
        return move,q,sc
    power=1. if run else motion.smooth(0,.14,u)-motion.smooth(.82,1,u)
    charge=label=='冲锋'
    cycle=u*(1 if run else 2)
    # Trot in diagonal pairs. In a charge the trailing hind lands first, the
    # second hind and the opposite fore follow, then the leading fore.
    offsets=[0,.5,.5,0] if not charge else [.34,0,.18,.16]
    stance=.45 if not charge else .32
    travel=.29 if not charge else .36
    phase=[(cycle-a)%1 for a in offsets]
    swell=cos(4*pi*(cycle-stance/2))
    bob=(-.029+.027*swell) if not charge else (-.047-.034*sin(2*pi*(cycle+.015)))
    move[1,1]=bob*power
    q[1]=[0,0,0,1]
    move[2,1]=(.018-.02*swell)*power
    for i,t in enumerate(phase):
        p=leg(i)
        # Solve on the sagittal plane, with opposite bend directions at the
        # carpus and hock. Flat support during stance and a rolling toe at lift.
        d=1 if i%2==0 else -1
        if t<stance:
            dz=travel*(1-2*t/stance)
            lift=pitch=0.
        else:
            a=(t-stance)/(1-stance)
            # cubic Hermite return with matched velocity at lift and touchdown
            v=-2*travel*(1-stance)/stance
            dz=travel*(2*a*a*(3-2*a)-1)+v*a*(1-a)*(1-2*a)
            arch=sin(pi*a)**2
            lift=(.238 if d==1 else .185)*arch*(1.22 if charge else 1.)
            pitch=(.49+.28*cos(pi*a))*arch
        dy=p[0,1]-p[2,1]+move[1,1]-lift*power
        dz=p[2,2]-p[0,2]+dz*power
        l,r=np.linalg.norm(np.diff(p,axis=0),axis=1)
        length=hypot(dy,dz)
        # Slight shoulder travel for an extended stance, never lengthen the bone.
        adjust=max(0.,dy-(max(.001,(l+r-.0001)**2-dz*dz))**.5)
        move[5+2*i,1]=-adjust
        dy-=adjust
        length=hypot(dy,dz)
        theta=atan2(dz,dy)
        a=theta+d*acos(np.clip((l*l+length**2-r*r)/(2*l*length),-1,1))
        b=theta-d*acos(np.clip((r*r+length**2-l*l)/(2*r*length),-1,1))
        ra,rb=[atan2(z,-y) for _,y,z in np.diff(p,axis=0)]
        upper,lower=ra-a,rb-b
        q[[5+2*i,6+2*i,14+i]]=Rotation.from_euler('x',[[upper],[lower-upper],[pitch*power-lower]]).as_quat()
    return move,q,sc


def stepper(k,pivots,ms):
    """Offset each leg from its own boot sole so a stride cannot sink the foot."""
    if k in (4,5):
        return gait
    soles={}
    for j in ([4,6] if k<4 else [5,6,9,10]):
        shoe=np.concatenate([m['POSITION'][(m['JOINTS_0'][:,0]==j)&
                             (m['POSITION'][:,1]<.14)] for m in ms])
        assert len(shoe)>10
        soles[j]=shoe
        if k==6:
            pivots[j,[0,2]]=shoe[:,[0,2]].mean(axis=0)

    def sample(k,label,u,names):
        move,q,scale=motion.pose(k,label,u,names)
        if label!=motion.WALK[k]:
            return move,q,scale
        if k<4:
            move[0,1]=.016*cos(2*pi*u)**2
        for j,sole in soles.items():
            root=j-1 if k<4 else j
            if k<4:
                points=Rotation.from_quat(q[j]).apply(sole-pivots[j])+pivots[j]
                swing=(1 if j==4 else -1)*cos(2*pi*u)
            else:
                points=sole
                swing=(1 if j in (5,9) else -1)*cos(2*pi*u)
            y=Rotation.from_quat(q[root]).apply(points-pivots[root])[:,1]+pivots[root,1]
            move[root,1]=.093*max(0.,swing)**2-y.min()-move[0,1]
        return move,q,scale
    return sample


def build(k,src,dest):
    file=motion.File(src.read_bytes())
    g=file.g
    _,_,ms=geo.read(k+43,src.parent)
    assert len(ms)==3
    ids=g['skins'][0]['joints']
    names=[g['nodes'][i]['name'] for i in ids]
    parents=[next((j for j,n in enumerate(ids) if i in g['nodes'][n].get('children',[])),-1) for i in ids]
    pivots=-file.get(g['skins'][0]['inverseBindMatrices']).reshape(-1,4,4)[:,3,:3].copy()
    if k in (4,5):
        assert len(ids)==14
        for i in range(4):
            pivots[5+2*i:7+2*i]=leg(i)[:2]
            parents.append(6+2*i)
            names.append('Hoof'+str(i))
        pivots=np.vstack([pivots]+[leg(i)[2] for i in range(4)])
    file.b=bytearray()
    g['nodes']=g['nodes'][:3]
    g['scenes'][0]['nodes']=[0,1,2]
    g['accessors']=[]
    g['bufferViews']=[]
    total=0
    for mi,m in enumerate(ms):
        if k<4:
            infantry(m)
        elif k in (4,5):
            m=horse(m,mi)
        else:
            crew(m)
        prim=g['meshes'][mi]['primitives'][0]
        for key in prim['attributes']:
            val=m[key]
            idx=file.add(val,'VEC'+str(val.shape[1]),key=='JOINTS_0')
            prim['attributes'][key]=idx
            if key=='POSITION':
                g['accessors'][idx].update(min=val.min(0).tolist(),max=val.max(0).tolist())
        assert 0<=m['f'].min() and m['f'].max()<len(m['POSITION'])<65536
        total+=len(m['f'])
        prim['indices']=file.add(m['f'].ravel(),'SCALAR',index=True)
    motion.write_tracks(file,k,dest,names,parents,pivots,stepper(k,pivots,ms))
    print(src.name,total)


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('original',type=Path)
    parser.add_argument('dest',type=Path)
    opt=parser.parse_args()
    assert opt.dest.resolve()!=opt.original.resolve()
    opt.dest.mkdir(exist_ok=True,parents=True)
    for k in range(7):
        path=f'HEX-0{43+k}.glb'
        build(k,opt.original/path,opt.dest/path)
