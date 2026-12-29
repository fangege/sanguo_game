"""Generate Hengshan. Run from project root, Python 3.12 with numpy, scipy.
Model coordinates are east, north, height. Front faces south.
"""
import numpy as np
from math import pi,cos,sin,atan2,sqrt,exp
import struct,zlib,random,json,subprocess,tempfile
from pathlib import Path
from scipy.interpolate import PchipInterpolator
rng=random.Random(4207)
R=rng.uniform
pick=rng.choice
v=np.array
tau=2*pi
V=[];F=[];C=[]
def col(c,g=1):
 if type(c)==str:c=tuple(bytes.fromhex(c))
 return tuple(max(0,min(255,int(i*g))) for i in c)
def mesh(pts,faces,c,k=0):
 base=len(V)
 V.extend(pts)
 for face in faces:
  for i in range(1,len(face)-1):
   F.append((base+face[0],base+face[i],base+face[i+1]))
   C.append((*col(c),k))
def loft(rows,c,k=0,cap=True):
 n=len(rows[0])
 f=[]
 for j in range(len(rows)-1):
  for i in range(n):
   a=i+j*n;b=(i+1)%n+j*n
   f.append((a,b,b+n,a+n))
 if cap:
  f.append(list(reversed(range(n))));f.append(list(range(n*(len(rows)-1),n*len(rows))))
 mesh([p for row in rows for p in row],f,c,k)
def box(x,y,z,w,d,h,c,a=0,k=4):
 ux=cos(a);uy=sin(a)
 loft([[(x+w*dx*ux-d*dy*uy,y+w*dx*uy+d*dy*ux,z+h*dz) for dx,dy in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]] for dz in [-.5,.5]],c,k)
def unit(a):return a/max(.0000001,np.linalg.norm(a))
def rod(a,b,r,c,n=5,t=None):
 if r<.056:n=4
 a=v(a);b=v(b);d=unit(b-a)
 u=unit(np.cross(d,[1,0,0] if abs(d[0])<.8 else [0,1,0]));w=np.cross(d,u)
 loft([[p+rad*(u*cos(tau*j/n)+w*sin(tau*j/n)) for j in range(n)] for p,rad in [(a,r),(b,t if t!=None else r)]],c)
def blob(x,y,z,w,d,h,c,k=2,n=7):
 b=R(0,6)
 rows=[]
 for l,m in [(-.84,.23),(-.09,1),(.75,.47)]:
  row=[]
  for j in range(n):
   a=j*tau/n+b+.25*l
   s=m*R(.83,1.17)
   row.append((x+w*cos(a)*s,y+d*sin(a)*s,z+h*(l+R(-.2,.18))))
  rows.append(row)
 if n<=8:
  pts=[(x,y,z-.72*h),*rows[1],(x,y,z+h)]
  mesh(pts,[(0,1+(j+1)%n,j+1) for j in range(n)]+[(j+1,1+(j+1)%n,n+1) for j in range(n)],c,k)
 else:loft(rows,c,k)
def rock(x,y,z,w,d,h,c='908976',k=1,n=11,dx=0,dy=0,top=.56):
 # Planar slabs with coherent vertical joints and pitched shoulders.
 b=R(0,6)
 ribs=[R(.86,1.12) for j in range(n)]
 rows=[]
 for t,s in [(0,1),(.37,.96),(.77,.76+top*.23),(.945,top+.11),(1,top*.63)]:
  row=[]
  for j in range(n):
   a=j*tau/n+b+.1*t
   r=ribs[j]*s*R(.96,1.04)
   row.append((x+w*r*cos(a)+dx*t,y+d*r*sin(a)+dy*t,z+h*(t+R(-.034,.034)*sin(t*pi))))
  rows.append(row)
 loft(rows,c,k)
def pinetop(x,y,z,r,c):
 blob(x,y,z,r,.82*r,.43*r,c,n=8)
 for j in range(4):
  a=j*pi*.5+R(-.4,.4)
  blob(x+.63*r*cos(a),y+.55*r*sin(a),z+R(-.14,.1)*r,r*.53,r*.47,r*.32,col(c,R(.85,1.1)),n=5)
def pine(x,y,z,h,lean=.1):
 c=pick(['244a31','305338','2c503a','284938','3a5530'])
 a=R(0,6);p=v((x,y,z-.12))
 for j in range(5):
  t=(j+1)*.2
  q=v((x+(lean*t+.036*sin(a+j*2.1))*h,y+.045*h*sin(2*j+a),z+h*t))
  rod(p,q,(.039-.005*j)*h,'533923',6,(.032-.005*j)*h)
  if j>0:
   for side in [-1,1]:
    f=a+2.5*j+pi*side*.5
    s=h*(.46-.064*j)*R(.8,1.13)
    end=q+v((cos(f)*s,sin(f)*s,R(-.05,.083)*h))
    mid=.52*q+.48*end-v((0,0,.061*h))
    rod(q,mid,.017*h,'49331e',4,.012*h);rod(mid,end,.013*h,'573c27',4,.006*h)
    pinetop(*end,s*.83,col(c,.86+.09*j))
  p=q
 pinetop(*p,.21*h,col(c,1.22))
def bush(x,y,z,r):
 c=pick(['507632','587632','335e35','547130','405e2c','628134','3b683c','677d35','426330'])
 blob(x,y,z,r,.91*r,r*.82,c)
 for j in range(4):
  a=j*pi*.5
  blob(x+.64*r*cos(a),y+.64*r*sin(a),z+.18*r,.52*r,.52*r,.56*r,col(c,R(.82,1.13)),n=5)
# Broad root and asymmetric buttresses, no disc or inscription.
rock(0,.36,-1.7,6.55,5.68,2.82,'516235',2,19,top=.83)
rock(-.5,.58,-.77,4.58,3.32,4.09,'435e31',2,17,top=.76)
rock(-3.19,.54,-.7,3.16,2.84,5.19,'42592d',2,17,top=.52)
rock(-1.3,-2.06,-.91,3.06,1.89,3.07,'4e652e',2,15,top=.62)
stone=['87847c','999284','948d7e','837d70','858377','a29c90']
# Keystone spire, buttressed by long weathered granite fins.
rock(-.21,2.29,1.0,2.53,1.98,9.08,'8b887e',1,23,.59,.02,.36)
for j in range(19):
 a=tau*j/19
 h=R(7.2,9.2)-1.65*abs(cos(a))+(1.05 if j in (3,8,13,16) else 0)
 x=cos(a)*2.65-.2;y=2.25+sin(a)*2.27
 f=R(.39,.71)
 z=R(.48,1.85);h=min(9.87,h)
 rock(x,y,z,R(.71,1.34),R(.69,1.1),h-z,pick(stone),1,10,.57-cos(a)*1.24,-sin(a)*1.02,f)
 if j%2==0:
  u=x+.57-cos(a)*1.24;w=y-sin(a)*1.02
  bush(u,w,h,.4)
  if j%4==0:pine(u,w,h-.12,R(.78,1.47),.21*cos(a))
for x,y,w,d,h,t in [(-4.45,2.74,1.64,1.76,7.46,.56),(-5.64,1.64,1.22,1.62,5.41,.37),(-2.66,4.3,1.91,1.53,6.22,.45),(3.4,3.74,1.31,1.87,7.1,.62),(4.92,2.57,1.33,1.49,5.97,.43),(5.72,1.19,1.18,1.44,5.36,.32),(3.15,.49,1.02,1.39,5.04,.42),(-4.96,-.64,1.34,1.6,4.13,.1)]:
 rock(x,y,-.5,w,d,h+.5,pick(stone),1,14,t,0,.44)
 for j in range(4):bush(x+t+R(-.49,.49),y+R(-.42,.42),h-.05,R(.31,.64))
 pine(x+t,y,h-.19,R(.88,1.5),-.27 if x<0 else .26)
for j in range(34):
 a=tau*j/34
 if sin(a)<-.47 or (cos(a)>.92 and sin(a)>-.12):continue
 x=cos(a)*5.89;y=sin(a)*4.72+.56;h=R(1.4,3.14)
 if x>4.26 and y<-.6:x+=.61;h*=.35
 rock(x,y,-1,1.06,1.16,h+1,pick(stone),1,8,-.46*cos(a),-.37*sin(a))
 bush(x,y,h-.13,R(.57,.91))
 if j%3==0:pine(x,y,h-.31,R(1.12,1.98),.18*cos(a))
for j in range(16):
 x=R(-5.4,-3.92);y=R(-2.9,-1.15)
 z=3.76+.46*(y+1.15)-.44*abs(x+4)
 bush(x,y,z,R(.45,.84))
for j in range(11):
 x=R(-3.5,2.97);y=R(1.18,2.14)
 bush(x,y,R(4.83,5.51),R(.42,.96))
# Unpaved track. The walkable-looking surface, eroded shoulders and planted
# banks are one continuous strip. This is scenery on an impassable peak.
ivory='978b71'; red='773922'; gold='866444'; wood='513726'
def slab(x,y,z,w,d,h=.16):
 box(x,y,z-h*.6-.063,w,d,h*1.2,'71644e')
 box(x,y,z-.032,w+.055,d+.055,.064,'8e7758')
def rail(a,b,ht=.34,rad=.032,colour=wood):
 a=v(a);b=v(b)
 rod(a,a+v((0,0,ht+.07)),rad*1.46,colour,4)
 box(*a+v((0,0,ht+.065)),rad*3.35,rad*3.35,.065,colour)
 for f in [.36,1]:rod(a+v((0,0,ht*f)),b+v((0,0,ht*f)),rad,colour,5)

def turf(x,y,z,r):
 for j in range(6):
  a=j*2.4+R(-.3,.3)
  tip=v([x+r*.61*cos(a),y+r*.61*sin(a),z+r*R(.55,1.31)])
  root=v([x+.025*cos(a),y+.025*sin(a),z-.051])
  d=v([.019*sin(a),-.019*cos(a),0])
  mesh([root-d,root+d,tip],[(0,1,2)],pick(['83853e','616d32','788143','9c843c']),2)

def track(way,N,width):
 curve=PchipInterpolator(np.arange(len(way)),way)
 u=np.linspace(0,len(way)-1,601)
 ar=np.r_[0,np.cumsum(np.linalg.norm(np.diff(curve(u),axis=0),axis=1))]
 pts=curve(np.interp(np.linspace(0,ar[-1],N+1),ar,u))
 lanes=[-2.75,-1.95,-1.39,-1.03,-.75,-.42,0,.43,.77,1.03,1.37,1.92,2.72]
 palette=['465329','546531','716c39','805f3d','97754e','aa865e','ab865b','997449','805f40','73673b','546032','435329']
 rows=[]
 for i,p in enumerate(pts):
  tangent=pts[min(N,i+1)]-pts[max(0,i-1)]
  normal=unit(v((-tangent[1],tangent[0],0)))
  half=width*.5*(1+.104*sin(.29*i)+.092*cos(.52*i+.7)+R(-.034,.034))
  row=[]
  for j,t in enumerate(lanes):
   q=p+normal*half*(t+R(-.084,.084))
   drop=max(0.,abs(t)-.98)
   q[2]+=R(-.015,.015)+.014*cos(i*.57)-.023*(1.-abs(t))**2-.44*drop**1.65
   if j in [0,len(lanes)-1]:q[2]=-.68
   row.append(q)
  rows.append(row)
 for i in range(N):
  one=rows[i];two=rows[i+1]
  for j,c in enumerate(palette):
   mesh([one[j],two[j],two[j+1],one[j+1]],[(0,1,2,3)],col(c,R(.93,1.05)*(.963+.047*sin(i*.46+width))),2)
  if i<2 or i>N-4:continue
  edge=pick([2,10])
  if i%2==0:turf(*one[edge],R(.09,.23))
  if i%3==0:
   x,y,z=one[edge]
   blob(x,y,z-.035,.16,.13,.095,pick(['685638','776543','706443','615c37']),1,6)
  if i%4==0:
   x,y,z=one[1 if edge==2 else 11]
   bush(x,y,z-.1,R(.17,.34))
  for j in range(2):
   q=one[pick([3,4,5,7,8,9])]
   r=R(.016,.046)
   blob(*q,r*1.4,r,r*.68,pick(['83603e','976946','977451','af8657']),2,5)
 return pts

track([(-2.35,-6.91,.34),(-2.14,-6.35,.78),(-1.71,-5.78,1.01),(-.97,-5.53,1.13),(.15,-5.49,1.19),(1.31,-5.02,1.35),(2.33,-4.86,1.62),(2.89,-4.14,1.91),(2.5,-3.43,2.33),(1.41,-2.96,2.73),(.22,-2.64,3.18),(-.44,-2.32,3.46),(-1.71,-1.97,3.88),(-2.47,-1.55,4.19),(-2.76,-.92,4.55),(-2.9,-.22,4.56)],114,.73)
track([(.18,-2.6,3.18),(.39,-2.07,3.42),(.84,-1.73,3.67),(1.58,-1.25,3.96)],25,.42)
rock(-2.91,.29,2.68,1.8,1.35,1.79,'74613e',2,14,top=.83)
slab(-2.89,.42,4.57,2.6,1.28,.19)
rock(1.74,-.75,-.52,1.12,.99,4.37,'77705b',1,12,top=.63)
slab(1.74,-.75,3.93,1.37,1.24,.18)
# Start the roof and distant landscape at the original M5.31.3 random
# sequence offset so editing the track cannot move the waterfall or ridges.
def landscape_stream(offset):
 global rng,R,pick
 rng=random.Random(4207)
 for _ in range(offset):rng.getrandbits(32)
 R=rng.uniform
 pick=rng.choice
landscape_stream(121115)
# Tiled roofs curve from a deep overhang to the ridge. Lift the corners.
def roof(x,y,z,w,d,h,c):
 w*=.5;d*=.5
 ridge=w*.49
 def at(j,u,t):
  a,b=[((-w,-d),(w,-d)),((w,-d),(w,d)),((w,d),(-w,d)),((-w,d),(-w,-d))][j]
  ox=a[0]*(1-u)+b[0]*u;oy=a[1]*(1-u)+b[1]*u
  corner=(2*u-1)**6
  return (x+ox*(1-t)+ridge*ox/w*t,y+oy*(1-t),z+h*(.46*t+.54*t*t+.32*corner*(1-t)**2))
 for j in range(4):
  n=12 if j%2==0 else 7
  for i in range(n):
   a=i/n;b=(i+1)/n
   for l in range(4):
    t=l/4;s=t+.25
    aged=col(c,R(.81,1.10))
    if (sin(2.4*i+.79*l+j*8)+cos(1.8*j+i*.7+l*.45)>1.18 and l<3):
     aged=col('686036',.8+.1*l)
    mesh([at(j,a,t),at(j,b,t),at(j,b,s),at(j,a,s)],[(0,1,2,3)],aged)
    if not i:rod(at(j,a,t),at(j,a,s),.033,gold if c!='40453d' else '686655',5)
   p=at(j,a,0);q=at(j,b,0)
   rod(p,q,.036,wood,5);rod(v(p)+[0,0,.022],v(q)+[0,0,.022],.018,'806449',4)
  q=v(at(j,0,0))
  rod(q,q+v([-.09 if q[0]<x else .09,-.069 if q[1]<y else .069,.128]),.035,'79593a',5,.01)
 rod((x-ridge-.04,y,z+h),(x+ridge+.04,y,z+h),.054,'75654c',6)
 for s in [-1,1]:
  rod((x+s*ridge,y,z+h),(x+s*(ridge+.066),y,z+h+.125),.048,gold,5,.018)
def hall(x,y,z,w,d,h,c):
 box(x,y,z+h*.39,w*.9,d*.86,h*.78,'703322')
 for i in range(5):
  u=x+(i-2)*w*.177
  box(u,y-d*.441,z+h*.36,w*.14,.07,h*.62,'52241b')
  for j in [-1,0,1]:
   box(u+j*w*.035,y-d*.441-.042,z+.49*h,.014,.03,h*.31,'956034')
 for s in [-1,1]:
  for j in range(6):
   u=x+(j*.2-.5)*w
   rod((u,y+s*d/2,z),(u,y+s*d/2,z+h*.92),.047,'853923',7)
   box(u,y+s*d/2,z+.8*h,.17,.15,.095,gold)
   box(u,y+s*d/2,z+.056,.144,.146,.111,ivory)
  box(x,y+s*d*.5,z+h*.69,w+.093,.11,.092,'803d29')
  box(x,y+s*d*.5,z+h*.85,w+.26,.16,.124,wood)
 roof(x,y,z+h*.85,w+.61,d+.59,h*.51,c)
 box(x,y,z+h*1.16,w*.82,d*.78,h*.37,'75422d')
 roof(x,y,z+h*1.31,w+.32,d+.32,h*.48,c)
hall(-2.89,.42,4.57,2.34,1.02,.93,'865032')
slab(.46,2.25,10.13,2.16,1.64,.24)
hall(.38,2.4,10.14,1.43,.81,.69,'40453d')
for j in range(5):rail((-.61+j*.43,1.46,10.13),(-.18+j*.43,1.46,10.13),.21,.017,'69472f')
# Small lookout on the ledge above the road.
def pavilion(x,y,z):
 for i in range(6):
  def P(j,r,h):return (x+r*cos(j*pi/3),y+r*sin(j*pi/3),z+h)
  rod(P(i,.55,0),P(i,.55,.91),.043,red,6)
  rail(P(i,.55,0),P(i+1,.55,0),.26,.017,wood)
  rod(P(i,.67,.87),P(i+1,.67,.87),.062,wood)
  for j in range(4):
   def pp(n,k):
    t=n/4
    return (1-t)*v(P(i,k[0],k[1]))+t*v(P(i+1,k[0],k[1]))+v((0,0,(t*2-1)**4*.21*max(0,k[0]-.3)))
   for a,b in zip([(.91,.92),(.53,1.01),(.22,1.22)],[(.53,1.01),(.22,1.22),(.01,1.45)]):
    mesh([pp(j,a),pp(j+1,a),pp(j+1,b),pp(j,b)],[(0,1,2,3)],'79472e')
    if j==0:rod(pp(j,a),pp(j,b),.027,gold)
   rod(pp(j,(.91,.92)),pp(j+1,(.91,.92)),.032,gold)
 rod((x,y,z+1.41),(x,y,z+1.71),.087,'7e6640',6,.007)
pavilion(1.74,-.75,3.94)
# A bright stream in a narrow notch opening to a plunge pool.
rock(4.5,1.16,-.57,1.16,1.66,5.87,'605f52',1,13,top=.7)
rock(5.63,-.09,-.55,.79,1.02,4.88,'9b9284',1,11,.15,0)
rock(4.55,-1.64,-.6,1.94,1.33,1.62,'405641',1,14,top=.93)
blob(4.56,-1.72,1.05,1.5,1.05,.1,'499896',3,18)
for i in range(17):
 x=4.5+(i-8)*.045
 length=4.24+R(-.08,.12)
 c=pick(['76baca','add5de','89bccb','71b0ca','afdce4','d7eff8'])
 def fall(j):
  t=j/12
  return v((x+.039*sin(t*6+i*.7)*t+(x-4.42)*t*t*.52,.16-1.38*t**.32-.33*t-.06*cos(3*i),5.33-length*t))
 for j in range(12):
  p=fall(j);q=fall(j+1);off=v([.033 if i%3 else .049,0,0])
  mesh([p-off,q-off,q+off,p+off],[(0,1,2,3)],c,3)
 blob(*fall(12),.16,.23,R(.13,.34),'c5efea',3,6)
for j in range(24):
 a=R(0,tau)
 blob(4.55+1.39*cos(a),-1.65+.96*sin(a),1.13,.28,.24,R(.18,.48),pick(stone),1)
for x,y,z,h,lean in [(-4.46,-1.07,3.88,1.92,-.24),(-1.27,-.43,4.19,1.71,.13),(-3.68,-2.14,2.77,1.81,-.09),(-5.22,-2.18,2.43,2.19,.2),(-4.38,-4.2,.92,2.16,-.04),(-3.92,-4.94,.84,1.51,.05),(4.04,-4.07,.77,1.81,.16),(5.12,-3.55,.91,1.42,.15),(5.91,-1.81,1,2.33,.06),(.74,.52,4.62,1.82,.26),(2.87,.27,4.65,1.58,.26),(-.65,1.44,7.6,1.21,-.52),(-1.78,1.32,6.62,1.18,-.24)]:
 rock(x,y,-.37,.78,.76,z+.39,'586340',2,9,top=.64)
 pine(x,y,z-.09,h,lean)
 for j in range(3):bush(x+R(-.56,.56),y+R(-.21,.21),z-.04,R(.24,.53))
for j in range(15):
 x=R(-3.51,.3);y=R(-4.1,-3.45)
 z=.94+(y+4.1)*1.84
 bush(x,y,z,R(.34,.66))
for j in range(14):
 x=R(-2.75,-.64);y=R(-3.25,-2.67)
 bush(x,y,2.51+.72*(y+3.25),R(.39,.71))
for j in range(22):
 x=R(-5.6,5.55);y=-sqrt(max(0,6.46**2-x*x))+.26
 if -3.15<x<-.91:continue
 blob(x,y,.57,R(.32,.67),R(.32,.65),R(.29,.64),pick(stone),1)
 if j%2:bush(x,y,.86,R(.29,.57))
# Overlapping shields of granite on the southern face. Vary pitch, joint
# direction and ledge height so the crest reads at both map scales.
for x,y,w,d,top,sx,sy in [
 (-2.4,.35,1.04,.89,7.25,1.14,.69),(-1.65,.16,.92,.97,8.55,.77,.89),
 (-1.09,.28,1.01,.84,9.48,.92,.86),(-.35,.04,1.1,1.05,9.97,.84,1.34),
 (.63,.12,.74,.82,9.76,.48,1.12),(1.38,.04,.73,.72,8.6,.07,.96),
 (2.17,.06,.98,.84,7.44,-.26,.79),(2.94,.53,.81,.81,6.34,-.28,.51),
 (-.87,-.54,.89,.8,7.21,1.02,.72),(.15,-.59,.64,.65,7.94,.77,.73),
 (.84,-.26,.68,.88,6.87,.67,.35),(-1.88,-.11,.63,.68,6.46,.56,.38)]:
 h=top-3.83
 rows=[]
 n=13
 seams=[R(.72,1.23) for i in range(n)]
 ang=R(-.15,.15)
 colour=pick(['989286','a49d8c','857f74','a39f95','98998c'])
 for t,r in [(0,1),(.17,.97),(.43,.8),(.55,.75),(.73,.68),(.9,.54),(.97,.46),(1,.28)]:
  row=[]
  for i in range(n):
   a=i*tau/n+ang+.21*t
   b=r*seams[i]*R(.92,1.09)
   row.append((x+sx*t+w*cos(a)*b,y+sy*t+d*sin(a)*b,3.83+h*t+R(-.08,.08)))
  rows.append(row)
 loft([[(u+.05,y+.38,1.21) for u,y,z in rows[0]]]+rows,colour,1)
 if top<9.5:
  for j in range(3):bush(x+sx+R(-.31,.31),y+sy-.12,top-.08,R(.22,.43))
  if top in [7.21,8.55,7.44,6.46]:pine(x+sx,y+sy-.1,top-.19,1.04,-.49)
for i in range(21):
 x=R(-1.19,2.92);y=R(-.48,.4)
 if x>1.18 and x<2.46:continue
 bush(x,y,R(4.42,5.28),R(.36,.61))
for j in range(13):
 x=R(-.12,3.47);y=R(-1.63,-.82)
 if x<1.42 or y< -1.52:continue
 bush(x,y,3.41,R(.35,.57))
# Restore the outer slopes from the pre-existing terrain seed.
landscape_stream(244448)
for i in range(10):
 x=R(-.67,.67)
 bush(x,-4.18,1.27,R(.31,.49))
for x,y,z,r in [(-4.33,-3.21,2.26,.64),(-4.82,-3.53,1.65,.84),(-4.9,-4.09,1.29,.55),(4.06,-3.12,1.03,.58),(3.63,-2.71,1.33,.43),(-1.16,-1.28,4.6,.36),(-.75,-1.26,4.17,.45),(-.28,-1.12,3.98,.47),(2.45,-1.4,3.29,.53)]:
 bush(x,y,z,r)
for j in range(16):
 a=tau*j/16
 if sin(a)<-.25:continue
 x,y=cos(a)*5.68,sin(a)*4.71+.61
 h=R(2.6,4.2)
 rock(x,y,.73,.63,.72,h-1.04,pick(stone),1,8,-.66*cos(a),-.54*sin(a),.4)
 bush(x-.66*cos(a),y-.54*sin(a),h-.32,.53)
for j in range(7):
 a=j*pi/3
 x,y=4.52+cos(a)*1.11,-1.83+.92*sin(a)
 blob(x,y,1.14,.44,.3,.25,pick(stone),1,7)
for j in range(28):
 a=.15+j*(pi-.3)/27
 x=6.16*cos(a);y=5.3*sin(a)+.36
 z=R(1.02,1.94)
 rock(x,y,-.9,.89,.72,z+.92,pick(stone),1,8,-.23*cos(a),-.27*sin(a),.38)
 bush(x,y,z-.15,R(.45,.82))
 if j%4==0:pine(x,y,z-.19,1.53,.12*cos(a))
for j in range(12):
 x=R(3.85,5.12);y=R(-2.11,-1.51)
 blob(x,y,R(1.13,1.34),.31,.23,R(.14,.42),'c9e7df',3)
# Irregular outcrops cover the cut below the trail. Leave the worn centre free.
for x,y,z,r in [(-3.25,-5.4,.94,.51),(-2.84,-5.67,.79,.32),(-2.45,-5.04,1,.42),
 (-1.78,-4.88,1.12,.37),(-1.45,-4.76,1.13,.33),(-.35,-4.65,1.17,.44),
 (.65,-4.42,1.34,.31),(1.19,-4.1,1.51,.39),(1.72,-4.08,1.69,.51),
 (1.22,-3.83,2.14,.43),(.34,-3.56,2.51,.59),(-.73,-3.13,2.91,.41),
 (-1.23,-2.95,3.02,.57),(-2.12,-2.61,3.36,.56),(-2.87,-2.12,3.76,.38),
 (1.83,-3.91,1.99,.33),(2.07,-3.82,2.09,.25),(2.59,-2.67,2.12,.36),
 (.11,-1.78,3.28,.32),(1.41,-2.21,2.61,.35),(-.97,-1.41,3.67,.34),
 (-1.87,-1.17,4.14,.21),(-3.42,-1.09,4.27,.34),(2.51,-5.27,1.3,.32)]:
 rock(x,y,-.36,r*1.21,r*1.08,z+.35,pick(['676342','5d6234','69613f','525a30']),2,7,top=.56)
 bush(x,y,z-.06,r)
for x,y,z,r in [(-1.68,-2.73,3.35,.35),(-.07,-3.49,2.48,.38),(.81,-3.81,2.22,.35),
 (2.18,-5.39,1.32,.29),(-2.96,-5.79,.93,.23),(-2.2,-5.21,1.05,.21),(-1.32,-6.14,.83,.29)]:
 blob(x,y,z,r,r*.94,r*.62,pick(['706444','777253','826e50']),1)
for j in range(21):
 x=R(-1.26,-.14)
 y=R(-5.11,-4.4)
 turf(x,y,1.08,R(.14,.29))
# Export compact indexed triangles. Bake hemispherical occlusion on vertices.
positions=np.array(V,float);tri=np.array(F,np.int32);colors=np.array(C,np.uint8)
xyz=positions[tri]
ns=np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0])
valid=np.linalg.norm(ns,axis=1)>1e-8
ns=ns[valid];tri=tri[valid];colors=colors[valid]
def normalise(a):return a/np.maximum(np.linalg.norm(a,axis=1)[:,None],.0000001)
smooth=np.zeros_like(positions)
for k in range(3):np.add.at(smooth,tri[:,k],normalise(ns))
smooth=normalise(smooth)
smooth[np.linalg.norm(smooth,axis=1)<.001]=[0,0,1]
norm=normalise(ns)
# Flat carpentry and beveled transitions on crags and trees.
blend=np.array([1,.61,1,1,0])[colors[:,3]]
colors[colors[:,3]==4,3]=0
normals=normalise((norm[:,None,:]*(1-blend[:,None,None])+smooth[tri]*blend[:,None,None]).reshape(-1,3))
P=positions.astype('<f4')
AO=np.ones(len(P),np.float32)
with tempfile.TemporaryDirectory() as d:
 exe=d+'/shade'
 subprocess.check_call(['g++','-O3',str(Path(__file__).with_name('shade.cpp')),'-o',exe])
 data=struct.pack('<ii',len(P),len(tri))+P.tobytes()+tri.tobytes()
 AO=np.frombuffer(subprocess.check_output([exe],input=data),dtype='<f4')
raw=np.empty((tri.size,14),np.uint8)
def axis(arr):return arr[:,[0,2,1]]*[1,1,-1]
raw[:,:6]=np.rint(axis(P[tri.ravel()])*2000).astype('<i2').copy().view('u1').reshape(-1,6)
raw[:,6:9]=np.rint(axis(normals)*127).astype('i1').view('u1')
raw[:,9:13]=colors.repeat(3,axis=0)
raw[:,13]=np.uint8(AO[tri.ravel()]*255)
unique,inv=np.unique(raw,axis=0,return_inverse=True)
vertices=unique[:,:6].copy().view('<i2').astype('<f4')/2000
normals=unique[:,6:9].copy().view('i1').astype('<f4')/127
tint=unique[:,9:12].astype(float)/255
ao=(unique[:,13]/255)[:,None]
mat=unique[:,12]
rgb=tint*(.56+.44*ao)
rgb[mat==3]=tint[mat==3]
rgba=np.column_stack([rgb,(mat+1)*.2]).astype('<f4')
# Godot winds front faces clockwise.
indices=inv.reshape(-1,3).astype('<i4')
out=b''.join(struct.pack('<I',a.nbytes)+a.tobytes() for a in [vertices,normals,rgba,indices[:,::-1]])
asset=Path('game/themes/jade/heng5313.bin')
asset.write_bytes(b'HNG3'+struct.pack('<I',len(out))+zlib.compress(out,9))
print(len(vertices),len(indices),vertices.min(0),vertices.max(0),len(out),asset.stat().st_size)
# Standalone glTF uses linear vertex colors, no external files.
views=[];acc=[];binbuf=bytearray()
def insert(a,fmt,ctype=5126):
 views.append(dict(buffer=0,byteOffset=len(binbuf),byteLength=a.nbytes))
 binbuf.extend(a.tobytes())
 acc.append(dict(bufferView=len(views)-1,componentType=ctype,count=len(a),type=fmt))
 return len(acc)-1
insert(vertices,'VEC3');acc[0].update(min=vertices.min(0).tolist(),max=vertices.max(0).tolist())
insert(normalise(normals).astype('<f4'),'VEC3')
insert(np.power(rgb,2.2).astype('<f4'),'VEC3')
insert(indices.ravel().astype('<u4'),'SCALAR',5125)
gltf={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':'Hengshan','mesh':0}],
'meshes':[{'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'COLOR_0':2},'indices':3,'material':0}]}],
'materials':[{'doubleSided':True,'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.91}}],
'buffers':[{'byteLength':len(binbuf)}],'bufferViews':views,'accessors':acc}
js=json.dumps(gltf,separators=(',',':')).encode()
js+=b' '*(-len(js)%4)
Path('hengshan.glb').write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(binbuf),len(js),b'JSON')+js+struct.pack('<I4s',len(binbuf),b'BIN\0')+binbuf)
