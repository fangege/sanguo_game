"""Generate two self-contained skinned GLBs. Run from tools/art-gallery."""
from math import sin, cos, pi
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
import wilds as w

V = np.array
tau = 2*pi
xyz = [1,2,0]   # z up authoring space -> glTF y up

def smooth(a,b,v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)

class Medium(w.Model):
    medium = True
    def __init__(self):
        super().__init__()
        self.ranges = {}
        self.transforms = []
    def pose(self, *args):
        super().pose(*args)
        if args:
            self.transforms.append((self.rotation.copy(), self.offset.copy()))
    def add(self, mat, p, f, color):
        who = len(self.transforms) if np.any(self.offset) else 0
        self.ranges.setdefault(mat,[]).append(np.full(np.size(p)//3,who))
        super().add(mat,p,f,color)

class Rig:
    def __init__(self, tree):
        self.tree=tree
        self.pivots={}
        self.parents={}
        self.add('Root',[0,0,0])
        self.add('Grass',[0,0,0])
        if tree:
            self.add('Trunk',[0,0,.65])
            for i in range(8):
                self.add('Bough'+str(i),[0,0,1.53],'Trunk')
            self.clips=[('林间微风',6),('阵风',5)]
        else:
            for j,(A,b) in enumerate(w.model.transforms):
                prefix=['Bay','Grey'][j]
                def bone(name,p,parent=''):
                    self.add(prefix+name,V(p)@A+b,prefix+parent if parent else 'Root')
                bone('Ribs',[0,0,.89])
                bone('Neck',[.58,0,1.33 if j else 1.37])
                bone('Poll',[1.448,0,.588] if j else [1.023,0,1.943],'Neck')
                bone('Dock',[-.88,0,1.49])
                bone('Tail',[-1.135,0,1.08],'Dock')
                bone('Tip',[-1.192,0,.624],'Tail')
            self.clips=[('悠闲放牧',8),('抬头张望',5),('低头采食',5),('甩尾驱蝇',4)]
    def add(self,name,position,parent='Root'):
        self.pivots[name]=V(position,dtype=float)
        self.parents[name]=parent
    def weights(self,model,name):
        p=np.concatenate(model.groups[name][0])
        x,y,z=p.T
        n=len(p)
        weights=np.zeros((n,len(self.pivots)))
        keys=list(self.pivots)
        def assign(bone,value,mask=slice(None)):
            weights[mask,keys.index(bone)]=value
        if name in (w.grass,w.flowers):
            assign('Grass',smooth(0,.27,z))
        elif self.tree:
            gain=smooth(.74,3.8,z)
            outer=smooth(.32,1.95,np.hypot(x,y)+np.maximum(0,z-2.85)*.64)
            sector=(np.arctan2(y,x)*8/tau)%8
            for i in range(8):
                part=np.maximum(0,1-abs((sector-i+4)%8-4))
                assign('Bough'+str(i),gain*outer*part)
            assign('Trunk',gain*(1-outer))
        else:
            who=np.concatenate(model.ranges[name])
            for j,(A,b) in enumerate(model.transforms):
                prefix=['Bay','Grey'][j]
                rows=who==j+1
                px,py,pz=((p[rows]-b)@np.linalg.inv(A)).T
                # Protect the fetlocks and front legs from the descending neck.
                if j:
                    neck=smooth(.56,1.12,px)*smooth(.69,.96,pz)+smooth(.97,1.23,px)*(1-smooth(.69,.96,pz))
                    poll=smooth(1.13,1.415,px-.24*(pz-.58))
                else:
                    neck=smooth(1.29,1.87,pz+.45*(px-.49))
                    poll=smooth(.79,1.06,px+.18*(pz-1.82))
                if name==w.eye:
                    neck=poll=np.ones_like(px)
                tail=(px<-.69)&(name in (w.mane,w.flax))
                if name in (w.mane,w.flax):
                    neck[tail]=0
                    a=smooth(1.29,.87,pz)
                    btm=smooth(.87,.41,pz)
                    assign(prefix+'Dock',tail*(1-a),rows)
                    assign(prefix+'Tail',tail*(a-btm),rows)
                    assign(prefix+'Tip',tail*btm,rows)
                assign(prefix+'Neck',neck*(1-poll),rows)
                assign(prefix+'Poll',neck*poll,rows)
                if name in (w.bay,w.grey):
                    assign(prefix+'Ribs',(1-neck)*smooth(.83,1.20,pz)*smooth(.72,.26,abs(px)),rows)
        weights[:,0]=np.maximum(0,1-weights.sum(axis=1))
        assert np.allclose(weights.sum(axis=1),1) and np.all(weights>=-1e-8)
        ix=np.argsort(-weights,axis=1)[:,:4]
        values=np.take_along_axis(weights,ix,axis=1)
        assert np.allclose(values.sum(axis=1),1)
        return ix.astype('u1'), values.astype('<f4')
    def wind(self,clip,t):
        strength=(1.86 if clip==1 else 1) if self.tree else .54
        wave=sin(2*t)+.47*sin(3*t-.6)+.19*sin(7*t)
        yield 'Grass','translation',V([.056*wave,.023*sin(3*t),0])*strength
        if not self.tree:
            return
        yield 'Trunk','rotation',V([.48*sin(t),1.28*wave,.51*cos(t)])*strength
        for i in range(8):
            lag=.23*cos(i*tau/8)
            flicker=sin(5*t-i*.51)+.43*sin(8*t+i)
            yield 'Bough'+str(i),'rotation',V([
                1.33*sin(3*t+i*.52),2.27*sin(2*t-.55-lag)+.94*flicker,
                1.34*sin(t+.7*i)+.6*flicker])*strength
    def horses(self,clip,t):
        for j,(A,b) in enumerate(w.model.transforms):
            prefix=['Bay','Grey'][j]
            def orient(angle):
                return V(angle)@A/np.linalg.norm(A[0])
            breath=sin(t*(3 if clip==0 else 2)+j*2.35)
            yield prefix+'Ribs','scale',V([1+.007*breath,1+.033*breath,1+.022*breath])
            # Use world-aligned small chest expansion, never scale the legs.
            if j:
                peak=((1-cos(t-.48))*.5)**3
                lift=[18,27,6,3][clip]*peak
                chew=(1+sin((9 if clip==0 else 6)*t))*.5
                neck=[0,-lift-.22-1.8*chew,4.2*sin(2*t-.6)]
                head=[2.5*sin(3*t),.31*lift+2.6*(chew-.5),3.7*sin(3*t+.47)]
            else:
                scan=[12,21,6,4][clip]
                nod=[10,4,19,4][clip]*((1-cos(2*t+.45))*.5)**2
                neck=[1.4*sin(2*t),nod-2.55*sin(t),.47*scan*sin(t+.4)]
                head=[3.6*sin(2*t),nod*.64+3.1*sin(3*t+.86),scan*sin(t)]
            yield prefix+'Neck','rotation',orient(neck)
            yield prefix+'Poll','rotation',orient(head)
            for k,part in enumerate(['Dock','Tail','Tip']):
                q=t-j*1.83-k*.177
                swish=sin(3*q+.3)*(.34+.66*(.5+.5*cos(q))**2)+.18*sin(5*q)
                force=[1,.72,.68,1.47][clip]
                yield prefix+part,'rotation',orient([
                    swish*[18,19,18][k]*force,3.9*(1+sin(2*q))*force,3.1*sin(3*q)])
    def export(self,model,g,put):
        keys=list(self.pivots)
        start=len(g['nodes'])
        ids={key:start+i for i,key in enumerate(keys)}
        for i,name in enumerate(model.groups):
            if name in (w.rock,w.wood,'rope',w.hoof):
                continue
            ix,weight=self.weights(model,name)
            attrs=g['meshes'][i]['primitives'][0]['attributes']
            attrs.update(JOINTS_0=put(ix,'VEC4',5121),WEIGHTS_0=put(weight,'VEC4',5126))
            g['nodes'][i]['skin']=0
        g['scenes'][0]['nodes'].append(start)
        inv=np.tile(np.eye(4),(len(keys),1,1)).astype('<f4')
        for i,key in enumerate(keys):
            # glTF stores inverse bind matrices column major.
            inv[i,3,:3]=-self.pivots[key][xyz]
            node={'name':key,'translation':(self.pivots[key]-self.pivots[self.parents[key]])[xyz].tolist()}
            kids=[ids[k] for k in keys[1:] if self.parents[k]==key]
            if kids:
                node['children']=kids
            g['nodes'].append(node)
        g['skins']=[dict(joints=list(ids.values()),skeleton=start,inverseBindMatrices=put(inv,'MAT4',5126))]
        g['animations']=[]
        for clip,(title,duration) in enumerate(self.clips):
            times=np.linspace(0,duration,duration*24+1,dtype='<f4')
            clock=put(times,'SCALAR',5126,min=[0],max=[duration])
            samplers,channels=[],[]
            tracks={}
            for time in times:
                phase=float(time)/duration*tau
                for generator in ([self.wind] if self.tree else [self.wind,self.horses]):
                    for key,path,value in generator(clip,phase):
                        tracks.setdefault((key,path),[]).append(value[xyz])
            for (key,path),data in tracks.items():
                values=V(data)
                if path=='rotation':
                    values=Rotation.from_rotvec(np.deg2rad(values)).as_quat()
                values[-1]=values[0]
                out=put(values.astype('<f4'),'VEC4' if path=='rotation' else 'VEC3',5126)
                channels.append(dict(sampler=len(samplers),target=dict(node=ids[key],path=path)))
                samplers.append(dict(input=clock,output=out,interpolation='LINEAR'))
            g['animations'].append(dict(name=title,samplers=samplers,channels=channels))

if __name__=='__main__':
    Path('assets').mkdir(exist_ok=True)
    for seed,fn in [(45,w.tree),(46,w.meadow)]:
        w.random.seed(seed)
        w.model=Medium()
        fn()
        w.model.write('ENV-0'+str(seed+2),Rig(seed==45))
