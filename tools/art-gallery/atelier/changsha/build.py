"""Model for the private gallery. Distances in WGS84 local plane, 1 unit ~ 333 m."""
from pathlib import Path
import sys,os,gzip,math
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'valley'))
import land as l
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import Delaunay, ConvexHull
D=Path(os.environ['CS_DATA'])
a=np.load(D/'model.npz'); h=a['delta'];d=a['dist']
rng=np.random.default_rng(216)
Z,X=np.indices(h.shape); H,W=h.shape
sx,sz=.08182,.08312
def pos(x,z,y):return np.stack(((x-576)*sx,y,(z-540)*sz),axis=-1)
def field(n):
    k=nd.zoom(rng.normal(size=(n,n)),(H/n,W/n),order=3)
    return k/k.std()
patch=field(17)*.64+field(38)*.36+field(76)*.27+field(132)*.2
tone=field(14)*.45+field(51)*.25+field(125)*.23
def ramp(a,b,t):return np.clip((t-a)/(b-a),0,1)
def mix(a,b,t):return (1-t[...,None])*np.array(a)+t[...,None]*np.array(b)
# Select samples densely at riverbanks and hilltops; keep the floodplain mesh economical.
mask=((X%4==0)&(Z%4==0))|((X%2==0)&(Z%2==0)&((abs(d)<6)|(h>88)))
z,x=np.where(mask)
# stable, small perturbations eliminate an aligned grid of parallel diagonal ridges
u=x+rng.uniform(-.24,.24,len(x))*((x!=0)&(x!=1152))
v=z+rng.uniform(-.24,.24,len(z))*((z!=0)&(z!=1080))
t=Delaunay(np.column_stack((u,v)))
f=t.simplices[:,::-1];f=f[np.argsort(f.min(axis=1),kind='stable')]
def at(data):return nd.map_coordinates(data,[v,u],order=1)
level=at(h)
p=pos(u,v,level*.019)
# sun-lit grass, dark evergreens, worn schist, warm alluvial banks
grade=np.hypot(*np.gradient(nd.gaussian_filter(h,3)))/27.5
wood=ramp(-.4,.37,patch+.012*(h-22)+.12*tone)*ramp(1,6,d)
rock=ramp(.117,.29,grade+tone*.029)*ramp(38,95,h)
wood*=1-.8*rock
color=mix([162,188,82],[118,164,68],ramp(-1,1,tone))
color=mix(color,[45,111,59],wood*.89)
color=mix(color,[140,149,130],rock)
color=mix(color,[230,204,147],ramp(5,-.35,d)*.94)
color*=np.clip(1+.075*tone+.055*field(175),.8,1.14)[:,:,None]
l.add('Loam',p,f,np.stack([at(ch) for ch in color.transpose(2,0,1)],axis=-1))
# Water uses the same shoreline mesh as the terrain; interpolate normalized bank distance.
wf=f[(level[f].min(axis=1)<0)]
idx,wf=np.unique(wf,return_inverse=True)
wp=p[idx].copy();wp[:,1]=0
depth=np.clip(-at(d)[idx]/11,0,1)
l.add('Brook',wp,wf.reshape(-1,3),mix([85,205,186],[30,134,173],depth),np.column_stack([np.round(depth*64)/128,np.zeros(len(idx))]))
# The crowns are stylized groups of trees; three shapes and directional shading.
pool=np.argwhere((d>3.4)&(X>2)&(X<1150)&(Z>2)&(Z<1078))
weight=(wood**2*1.35+.017+.14*ramp(18,6,d))*(1-rock*.89)
prob=weight[tuple(pool.T)];prob=prob/prob.sum()
# forest stands seeded on wooded slopes; a few riparian trees
tz,tx=pool[rng.choice(len(pool),size=10400,p=prob,replace=False)].T
points=np.c_[tx,tz]
from scipy.interpolate import LinearNDInterpolator
ground=LinearNDInterpolator(t,p[:,1])(points)
size=rng.uniform(.155,.398,len(tx))*(.9+.20*wood[tz,tx])
size=np.minimum(size,d[tz,tx]*.054)
bases=pos(tx,tz,ground)
col=mix([27,101,70],[125,171,47],ramp(-1.3,1.3,tone[tz,tx]+rng.normal(0,.52,len(tx))+.12))
col*=rng.uniform(.83,1.16,len(tx))[:,None]
for k in range(3):
    th=np.arange(5)*math.tau/5
    tm=th+.56
    body=np.concatenate(([[0,-.96,0]],np.stack([np.cos(th),np.full(5,-.14),np.sin(th)],1),np.stack([np.cos(tm)*.74,np.full(5,.64),np.sin(tm)*.74],1),[[.12,1.,-.1]]))
    hull=ConvexHull(body);fa=hull.simplices.copy()
    p0,p1,p2=body[fa].transpose(1,0,2)
    flip=np.sum(np.cross(p1-p0,p2-p0)*hull.equations[:,:3],axis=1)<0
    fa[flip]=fa[flip,::-1]
    sel=np.arange(k,len(tx),3)
    shape=body[None,:,:]*rng.uniform(.8,1.2,(len(sel),len(body),3))
    shape[:,:,1]*=rng.uniform(.9,1.6,(len(sel),1))
    shape[:,:,1]+=.49
    shape[:,0,1]=np.minimum(shape[:,0,1],-.94)
    pp=bases[sel,None,:]+shape*size[sel,None,None]
    cc=col[sel,None,:]*np.clip(.67+.34*shape[:,:,1,None],.34,1.25)
    l.add('Canopy',pp.reshape(-1,3),(fa[None,:,:]+np.arange(len(sel))[:,None,None]*len(body)).reshape(-1,3),cc.reshape(-1,3))
credit='produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved. © ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium (CC BY 4.0). Water extent: EC JRC/Google Global Surface Water 1984–2024, v1.5, modified.'
l.export('SCENE-002',credit)
