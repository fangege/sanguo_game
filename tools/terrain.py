"""Bake continuous relief, coastline, vegetation and roads for the national odd-r grid."""
import numpy as np,json
from scipy.ndimage import gaussian_filter,map_coordinates
from PIL import Image,ImageDraw
d=json.load(open('data/world.json'))
np.random.seed(303)
H,N=2112,3888
def noise(size):
 return np.asarray(Image.fromarray(np.random.randn(H//size,N//size).astype('f')).resize((N,H),Image.Resampling.BICUBIC))
def pos(p):return (36+48*p[0]+24*(p[1]%2),36+41.56922*p[1])
def g(a):return np.clip(a,0,1)
z,x=np.mgrid[:H,:N].astype('f')
j=(z-36)/41.56922
i=(x-36-12*(1-np.cos(j*np.pi)))/48
def field(keys):
 a=np.array([[float(c in keys) for c in r] for r in d['grid']['rows']],dtype='f')
 return g(map_coordinates(a,[j,i],order=1,mode='nearest'))
m=field('m')
f=field('fF')
rough=noise(96)*.38+noise(40)*.26+noise(18)*.17+noise(8)*.083+noise(3)*.034
h=1.3+noise(120)*.58+rough+field('hfF')*1.65
h+=g(m+rough*.21)**1.3*(10+np.abs(rough*7)+noise(70)*3)
def mask(paths,w):
 im=Image.new('L',(N,H));dr=ImageDraw.Draw(im)
 for path in paths:dr.line([pos(p) for p in path],255,w,joint="curve")
 return np.array(im,dtype='f')/255
rd=mask(d['roads'],7)
road=g(gaussian_filter(rd,1.3)*1.25+rough*.16-.08)
h=h*(1-road*.57)+road*.46
river=gaussian_filter(mask(d['rivers'],26),3.2)
lake=g((field('~')-.55)*4.7)
wet=g(np.maximum(lake,river)+rough*.22)
town=Image.new('L',(N,H));dr=ImageDraw.Draw(town)
for site in d['sites']:
 px,py=pos(site['at']);r=30 if site['type']=='city' else 18
 dr.ellipse((px-r,py-r,px+r,py+r),255)
plateau=gaussian_filter(np.array(town,dtype='f')/255,2.7)
h=np.maximum(h,.38)*(1-plateau)+.72*plateau
wet*=1-plateau
h=h*(1-wet)-wet*1.8
h[::6,::6].astype('<f4').tofile('data/height30.bin')
dz,dx=np.gradient(h)
s=g((np.hypot(dx,dz)-.066)*7+m*.43)
light=np.clip((.94+dx*1.47+dz*1.2)/np.sqrt(1+7*(dx*dx+dz*dz)),.41,1.12)
grain=rough*26+noise(1)*7+noise(7)*5
dry=g((1350-x)/730)*g((950-z)/530)
south=g((z-910)/580)
snow=g((h-10)/5)*g((1080-z)/520)
colors=[]
for k,(grass,rock,dirt,desert,deep) in enumerate(zip([143,157,91],[142,135,119],[213,182,131],[200,168,112],[94,141,83])):
 c=grass*(1-dry)+desert*dry
 c=c*(1-south)+deep*south+grain-f*33
 c=c*(1-s)+(rock+grain*.7)*s
 c=c*(1-snow)+(228+grain*.4)*snow
 bank=g(wet*4+road)
 c=c*(1-bank)+(dirt+grain*.53)*bank
 colors.append(np.clip(c*light,0,255).astype('uint8'))
Image.fromarray(np.stack(colors,axis=2)).save('art/basin.jpg',quality=89)
