import numpy as np,json
from scipy.ndimage import zoom,gaussian_filter
from PIL import Image,ImageDraw
np.random.seed(31)
d=json.load(open('data/world.json'))
N=3840
H=1792
def noise(k):
 rows=round(k*H/N)
 return zoom(np.random.randn(rows,k).astype('f'),(H/rows,N/k),order=1)
z,x=np.mgrid[:H,:N].astype('f')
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
rough=noise(60)*.4+noise(120)*.28+noise(240)*.13+noise(480)*.07+noise(960)*.035
h=(2.3+noise(28)*1.5+rough*2+field('hfF')*4)+m**1.65*(48+rough*27+noise(36)*13)
rd=Image.new('L',(N,H))
for r in d['roads']:ImageDraw.Draw(rd).line([pos(p) for p in r],255,15,joint='curve')
road=g(gaussian_filter(np.array(rd,dtype='f')/255,3)*1.35+rough*.19-.08)
h=h*(1-road*.75)+road*1.5
river=abs(z-635-10*np.sin(x*.034)-3*np.sin(x*.11))+np.maximum(0,1184-x)
h=h*(1-g((51-river)/15))-6*g((42-river)/8)
h=np.where(river>50,np.maximum(h,0.8),h)
h[::8,::8].astype('f').tofile('data/height26.bin')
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
Image.fromarray(np.stack(rgb,axis=2)).save('art/basin.jpg',quality=80)
