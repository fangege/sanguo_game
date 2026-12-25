"""Generate ENV-045 and ENV-046. Run from tools/art-gallery with numpy, scipy and vtk."""
from pathlib import Path
import json, struct, sys, random, subprocess, tempfile
from math import sin, cos, pi
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator

V = np.array
up = V([0., 0., 1.])
tau = 2*pi
r = random.uniform
pick = random.choice
def ray(a):
    return V([cos(a), sin(a), 0.])
def unit(v):
    return v/np.maximum(1e-10, np.linalg.norm(v, axis=-1, keepdims=True))
def rgb(s):
    return V(list(bytes.fromhex(s)), float)
def curve(keys, n):
    return CubicSpline(np.linspace(0, 1, len(keys)), keys)(np.linspace(0, 1, n))
def lin(c):
    x = np.clip(c/255, 0, 1)
    return np.where(x<.04045, x/12.92, ((x+.055)/1.055)**2.4)

# All generators use x forward, z up. Group geometry by material to batch draw calls.
class Model:
    medium=False
    def __init__(self):
        self.groups = {}
        self.pose()
    def pose(self, x=0, y=0, angle=0, size=1):
        self.rotation = V([ray(angle), ray(angle+pi/2), up])*size
        self.offset = V([x,y,0])
    def add(self, mat, p, f, color):
        p = np.asarray(p).reshape(-1,3)
        c = np.broadcast_to(color, p.shape)
        parts = self.groups.setdefault(mat, [[],[],[],0])
        parts[0].append(p@self.rotation+self.offset)
        parts[1].append(V(f).reshape(-1,3)+parts[3])
        parts[2].append(c)
        parts[3] += len(p)
    def bake(self):
        # Reuse the gallery's view-independent contact bake in z-up space.
        ps,fs=[],[]
        n=0
        for vertices,indices,_,count in self.groups.values():
            ps.append(np.concatenate(vertices))
            fs.append(np.concatenate(indices)+n)
            n+=count
        p=np.concatenate(ps)
        f=np.concatenate(fs).astype('<i4')
        a,b,c=p[f].transpose(1,0,2)
        normals=np.zeros_like(p)
        fn=np.cross(b-a,c-a)
        for j in range(3):
            np.add.at(normals,f[:,j],fn)
        p=(p-(p.min(0)+p.max(0))/2)*(4.5/np.ptp(p,axis=0).max())+up*1.4
        raw=struct.pack('<II',n,len(f))+np.hstack([p,unit(normals)]).astype('<f4').tobytes()+f.tobytes()
        with tempfile.TemporaryDirectory() as folder:
            exe=Path(folder)/'bake'
            subprocess.run(['c++','-O3',Path(__file__).with_name('occlusion.cpp'),'-o',exe],check=True)
            vis=np.frombuffer(subprocess.check_output([exe],input=raw),dtype='<f4')
        offset=0
        for name,(vertices,indices,colors,count) in self.groups.items():
            power=.61 if name in (bark,leaf) else .43
            self.groups[name][2]=[np.concatenate(colors)*vis[offset:offset+count,None]**power]
            offset+=count

    def write(self, key, rig=None):
        self.bake()
        data = bytearray()
        g = dict(asset=dict(version='2.0',generator='Sanguo / Wilds'), scene=0,
                 scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[])
        def put(a, typ, code, **kw):
            idx = len(g['accessors'])
            g['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=a.nbytes))
            g['accessors'].append(dict(bufferView=idx,componentType=code,count=len(a),type=typ,**kw))
            data.extend(a.tobytes())
            data.extend(bytes(-len(data)%4))
            return idx
        count = 0
        for i,(name,(ps,fs,cs,n)) in enumerate(self.groups.items()):
            p = np.concatenate(ps)[:,[1,2,0]]
            f = np.concatenate(fs)
            c = np.concatenate(cs)
            p = (np.round(p*8192)/8192).astype('<f4')
            a,b,d = p[f].transpose(1,0,2)
            fn = np.cross(b-a,d-a)
            valid = np.linalg.norm(fn,axis=1)>1.e-10
            f,fn = f[valid],fn[valid]
            normals = np.zeros_like(p)
            for j in range(3):
                np.add.at(normals,f[:,j],fn)
            normals[np.linalg.norm(normals,axis=1)<1.e-12] = up
            normals = unit(np.round(unit(normals)*512)).astype('<f4')
            dye = np.broadcast_to(lin(rgb(dyes[name])) if name in dyes else V([-1]*3),p.shape)
            if key in ('ENV-045','ENV-047'):
                normals=(np.round(normals*2048)/2048).astype('<f4')
                rgba=np.column_stack((np.rint(lin(c)*255),np.full(n,255))).astype('u1')
            else:
                rgba=np.column_stack((np.rint(lin(c)*65535),np.full(n,65535))).astype('<u2')
            attrs = dict(POSITION=put(p,'VEC3',5126,min=p.min(0).tolist(),max=p.max(0).tolist()),
                         NORMAL=put(normals,'VEC3',5126),
                         COLOR_0=put(rgba,'VEC4',5121 if rgba.itemsize==1 else 5123,normalized=True),
                         _DYE=put(dye.astype('<f4'),'VEC3',5126))
            ix = put(f.ravel().astype('<u2' if n<65535 else '<u4'),'SCALAR',5123 if n<65535 else 5125)
            g['scenes'][0]['nodes'].append(i)
            g['nodes'].append(dict(name=name,mesh=i))
            g['meshes'].append(dict(primitives=[dict(attributes=attrs,indices=ix,material=i)]))
            g['materials'].append(dict(name=name,doubleSided=True,pbrMetallicRoughness=dict(
                metallicFactor=0,roughnessFactor=.28 if '眼眸' in name else .81 if '战马' in name else .94)))
            count += len(f)
        if rig is not None:
            rig.export(self,g,put)
        g['buffers']=[dict(byteLength=len(data))]
        js=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode()
        js+=b' '*(-len(js)%4)
        file=Path('assets')/(key+'.glb')
        file.write_bytes(struct.pack('<4s3I4s',b'glTF',2,28+len(js)+len(data),len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
        print(key, count,'triangles',len(self.groups),'materials',file.stat().st_size,'bytes')

bark,leaf,grass,rock,wood,flowers='Trunk · 裂皮','Leaf · 春梢','Grass · 芒草','Base · 山石','Wood · 围栏','Grass · 花穗'
bay,grey,mane,flax,hoof,eye='战马 · 赤骝','战马 · 青骢','鬃毛 · 墨','鬃毛 · 银灰','蹄角','眼眸'
dyes={bark:'79513a', leaf:'79a342',grass:'979e45',rock:'948975',wood:'93603b',flowers:'f8c64e',
      bay:'a6512a',grey:'bcbcb8',mane:'34252a',flax:'62616a',hoof:'514137'}

def surface(m, rings, colors, closed=True, caps=False, reverse=False):
    if model.medium:
        # Simplify the longitudinal and radial sampling together, before baking.
        l,k,_=rings.shape
        stop=6 if m==bark else 7
        rows=np.rint(np.linspace(0,l-1,min(l,stop))).astype(int)
        sides=min(k, (10 if k>24 else 6 if k>=10 else 4) if m==bark else
                     9 if m==hoof else 7 if m==eye else 5 if m in (bay,grey,wood,rock) else 4)
        cols=np.floor(np.arange(sides)*k/sides).astype(int)
        colors=np.broadcast_to(colors,rings.shape)[rows][:,cols]
        rings=rings[rows][:,cols]
    l,k,_=rings.shape
    a=np.arange((l-1)*k).reshape(-1,k)
    b=np.roll(a,-1,axis=1)
    if not closed:
        a,b=a[:,:-1],b[:,:-1]
    f=np.stack([a,b,a+k,b,b+k,a+k],axis=-1).reshape(-1,3)
    if caps:
        fan=V([[0,i+1,i] for i in range(1,k-1)])
        f=np.vstack([f,fan,fan[:,::-1]+(l-1)*k])
    model.add(m,rings,f[:,::-1] if reverse else f,np.broadcast_to(colors,rings.shape).reshape(-1,3))

def tube(m, points, radii, color, sides=7, ratio=1, axis=None, rough=0, caps=True):
    p=V(points)
    d=unit(np.gradient(p,axis=0))
    if axis is None:
        axis=np.eye(3)[np.argmin(abs(d[0]))]
    u=[]
    for direction in d:
        axis=unit(axis-direction*(axis@direction))
        u.append(axis)
    u=V(u)
    v=np.cross(d,u)
    t=np.arange(sides)*tau/sides
    R=V(radii).reshape(-1,1,1)
    c=V(color).reshape(-1,1,3)
    if rough:
        w=np.arange(len(p))[:,None]
        s=np.sin(t*5+.57*w)+.7*np.sin(t*9-.38*w)+.43*np.sin(t*3+w*.31)
        R=R*(1+rough*s[:,:,None])
        c=c*(1+np.clip(s,-1.6,1.6)[:,:,None]*min(.13,rough*2))
    points=p[:,None,:]+R*(u[:,None,:]*np.cos(t)[None,:,None]+ratio*v[:,None,:]*np.sin(t)[None,:,None])
    surface(m,points,c,caps=caps)

def ell(m,center,radii,c,axes=np.eye(3),n=10,h=7):
    t=V([np.linspace(-1.545,1.545,h)]).T
    a=np.arange(n)*tau/n
    p=np.stack([np.cos(t)*np.cos(a),np.cos(t)*np.sin(a),np.sin(t)+0*a],axis=-1)
    surface(m,center+(p*radii)@axes,c,caps=True)

# Continuous cross sections combined in a narrow-band signed field. No joints
# or hidden primitive ends remain inside the shoulder, throat or legs.
class Field:
    def __init__(self):
        self.scale=.012
        self.origin=V([-1.3,-.5,-.08])
        self.data=np.full((286,85,211),2,np.float32)
    def blend(self,lo,hi,k,dist):
        low=np.maximum(0,np.floor((lo-self.origin)/self.scale).astype(int))
        high=np.minimum(self.data.shape,np.ceil((hi-self.origin)/self.scale).astype(int))
        box=tuple(slice(a,b) for a,b in zip(low,high))
        x=[(v*self.scale+self.origin[i]).astype('f') for i,v in enumerate(np.ogrid[box])]
        old=self.data[box]
        new=dist(*x)
        old[:]=np.minimum(old,new)-np.maximum(k-np.abs(old-new),0)**2/(4*k)
    def ball(self,p,rad,k=.035):
        p=V(p); rad=V(rad)
        self.blend(p-rad-k*2,p+rad+k*2,k,lambda x,y,z:(np.sqrt(((x-p[0])/rad[0])**2+
            ((y-p[1])/rad[1])**2+((z-p[2])/rad[2])**2)-1)*min(rad))
    def loft(self,rows,k,axes=np.eye(3),at=V([0,0,0])):
        a=V(rows)
        shape=PchipInterpolator(a[:,0],a[:,1:])
        lo,hi=a[0,0],a[-1,0]
        centers=at+a[:,:3]@axes
        pad=np.max(a[:,3:],axis=0)@abs(axes[1:])+k*2+.04
        def distance(x,y,z):
            v=[sum(q*(s-b) for q,s,b in zip(vec,(x,y,z),at) if q!=0) for vec in axes]
            t=v[0].clip(lo,hi)
            u,w,ru,rw=np.moveaxis(shape(t),-1,0)
            radial=(np.sqrt(((v[1]-u)/ru)**2+((v[2]-w)/rw)**2)-1)*np.minimum(ru,rw)
            return np.maximum(radial,np.maximum(lo-v[0],v[0]-hi))
        self.blend(centers.min(0)-pad,centers.max(0)+pad,k,distance)
    def mesh(self):
        import vtk
        from vtk.util.numpy_support import numpy_to_vtk, vtk_to_numpy
        grid=vtk.vtkImageData()
        grid.SetDimensions(*self.data.shape)
        grid.SetOrigin(*self.origin)
        grid.SetSpacing(*([self.scale]*3))
        grid.GetPointData().SetScalars(numpy_to_vtk(self.data.T.copy().ravel(),deep=True))
        mc=vtk.vtkFlyingEdges3D()
        mc.SetInputData(grid);mc.SetValue(0,0)
        smooth=vtk.vtkWindowedSincPolyDataFilter()
        smooth.SetInputConnection(mc.GetOutputPort())
        smooth.SetNumberOfIterations(24);smooth.SetPassBand(.045);smooth.NormalizeCoordinatesOn()
        dec=vtk.vtkQuadricDecimation()
        dec.SetInputConnection(smooth.GetOutputPort());dec.SetTargetReduction(.959 if model.medium else .87)
        dec.Update()
        obj=dec.GetOutput()
        p=vtk_to_numpy(obj.GetPoints().GetData()).copy()
        f=vtk_to_numpy(obj.GetPolys().GetConnectivityArray()).copy().reshape(-1,3)
        a,b,c=p[f].transpose(1,0,2)
        if (np.cross(b-a,c-a)*a).sum()<0:
            f=f[:,::-1]
        return p,f

def horse(grazing):
    coat,hair=(grey,flax) if grazing else (bay,mane)
    base=rgb('c3bfb6' if grazing else 'ae5529')
    dark=rgb('65616a' if grazing else '321e21')
    tuft=rgb('504949' if grazing else '251b1e')
    field=Field()
    field.loft([(-1.03,0,1.29,.04,.06),(-.99,0,1.29,.155,.175),(-.91,0,1.29,.25,.286),
        (-.76,0,1.29,.32,.35),(-.61,0,1.30,.329,.367),(-.36,0,1.285,.29,.337),
        (-.16,0,1.24,.325,.355),(.14,0,1.235,.36,.394),(.37,0,1.258,.339,.391),
        (.52,0,1.295,.301,.38),(.68,0,1.26,.283,.326),(.80,0,1.265,.213,.242),
        (.87,0,1.26,.105,.137),(.89,0,1.25,.03,.025)],.06)
    # Carpus and fetlock on the forelegs, stifle, hock and long cannon behind.
    for s in [-1,1]:
        for front in [True,False]:
            x=(.59 if front else -.765)+s*(.185 if grazing and front else .104)
            y=s*(.182 if front else .19)
            rows=[(.065,x+.037,y,.037,.036),(.115,x+.023,y,.053,.051),
                  (.178,x-.015,y,.047,.043),(.226,x-.033,y,.060,.054),(.302,x-.024,y,.042,.038)]
            if front:
                rows.extend([(.494,x-.004,y,.044,.038),(.575,x+.004,y,.06,.048),
                    (.62,x+.014,y,.061,.052),(.688,x+.015,y,.058,.051),
                    (.827,.564+s*.062,y,.099,.077),(.948,.526+s*.035,y,.132,.097),
                    (1.054,.55,y,.167,.118),(1.232,.625,y*.97,.192,.133),
                    (1.413,.577,y*.94,.16,.113),(1.565,.48,y*.77,.05,.042)])
            else:
                rows.extend([(.467,x-.048,y,.049,.043),(.55,x-.072,y,.072,.054),
                    (.608,x-.083,y,.083,.068),(.685,x-.052,y,.079,.067),
                    (.846,-.721+s*.071,y,.139,.095),(.99,-.646+s*.043,y,.196,.128),
                    (1.16,-.667,y*.98,.257,.151),(1.37,-.705,y*.94,.247,.161),
                    (1.48,-.69,y*.89,.187,.134),(1.58,-.674,y*.85,.081,.062)])
            field.loft(rows,.064,V([[0,0,1],[1,0,0],[0,1,0]]))
            foot=V([x+.056,y,0])
            rings=V([foot+V([u,0,z]) for z,u in [(.005,0),(.019,0),(.082,-.023),(.108,-.03)]])
            tube(hoof,rings,[.083,.084,.068,.058],rgb('463738')*V([.62,.89,1.23,.85])[:,None],14,.84,ray(0))
    if grazing:
        start=V([1.448,0,.588]); a=1.19
        neck=[(.34,0,1.38,.143,.198),(.62,0,1.32,.246,.302),(.83,0,1.183,.22,.313),
              (1.,0,1.04,.194,.293),(1.19,0,.858,.15,.252),(1.36,0,.699,.119,.203),
              (1.46,0,.608,.109,.138),(1.497,0,.57,.05,.07)]
        crest=[[.46,0,1.64],[.75,0,1.596],[1.,0,1.37],[1.27,0,1.031],[1.455,0,.764]]
    else:
        start=V([1.023,0,1.943]); a=.83
        neck=[(1.12,.66,0,.13,.139),(1.29,.68,0,.236,.226),(1.493,.685,0,.278,.226),
              (1.627,.691,0,.258,.197),(1.79,.768,0,.194,.153),(1.936,.88,0,.151,.118),
              (2.021,.944,0,.109,.097),(2.062,.965,0,.036,.043)]
        crest=[[.397,0,1.64],[.509,0,1.79],[.651,0,1.96],[.80,0,2.045],[.967,0,2.063]]
    field.loft(neck,.088,np.eye(3) if grazing else V([[0,0,1],[1,0,0],[0,1,0]]))
    d=V([cos(a),0,-sin(a)]); side=ray(pi/2); side[0]=0
    u=V([sin(a),0,cos(a)])
    frame=V([d,side,u])
    def head(t,y,h):
        return start+t*d+y*side+h*u
    field.loft([(-.16,0,-.025,.033,.04),(-.132,0,-.04,.101,.123),
        (-.061,0,-.048,.135,.171),(.034,0,-.049,.148,.194),(.105,0,-.036,.145,.181),
        (.184,0,-.024,.121,.151),(.31,0,-.02,.098,.119),(.405,0,-.008,.10,.108),
        (.477,0,-.007,.114,.112),(.542,0,-.019,.092,.092),(.57,0,-.018,.042,.04)],.043,frame,start)
    for s in [-1,1]:
        field.ball(head(.047,s*.078,-.086),[.104,.081,.114],.028)
        field.ball(head(.115,s*.111,.054),[.052,.039,.042],.023)
    p,f=field.mesh()
    x,y,z=p.T
    t,w,h=((p-start)@frame.T).T
    noise=np.sin(x*39+y*15)*np.cos(24*z-13*y)+np.sin(87*z+73*x)*np.cos(73*y)
    shade=1+.022*noise+.08*np.sin(x*5.8-z*2)-.12*np.clip((1.29-z)*3,0,1)
    shade-=.16*np.exp(-((x+.34)**2+(z-1.14)**2)*18)
    shade-=.13*np.clip((1.21-z)*4,0,1)*(x<.84)
    C=shade[:,None]*base
    def tint(mask,color):
        k=mask.clip(0,1)[:,None]
        C[:]=C*(1-k)+color*k
    legs=(x<.995)&(z<.97)
    tint((.788-z+.035*noise)*3*legs,dark)
    if not grazing:
        tint(((np.where(y>0,.245,.12)+np.where(x<0,.115,0))-z+.016*noise)*38*legs,rgb('ead8ba'))
    else:
        tint(np.maximum(0,np.sin(43*x+3*np.sin(12*z))*np.sin(40*z+y*14))**2*.21*(z>1.05),rgb('fff8e7'))
    face=(x>1.19 if grazing else x>.891)&(abs(h)<.26)
    tint((t-.292)*4.5*face,dark*.85)
    if not grazing:
        blaze=.015+.033*np.exp(-((t-.108)/.067)**2)+.004*noise
        tint((blaze-abs(w+.009*np.sin(t*21)))*95*face*(h>.06)*(t>.047)*(t<.503),rgb('ffe6bd'))
    model.add(coat,p,f,C)
    for s in [-1,1]:
        # Inner ears, almond eyelids, soft muzzle and lower lip.
        root=head(-.056,.073*s,.089)
        top=root+V([.036 if not grazing else .095,s*.074,.18 if not grazing else .136])
        mid=(top+root)/2
        tube(coat,[root,mid,top],[.036,.05,.003],V([base*.72,base,dark]),10,.62,side)
        tube(hair,[root+u*.024,mid+u*.025,top-.015*u],[.016,.028,.001],dark*.63,8,.32,side)
        E=head(.123,s*.146,.05)
        ell(eye,E,[.032,.014,.019],rgb('23171a'),frame,14)
        ell(eye,E+s*.013*side+u*.006,[.005]*3,rgb('fff8dc'),n=7,h=4)
        lid=[E+q*d+side*s*.004+u*(.019*(1-(q/.036)**2)+.2*q) for q in np.linspace(-.04,.04,9)]
        tube(coat,lid,[.003]+[.007]*7+[.002],dark)
        N=head(.475,.096*s,.037)
        ell(eye,N,[.041,.016,.025],rgb('20191b'),frame)
        tube(coat,[N+d*.044*cos(q)+u*.026*sin(q)+side*s*.007 for q in np.linspace(-.45,3.8,12)],.005,dark*1.27)
        tube(eye,curve([head(.405,s*.088,-.052),head(.484,s*.105,-.047),
                         head(.544,s*.086,-.044),head(.563,s*.04,-.053),head(.566,0,-.05)],13),.004,rgb('241b1c'))
    for j,q in enumerate(curve(crest,62)):
        t=j/61
        width=np.interp(t,[0,.45,.87,1],[.256,.201,.135,.113])
        s=1 if j%4==2 else -1
        k=r(.95,1.35)
        sweep=r(-.194,-.122) if grazing else r(-.102,-.069)
        fall=r(.151,.221) if grazing else r(.128,.19)
        locks=curve([q-.103*up,q+V([-.02,.014*s,.027]),q+V([sweep*.4,width*.70*s,-.031]),
                     q+V([sweep*.72,width*.96*s,-.104]),q+V([sweep*k,width*1.05*s,-fall*k]),
                     q+V([sweep*k-.034,width*1.01*s,-fall*k-.047])],12)
        if model.medium and j%3==1:
            r(.82,1.28)
            continue
        tube(hair,locks,(1.25 if model.medium else 1)*V([.028,.043,.048,.049,.045,.04,.034,.029,.023,.016,.009,.001]),
             tuft*r(.82,1.28),7,.53,unit(V([1.,0.,-1.04 if grazing else .82])))
    for j in range(8):
        s=r(-.07,.07)
        tube(hair,curve([head(-.12,s,.095),head(-.065,s,.167),head(.014,s*.92,.166),
                         head(r(.065,.147),s+.038,.141)],9),np.linspace(.026,.001,9),tuft*r(.86,1.49))
    for j in range(10 if model.medium else 23):
        q=ray(j*2.4)*r(.026,.088)
        tail=curve([[-.854,0,1.506],V([-1.029,0,1.434])+q*.57,V([-1.142,.009,1.12])+q,
                    V([-1.187,-.037,.746])+q*1.17,V([-1.25,-.054,.436])+q*1.22,
                    V([r(-1.48,-1.31),r(-.07,.065),r(.105,.322)])+q],15)
        tube(hair,tail,np.interp(np.arange(15),[0,3,8,12,14],[.021,.047,.045,.026,.001]),tuft*r(.72,1.58),7)

def grasses(point, scale, count=18, bloom=False):
    for _ in range(max(4,count//2) if model.medium else count):
        a=r(0,tau)
        turn=ray(a)
        normal=ray(a+pi/2)
        q=point+turn*r(0,.15)*scale
        q[2]=-.005
        length=scale*r(.09,.246)
        out=turn*length*r(.32,1.23)
        mid=q+up*length*.69+.35*out
        end=q+up*length+out
        width=normal*length*r(.035,.103)
        c=rgb(pick(['757e32','9d9e3c','51652f','809444','bcb55b','657736']))*r(.84,1.18)
        model.add(grass,[q-width,q+width,mid-width*.61,mid+width*.61,end],
                  [[0,1,2],[1,3,2],[2,3,4]],c*V([.47,.52,.93,1,1.24])[:,None])
    if bloom:
        for j in range(2 if model.medium else 4):
            b=point+ray(j*2.39)*r(.03,.155)*scale
            end=b+ray(j*2.39)*.105*scale+up*r(.16,.31)*scale
            tube(grass,[b-.02*up,end],[.006*scale,.003*scale],rgb('7b8535'),4,caps=False)
            for i in range(5):
                a=tau*i/5
                s=ray(a)*scale*.032
                t=ray(a+pi/2)*scale*.012
                model.add(flowers,[end,end+.75*s-t,end+s+.012*scale*up,end+.75*s+t],
                          [[0,1,2],[0,2,3]],rgb('fff2be' if j%2 else 'ffc743'))
            ell(flowers,end+.004*up,[.011*scale]*3,rgb('df8421'),n=5,h=3)

def stone(point,size):
    k=8
    rings=[]
    A=r(0,6)
    for j,(z,radius) in enumerate([(-.24,.86),(.23,1),(.72,.83),(.89,.48)]):
        rings.append([point+size*(ray(A+i*tau/k+.21*j)*radius*r(.79,1.23)+
                      up*(z+r(-.09,.09))+ray(A)*j*.08) for i in range(k)])
    c=rgb(pick(['8d8a79','a4987d','7e8077','716e61']))
    surface(rock,V(rings),c*V([.47,.78,1,1.19])[:,None,None],caps=True)

def paddock():
    # Broken arc leaves an unobstructed view of the grazing pair.
    posts=V([[-2.47,-.26,0],[-2.29,1,0],[-1.28,1.72,0],[-.13,1.86,0],[1.08,1.58,0],[2.13,1.01,0]])
    for i,q in enumerate(posts):
        height=r(.736,.935)
        axis=unit(up+.051*ray(i*1.82))
        top=q+axis*height
        tube(wood,[q-.014*up,q+.1*up,top-axis*.105,top],[.073,.076,.06,.052],
             rgb('865739')*V([.59,.84,1,1.33])[:,None],10,rough=.086)
        for j in range(5):
            d=ray(j*2.4)
            tube(wood,[q+.063*d+up*.062,top+.056*d-axis*.17,top+.051*d],
                [.006,.005,.001],rgb('50382a'),4)
        if i:
            prev=posts[i-1]
            direction=unit(q-prev)
            for h in [.33,.628]:
                mid=(q+prev)*.5+up*(h+r(-.043,.01))
                tube(wood,[prev+up*h-.079*direction,mid,q+up*h+.069*direction],
                    [.05,.044,.051],rgb('966543')*r(.92,1.11),8,1.19,up,.069)
        for h in [.33,.628]:
            for j in ([1] if model.medium else range(3)):
                tube('rope',[q+axis*(h-.021+j*.021)+ray(a)*.083 for a in np.linspace(0,tau,13)],.011,rgb('bd9766'),5)
        grasses(q,1.44,27)
    for i in range(68 if model.medium else 107):
        a=r(0,tau)
        k=r(.67,1)
        p=ray(a)*k*V([2.67,1.79,1])
        if i%3==0:
            stone(p,V([1,.81,.74])*r(.038,.184))
        grasses(p,r(.45,1.04),16,i%9==0)
    for i in range(48 if model.medium else 165):
        grasses(V([r(-2.31,2.24),r(-1.28,1.27),0]),r(.16,.52),10)
    for i in range(7):
        grasses(V([2.57+r(-.16,.16),-.305+r(-.12,.12),0]),.79,16)

def sprig(q, v, tint, length, visible=True):
    # Folded blades grow on alternate sides of the stem with a short terminal leaf.
    end=q+v
    if visible:
        tube(bark,[q,end],[.010,.002],rgb('69522c'),4,caps=False)
    for i in range(7):
        side=(1 if i%2 else -1)
        f=.22+i*.128
        base=q+v*f
        axis=unit(v)
        spread=unit(np.cross(axis,up))
        d=unit(axis*r(.37,1.1)+spread*side*(1.1 if i<6 else .25)+up*r(-.8,.46))
        t=unit(np.cross(up,d)+up*r(-.55,.55))
        size=length*r(.72,1.27)
        tip=base+size*(d-up*r(.09,.39))
        h=base+size*(.41*d+.096*up)
        u=size*t*r(.22,.355)
        c=tint*r(.8,1.17)
        if model.medium:
            if visible and i in (0,2,3,5,6):
                size_factor=1.48
                center=base+(h-base)*size_factor
                span=u*size_factor
                model.add(leaf,[base,center-span,base+(tip-base)*size_factor,center+span],
                    [[0,1,2],[0,2,3]],c*V([.64,.98,1.14,1.05])[:,None])
            continue
        shoulder=tip*.49+h*.51
        model.add(leaf,[base,h-u,h+.061*size*up,h+u,tip,shoulder-u*.77,shoulder+u*.77],
            [[0,1,2],[2,1,5],[2,5,4],[2,4,6],[2,6,3],[0,2,3]],c*V([.62,.95,1.08,1,1.14,.98,1.05])[:,None])

def branch(points, radii, sides, shade=1, twist=.09):
    c=rgb('896347')*shade
    p=curve(points,len(radii))
    tube(bark,p,radii,c,sides,rough=twist)
    if sides>=16:
        # Lengthwise raised, broken bark scales follow the trunk, including roots.
        d=unit(np.gradient(p,axis=0))
        for j in range(sides):
            a=j*tau/sides
            t=ray(a)
            if abs(t@d[0])>.8:
                t=up
            w=[]
            for k,z in enumerate(d):
                t=unit(t-z*(z@t)+.041*np.cross(z,t))
                w.append(p[k]+t*radii[k]*.975)
            lo=random.randrange(0,max(1,len(p)//3))
            hi=random.randrange(len(p)*2//3,len(p)+1)
            if hi-lo>=3:
                R=np.sin(np.linspace(.04,3.12,hi-lo))**.6
                rad=V(radii[lo:hi])*R*r(.08,.17)
                tone=c*r(.57,1.24)
                if not model.medium or (sides>=24 and j%3==0):
                    tube(bark,w[lo:hi],rad,tone,5,rough=.06)
    return p

def canopy(q, radius, exposure):
    # Umbels fan out from terminal branches. Vary both density and shade by depth.
    offset=r(0,6)
    for j in range(8):
        a=offset+j*2.4
        D=ray(a)
        k=(.29+j*.093)*radius
        h=(.68-j*.092+r(-.17,.13))*radius
        center=q+D*k+h*up
        mid=q+D*k*.5+up*(h*.53+.084)
        if not model.medium or j not in (2,5):
            tube(bark,[q,mid,center],[.024,.016,.005],rgb('5e4d2a'),5,caps=False)
        tone=np.clip(exposure+.32*h+r(-.18,.14),0,1)
        tint=(1-tone)*rgb('256348')+tone*rgb('a5bf4a')
        for l in range(6):
            v=ray(l*2.4+a)*r(.16,.345)+up*r(-.083,.31)
            sprig(center-v*.008,v,tint*r(.82,1.15),.198*radius+.095,
                  not model.medium or (j not in (2,5) and l not in (1,4)))

def tree():
    for j in range(11):
        a=j*tau/11
        d=ray(a)
        t=ray(a+pi/2)
        L=r(.8,1.73)
        midpoint=d*.63*L+t*r(-.24,.21)
        branch([V([0,0,.72]),d*.34+up*.37,midpoint+up*.115,d*L-.063*up],
               [.22,.232,.201,.14,.102,.066,.035,.014],16,r(.69,.93))
        tube(bark,[midpoint+.08*up,midpoint+d*.197+t*.18,midpoint+t*.57+d*.32-.054*up],
             [.087,.047,.01],rgb('67432e'),8)
    trunk=branch([[0,0,-.07],[-.039,.028,.36],[-.16,.087,1.08],[-.044,.032,1.62],
                  [.24,.06,2.34],[.05,.21,2.94],[.18,.36,3.56],[-.08,.31,4.1]],
                 np.interp(np.arange(33),[0,4,8,12,16,21,25,32],[.517,.358,.289,.33,.218,.183,.126,.057]),38,.89)
    for i in range(12):
        a=i*2.4+.27
        d=ray(a)
        t=ray(a+pi/2)
        index=10+int(i*1.76)
        base=trunk[index]
        reach=(2.4-.083*i)*r(.88,1.18)
        lift=r(.81,1.41) if i<10 else r(.43,.94)
        q=base+d*reach+up*lift
        joint=base+d*reach*.31+up*lift*.48+t*r(-.31,.31)
        elbow=base+d*reach*.76+up*lift*.57+t*r(-.23,.29)
        R=.173-.0087*i
        points=branch([base,joint,elbow,q],R*V([1.1,1,.78,.71,.64,.55,.52,.41,.35,.28,.17]),18,.87+i*.012)
        canopy(q,r(.61,.868),.35+.038*i)
        for j in range(2):
            b=points[4+j*3]
            side=t*(1 if j else -1)
            end=b+side*r(.538,1.104)+d*r(.098,.59)+up*r(.32,.962)
            between=b+(end-b)*.59+d*.123-up*.107
            branch([b,between,end],[R*.53,R*.41,R*.35,R*.31,.024,.017],9,.86)
            canopy(end,r(.49,.78),.218+.045*i)
    canopy(trunk[-1]+up*.001,.954,.871)
    for i in range(34 if model.medium else 53):
        q=ray(i*2.4)*r(.51,1.76)
        if i%3==0:
            stone(q,V([1,.77,.784])*r(.095,.39))
        grasses(q,r(.68,1.46),21,i%8==0)
    # Understory ferns have smaller, cool green leaflets.
    for i in range(12):
        p=ray(i*2.4)*r(.61,1.41)
        for j in range(4 if model.medium else 7):
            sprig(p,ray(j*2.4)*r(.174,.39)+up*r(.14,.42),rgb('668034'),.138)

def meadow():
    model.pose(-1.026,.37,-.31)
    horse(False)
    model.pose(1.09,-.615,.175,.89)
    horse(True)
    model.pose()
    paddock()

if __name__=='__main__':
    Path('assets').mkdir(exist_ok=True)
    for key, fn in [('045',tree),('046',meadow)]:
        if len(sys.argv)==1 or key in sys.argv:
            random.seed(int(key))
            model=Model()
            fn()
            model.write('ENV-'+key)
