import numpy as np,json
from scipy.ndimage import zoom,gaussian_filter
from PIL import Image,ImageDraw
np.random.seed(31)
d=json.load(open('data/bashu.json'))
N=2048
def noise(k):
 return zoom(np.random.randn(k,k).astype('f'),N/k,order=1)
z,x=np.mgrid[:N,:N].astype('f')
def pos(p):
 i,j=p
 return (67+82*i+41*(j%2),67+71.014*j)
def g(v):return np.clip(v,0,1)
def field(keys):
 a=np.array([[float(c in keys) for c in r] for r in d['grid']['rows']],dtype='f')
 from scipy.ndimage import map_coordinates
 j=(z-67)/71.014
 return g(map_coordinates(a,[j,(x-67-20.5*(1-np.cos(j*np.pi)))/82],mode='nearest'))
m=field('m')
rough=noise(32)*.4+noise(64)*.28+noise(128)*.13+noise(256)*.07+noise(512)*.035
h=(2.3+noise(15)*1.5+rough*2+field('hfF')*4)+m**1.65*(48+rough*27+noise(19)*13)
rd=Image.new('L',(N,N))
for r in d['roads']:ImageDraw.Draw(rd).line([pos(p) for p in r],255,15,joint='curve')
road=g(gaussian_filter(np.array(rd,dtype='f')/255,3)*1.35+rough*.19-.08)
h=h*(1-road*.75)+road*1.5
river=abs(z-635-10*np.sin(x*.034)-3*np.sin(x*.11))+np.maximum(0,1184-x)
h=h*(1-g((51-river)/15))-6*g((42-river)/8)
h=h+g((z-1210)/200)*30
h[:1280:5,:1900:5].astype('f').tofile('data/height.bin')
dz,dx=np.gradient(h)
s=g((np.hypot(dx,dz)-.27)*2+m*.32)
light=np.clip((.91+dx*.45+dz*.3)/np.sqrt(1+dx*dx+dz*dz),.36,1.17)
grain=noise(N)
a=rough*29+grain*8+noise(200)*6+noise(740)*6
forest=field('Ff')
rgb=[]
for grass,rock,dirt,t in zip([138,157,73],[143,136,118],[214,179,116],[1,.74,.38]):
 c=grass+a*t-forest*32
 c=c*(1-s)+(rock+a*.84)*s
 c=c*(1-road)+(dirt+a*.55)*road
 bank=g((48-river)/8)
 c=c*(1-bank)+(dirt+a)*bank
 rgb.append(np.clip(c*light,0,255).astype('uint8'))
Image.fromarray(np.stack(rgb,axis=2)[:1280,:1900]).save('art/basin.jpg',quality=93)
