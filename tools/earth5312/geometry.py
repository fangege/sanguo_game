# Blender 4.3.2, run in tools/earth5312 with blender -b -t 3 -P build.py
import struct,zlib,math,random
from pathlib import Path
from math import pi,sin,cos
from mathutils import Vector as V
from collections import defaultdict
random.seed(93)
rand=random.uniform
pick=random.choice
colors={'wood':'502d22','post':'793b27','oak':'945031','board':'773629','black':'2e2220','bronze':'ba8848','iron':'413a36','plaster':'ead2a6','red':'a33122','gold':'f1be68','rock':'806849','rust':'996f46','grit':'5b5040','grass':'887740','blade':'b29b58','olive':'736436','clay':'bb8c57','soil':'bf8950'}
colors.update(oldreed='ac803e',reed='ab7a3c',dust='906440',daub='c79860',thatch='98692c',straw='d0a34c',hay='c09347',timber='644027',beam='58371f',bark='47311f',lath='957048',lime='d8b679',brown='89542b',jar='9e4d2d',rim='b96f44',coal='31281e',leaf='707530',leaf2='889038',leaf3='515f27',leaf4='aca342',canvas='c8925d',shade='a55736',sage='72744b',ash='9d825e',water='41554e',earth='9c693d')
groups=defaultdict(lambda: [[],[],[]])
group='Wall'
transform=lambda v:v
def poly(vs,fs,k):
 # Keep continuous roofs and walls. Thin trim, small pots and
 # grass disappear before the structural parts on the distant mesh.
 dims=sorted(max(x[i] for x in vs)-min(x[i] for x in vs) for i in range(3))
 if group in ['Footing','Greenery'] and dims[-1]<(.56 if fine else 1.):return
 if group in ['Greenery','Yard','Tools'] and dims[-1]<(.72 if fine else 1.2):return
 if not fine and group in ['Yard','Tools','Access','Footing']:return
 if not fine and group=='Gallery' and k=='post' and dims[-1]>2.:pass
 elif group!='Bastions' and k not in ['soil','oldreed','reed','daub','dust','red','gold']:
  if dims[-1]<(.46 if fine else 1.) or dims[1]<(.105 if fine else .21):return
 if k=='soil' and len(vs)==40:
  if dims[-1]<4. or not fine:
   # Two rings for the merlons.
   corners=[0,2,4,6] if dims[-1]<4. else list(range(8))
   n=len(corners)
   vs=[vs[i+j] for j in (0,32) for i in corners]
   fs=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 v,f,t=groups[group]
 start=len(v)
 v.extend([transform(i) for i in vs])
 for face in fs:
  f.append(tuple(i+start for i in face))
  t.append(k)
def rect(x,y,w,d,b,z):
 return [(x+u,y+v,z) for u,v in [(-w/2+b,-d/2),(w/2-b,-d/2),(w/2,-d/2+b),(w/2,d/2-b),(w/2-b,d/2),(-w/2+b,d/2),(-w/2,d/2-b),(-w/2,-d/2+b)]]
def loft(r,k):
 n=len(r[0]);a=len(r)-1
 fs=[tuple(reversed(range(n))),tuple(range(a*n,(a+1)*n))]
 for j in range(a):
  for i in range(n):
   l=j*n+i;u=j*n+(i+1)%n
   fs.append((l,u,u+n,l+n))
 poly(sum(r,[]),fs,k)
def box(x,y,z,w,d,h,k):
 loft([[(x+u*w*.5,y+v*d*.5,z+q*h*.5) for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]] for q in [-1,1]],k)
def beam(a,b,r,k,n=8,t=None):
 n=min(n,5 if fine else 4)
 a=V(a);b=V(b);dir=(b-a).normalized()
 u=dir.orthogonal().normalized();v=dir.cross(u)
 loft([[p+(u*cos(j*2*pi/n)+v*sin(j*2*pi/n))*rad for j in range(n)] for p,rad in [(a,r),(b,t or r)]],k)
def soil(x,y,z,w,d,h,s,b=.16,top=.09,shift=0):
 rings=[]
 for a,r in [(0,0),(.11,.12),(.50,.55),(.93,.945),(1,1)]:
  cap=top if a==1 else 0
  ring=rect(x+shift*r,y,w-2*(s*r+cap),d-2*(s*r+cap),b,z+h*a)
  rings.append([(xx+rand(-.024,.024),yy+rand(-.026,.026),zz+(rand(-.037,.037) if a>0 else 0)) for xx,yy,zz in ring])
 loft(rings,'soil')
def batt(x,y,z,length,num,rotate=False):
 step=length/num
 def loc(a):return (x,y+a) if rotate else (x+a,y)
 def make(l,w,z,h,a):
  xx,yy=loc(a)
  soil(xx,yy,z,w if rotate else l,l if rotate else w,h,.045,.075,.045)
 make(length,.55,z-.12,.55,0)
 for j in range(num):
  a=(j+.5)*step-length/2
  make(step*.64,.515,z+.32,rand(.55,.67),a)
def stake(x,y,z0,h):
 beam((x,y,z0),(x,y,z0+h),.09,'wood',9,.055)
 beam((x,y,z0+h),(x,y,z0+h+.33),.092,'bronze',6,.008)
 for z in [h-.14,h-1.45]:beam((x,y,z0+z),(x,y,z0+z+.08),.086,'bronze')
 def point(u,v):
  return (x+u*2.22,y+.24*sin(u*6.3+v*.42)*u+.12*sin(8.7*u),z0+h-.17-v*1.24-.28*sin(u*3.25)+.065*sin(u*9+v))
 for i in range(8):
  for j in range(6):
   if i>=7 and j in [1,4]:continue
   vs=[point((i+l)/8,(j+m)/6) for l,m in [(0,0),(0,1),(1,1),(1,0)]]
   k='gold' if j in [0,5] or abs(i-3.5)+abs(j-2.5)==2 else 'red'
   poly(vs,[(0,1,2,3)],k)
def rubble(x,y,z,r):
 n=pick([5,6,7]);rot=rand(0,5);d=rand(.54,.88)
 loft([[(x+r*scale*rand(.78,1.15)*cos(i*2*pi/n+rot),y+r*scale*d*sin(i*2*pi/n+rot),z+r*(lev+rand(-.08,.08))) for i in range(n)] for scale,lev in [(.84,-.25),(1,.22),(.65,.73)]],pick(['grit','rock','rust','rock']))
def tuft(x,y):
 for i in range(10):
  a=rand(-pi,pi);w=rand(.013,.032);d=rand(.03,.235);z=rand(.08,.39)
  p=V((x+rand(-.065,.065),y+rand(-.065,.065),.004));l=V((w*cos(a),w*sin(a),0))
  poly([p-l,p+l,p+V((d*sin(a),-d*cos(a),z))],[(0,1,2)],pick(['grass','blade','olive']))
# Rammed-earth curtains and forward flanking platforms, front faces -Y
for s in [-1,1]:
 group='Curtain'
 soil(s*6.57,0,-.035,9.36,4.92,4.61,.655,.21)
 batt(s*6.48,-1.47,4.565,6.08,5)
 for j in range(7):
  x=s*(3.6+j*.86)
  beam((x,-1.76,4.06),(x,-2.035,4.06),.081,'wood',8)
 group='Bastions'
 soil(s*10.65,-.86,-.045,5.06,6.97,5.11,.755,.36,.135)
 batt(s*10.65,-3.21,5.04,3.28,3)
 for e in [-1,1]:
  batt(s*10.65+1.47*e,-1.95,5.04,2.33,2,True)
 batt(s*10.65+1.47*s,.36,5.04,2.35,2,True)
 batt(s*10.65+.58*s,1.55,5.04,1.84,2)
 for j in range(4):
  x=s*10.65+(j-1.5)*.76
  beam((x,-3.53,4.43),(x,-3.86,4.43),.087,'wood',7)
 stake(s*10.6,-1.45,5.03,3.32)
 group='Gatehouse'
 # vertical inner cheeks, outer slope
 soil(s*3.22,-.59,-.04,3.33,6.19,5.25,.51,.21,.075,-s*.49)
 box(s*1.575,-.5,2.0,.24,4.96,4,'wood')
 for y in [-3.01,-2.44,-1.84,1.76]:
  box(s*1.52,y,1.94,.24,.27,3.88,'post')
  box(s*1.52,y,.22,.36,.36,.44,'grit')
  box(s*1.48,y,3.68,.47,.4,.23,'oak')
 box(0,s*.0-1.,4.48,3.21,4.26,1.23,'wood') if s==1 else None
 for j in range(6):
  box(s*(.138+.24*j),-1.65,1.94,.233,.21,3.82,'board' if j%2 else 'post')
 for zz in [.33,1.23,2.48,3.33]:
  box(s*.73,-1.791,zz,1.415,.09,.145,'iron')
  for k in range(4):
   xx=s*(.19+k*.35)
   beam((xx,-1.81,zz),(xx,-1.89,zz),.058,'bronze',7,.036)
 for x in [.072,1.375]:box(s*x,-1.786,1.91,.097,.095,3.76,'black')
 beam((s*.34,-1.78,1.92),(s*.34,-1.89,1.92),.18,'bronze',8,.14)
 for j in range(12):
  def ring(i):return (s*.34+.15*cos(i*pi/6),-1.912,1.76+.17*sin(i*pi/6))
  beam(ring(j),ring(j+1),.032,'bronze',5)
 for j in range(4):
  box(s*(1.87+.695*j),-3.31,4.91,.20,.59,.24,'wood')
 group='Footing'
 for i in range(62):
  x=rand(1.85,13)
  y=-4.33 if x>8.15 else -3.65 if x<4.85 else -2.51
  y-=rand(-.12,.44)
  r=rand(.065,.31)
  if i%3==0:tuft(x*s,y-.18)
  else:rubble(x*s,y,.0,r)
 for j in range(13):
  y=rand(-4,2.52);rubble(13.19*s,y,0,rand(.08,.29))
 for j in range(11):rubble(s*rand(2.8,12),2.65,0,rand(.09,.24))
group='Gatehouse'
for j in range(8):box(0,-3.05+j*.63,3.855,3.35,.27,.22,'wood')
box(0,-3.11,4.51,3.45,.47,1.14,'post')
for zz in [4.03,4.96]:box(0,-3.24,zz,3.92,.43,.2,'wood')
box(0,-3.413,4.54,1.77,.14,.685,'bronze')
box(0,-3.50,4.54,1.68,.06,.60,'black')
# simple concentric lozenge crest on lintel
for x in [-.46,0,.46]:
 for a in range(4):
  def pt(i):return (x+.19*cos(i*pi/2),-3.556,4.54+.205*sin(i*pi/2))
  beam(pt(a),pt(a+1),.024,'gold',4)
for z,w,d,h,col in [(5.16,8.22,5.28,.24,'black'),(5.34,8.39,5.41,.175,'oak'),(5.49,8.12,5.22,.13,'wood')]:box(0,-.59,z,w,d,h,col)
group='Gallery'
for s in [-1,1]:
 y=-.59+1.9*s
 for x in [-3.45,-2.07,-.69,.69,2.07,3.45]:
  beam((x,y,5.53),(x,y,7.95),.136,'post',10)
  box(x,y,5.67,.35,.35,.25,'wood')
  for z,w,d,c in [(7.45,.36,.39,'oak'),(7.6,.59,.72,'wood'),(7.78,.86,.94,'post')]:
   box(x,y,z,w,d,.16,c)
  beam((x,y,7.09),(x,y+s*.66,7.88),.083,'oak',4)
 for h in [5.73,6.31,7.41,7.89]:box(0,y,h,7.38,.17,.139,'wood')
 for j in range(25):
  x=(j-12)*.277
  box(x,y,6.02,.059,.087,.58,'post')
 for x in [-2.76,2.76]:
  box(x,y-s*.045,6.76,1.28,.085,1.10,'plaster')
  for i in range(7):box(x+(i-3)*.143,y+s*.023,6.87,.064,.069,.78,'post')
  box(x,y+.061*s,6.56,1.28,.09,.086,'wood')
 for j in range(3):
  beam((3.45*s,-.59+(j-1)*.95,5.54),(3.45*s,-.59+(j-1)*.95,7.91),.131,'post',8)
 for z in [5.73,6.31,7.43,7.89]:box(3.45*s,-.59,z,.16,4.06,.13,'wood')
 for j in range(14):box(3.45*s,-2.45+j*.287,6.02,.08,.07,.57,'oak')
# Four overlapping reed courses with a light splay at the base.
group='Roof'
rs=random.Random(58)
def skin(a,u,t,h=0):
 w=4.53-2.31*t;d=2.96*(1-t)+.008*t
 return V(([u*w,w,-u*w,-w][a],-.59+[d,-d*u,-d,d*u][a],7.995+1.935*t+.14*t*t+h+.04*u*u))
box(0,-.59,7.916,8.02,4.82,.14,'wood')
for a in range(4):
 n=7 if fine else 3
 for j in range(4):
  low=.25*j-.031; high=min(1,.25*(j+1)+.006)
  top=.155+.057*j
  xs=[rs.uniform(-.021,.012) for i in range(n+1)]
  xs[0]=xs[-1]=0
  for i in range(n):
   u=2*i/n-1;v=2*(i+1)/n-1
   pu=low+xs[i];pv=low+xs[i+1]
   A=skin(a,u,pu,top);B=skin(a,v,pv,top)
   C=skin(a,v,high,top);D=skin(a,u,high,top)
   base=.32 if j==0 else .16
   sub=V((0,0,base))
   poly([A,B,C,D,A-sub,B-sub,C-sub,D-sub],[(0,3,2,1),(0,1,5,4),(4,5,6,7)],'oldreed')
 # Dark pole under each eave, ends of supporting rafters.
 beam(skin(a,-1,.028,-.18),skin(a,1,.028,-.18),.083,'beam',7)
 for j in range(13 if not a%2 else 8):
  u=(j+.5)*2/(13 if not a%2 else 8)-1.
  beam(skin(a,u,-.012,-.204),skin(a,u,.34,-.49),.076,'timber',7)
 # Wind battens at the hips and over the reed bundles.
 for u in ([-1,-.74,-.49,-.245,0,.245,.49,.74] if not a%2 else [-1,-.56,0,.56]):
  beam(skin(a,u,-.033,.20),skin(a,u,1,.382),.065 if u==-1 else .037,'timber' if u==-1 else 'lath',6)
# Bundled crest tied down with cord, no tile caps.
for side in [-1,1]:
 beam((-2.44,-.59+.113*side,10.392),(2.44,-.59+.113*side,10.392),.148,'thatch',9)
beam((-2.46,-.59,10.515),(2.46,-.59,10.515),.106,'hay',8)
for j in range(12):
 x=-2.32+j*.422
 for k in range(7):
  def rope(i):return (x,-.59+.28*cos(i*pi/7),10.364+.273*sin(i*pi/7))
  beam(rope(k),rope(k+1),.028,'beam',5)

# Timber ladders on the inward face
group='Access'
for s in [-1,1]:
 for j in [-1,1]:
  beam((s*6.65+j*.43,3.97,.05),(s*6.65+j*.43,1.59,5.03),.094,'wood',7)
 for i in range(13):
  z=.255+i*.35;y=3.97-(z-.05)*2.38/4.98
  beam((s*6.65-.48,y,z),(s*6.65+.48,y,z),.071,'oak',6)
group="Gatehouse"
for j in range(5):
 box(0,-1.96-j*.415,.028,3.04,.407,.123,"rock")
# Side and rear walls.
group='Return'
for s in [-1,1]:
 soil(s*10.65,10.6,-.06,4.92,21.45,4.62,.655,.16)
 batt(s*12.12,10.6,4.54,18.65,15,True)
 soil(s*10.65,21.61,-.045,5.06,5.8,5.11,.755,.36,.135)
 batt(s*10.65,23.31,5.04,3.28,3)
 batt(s*12.12,21.72,5.04,2.77,2,True)
soil(0,21.2,-.035,22.45,4.92,4.61,.655,.21)
batt(0,22.67,4.565,18.72,15)

random.seed(828)
group="Street"
def local(x=0,y=0,z=0,a=0):
 global transform
 transform=lambda pt:(x+pt[0]*cos(a)-pt[1]*sin(a),y+pt[0]*sin(a)+pt[1]*cos(a),z+pt[2])
def turn(x,y,levels,col,n=12):
 n=min(n,7 if fine else 6)
 loft([[(x+r*cos(i*2*pi/n),y+r*sin(i*2*pi/n),z) for i in range(n)] for z,r in levels],col)
def jar(x,y,r,z=0):
 turn(x,y,[(z+r*h,r*w) for h,w in [(0,.55),(.36,.93),(.92,1),(1.37,.72),(1.45,.6),(1.62,.63)]],'jar',10)
 turn(x,y,[(z+r*1.57,r*.75),(z+r*1.73,r*.72)],'rim',10)
 turn(x,y,[(z+r*1.73,r*.53),(z+r*1.74,r*.52)],'black',10)
def fence(x,y,xx,yy,n):
 for i in range(n+1):
  t=i/n;tx=x+(xx-x)*t;ty=y+(yy-y)*t
  beam((tx,ty,0),(tx+rand(-.04,.04),ty+rand(-.04,.04),rand(.73,1.02)),.055,'timber',5,.04)
 for h in [.26,.61]:beam((x,y,h),(xx,yy,h+.04),.048,'lath',6)
def roofstraw(w,d,h,rise,aged=False):
 # Loose courses of reed stalks with a continuous bound ridge.
 for side in [-1,1]:
  for k in range(3):
   a=k/3;b=min(1.01,(k+1)/3+.06)
   def p(t,i,z):
    return (i*(w*.5-.22*t+.025*k),side*d*.5*(1-t),h+rise*t+z+.05*k+.078*i**4)
   n=4 if fine else 2
   for j in range(n):
    u=j*2/n-1;v=(j+1)*2/n-1
    poly([p(a,u,-.12),p(a,v,-.12),p(a,v,.09),p(a,u,.09),p(b,u,-.095),p(b,v,-.095),p(b,v,.09),p(b,u,.09)],[(0,1,2,3),(3,2,6,7),(0,4,5,1),(4,7,6,5),(0,3,7,4),(1,5,6,2)],'oldreed' if aged else 'reed')
  for sx in [-1,1]:
   beam((sx*(w*.5-.11),side*(d*.5-.09),h-.1),(sx*(w*.5-.26),0,h+rise+.07),.09,'beam',6)
  for j in range(1,int(w)):
   x=(j/int(w)-.5)*(w-.17)
   beam((x,side*(d*.5-.09),h+.16),(x*.9,0,h+rise+.23),.034,'lath',5)
  beam((-w*.47,side*.09,h+rise+.26),(w*.47,side*.09,h+rise+.26),.111,'thatch',8)
 for k in range(int(w*2)):
  x=(k/(int(w*2)-1)-.5)*w*.9
  beam((x,-.19,h+rise+.22),(x,.19,h+rise+.22),.063,'timber',6)
def house(x,y,w,d,H,a,main=False):
 z=.52 if main else .14
 local(x,y,z,a)
 rise=d*.4+.39
 box(0,0,-z*.54,w+.53,d+.49,z*1.10,'earth')
 if main:
  for j in range(4):box(0,-d*.5-.34-.24*j,-.52+.054*(4-j),2.1,.32,.108*(4-j),'ash')
 loft([rect(0,0,w,d,.1,0),rect(0,0,w-.16,d-.14,.15,H)],'daub')
 box(0,0,.105,w+.05,d+.05,.21,'earth')
 for s in [-1,1]:
  x0=s*(w*.5-.1)
  poly([(x0,-d*.5,H-.2),(x0,d*.5,H-.2),(x0,0,H+rise+.02)],[(0,1,2)],'daub')
  for f in [-1,1]:
   beam((s*(w*.5-.055),f*(d*.5-.018),0),(s*(w*.5-.055),f*(d*.5-.018),H),.078,'beam',7)
  box(0,s*d*.5,H-.13,w+.22,.18,.22,'beam')
  box(s*w*.5,0,H-.13,.16,d+.1,.14,'beam')
  box(s*w*.5,0,H*.55,.08,.67,.67,'coal')
  for j in range(4):box(s*(w*.5+.046),j*.14-.21,H*.55,.048,.044,.61,'lath')
  for j in range(4):
   xx=s*w*(j+.5)/8
   beam((xx,-d*.5-.32,H-.12),(xx,-d*.5+.05,H-.09),.061,'timber',6)
  if main:
   for j in [.16,.45]:
    beam((w*j*s,-d*.5-.56,-.32),(w*j*s,-d*.5-.56,H-.32),.095,'beam',7)
   for j in range(2):box(w*.285*s,-d*.5-.57,.18+.43*j,w*.30,.093,.08,'lath')
   for j in range(7):box(w*(.16+.04*j)*s,-d*.5-.57,.29,.066,.066,.69,'timber')
  xw=w*.305*s
  box(xw,-d*.5-.023,H*.56,.98 if main else .59,.10,.89,'beam')
  box(xw,-d*.5-.09,H*.56,.85 if main else .5,.047,.72,'coal')
  for j in range(5):box(xw+(j-2)*(.16 if main else .09),-d*.5-.125,H*.56,.035,.033,.73,'brown')
  box(xw,-d*.5-.125,H*.56-.22,.84 if main else .49,.045,.04,'lath')
  box(xw,-d*.5-.125,H*.56-.46,1.05 if main else .66,.24,.095,'lath')
 door=1.61 if main else .96
 ht=H*.79
 box(0,-d*.5-.06,ht/2,door+.15,.14,ht+.12,'bark')
 for j in range(6):box(door*((j+.5)/6-.5),-d*.5-.148,ht*.49,door/6-.012,.045,ht-.045,'timber' if j%2 else 'brown')
 for k in [.22,.78]:box(0,-d*.5-.19,ht*k,door,.086,.091,'bark')
 box(0,-d*.5-.14,ht+.04,door+.38,.24,.16,'beam')
 if main:
  box(0,-d*.5-.45,H-.35,w+.42,.22,.24,'beam')
  box(0,-d*.5-.35,H-.03,w+.48,1.05,.2,'thatch')
  box(0,-d*.5-.8,H-.18,w+.6,.19,.16,'timber')
 roofstraw(w+.66,d+(.99 if main else .66),H,rise,main or (x<0 and y<10) or (x>0 and y>14))
 if not main:
  box(w*.29,d*.24,H+.65,.38,.42,1.89,'earth')
  box(w*.29,d*.24,H+1.61,.47,.51,.15,'ash')
  box(w*.29,d*.24,H+1.69,.27,.31,.03,'coal')
 local()
box(0,10.55,-.24,17.2,17.1,.48,'dust')
group='Hall'
house(0,16.04,6.63,3.72,3.43,0,True)
group='Huts'
house(-5.85,16,3.28,3.51,2.63,.04)
house(5.92,15.94,3.43,3.68,2.47,-.06)
house(-5.61,10.86,3.69,3.21,2.58,-pi/2-.02)
house(-5.46,6.10,3.21,3.34,2.23,.025)
house(5.32,6.19,3.58,3.47,2.46,pi/2-.067)
group='Granary'
def binstore(x,y,r):
 local(x,y)
 for sx in [-1,1]:
  for sy in [-1,1]:
   box(sx*.55*r,sy*.55*r,.31,.2,.2,.62,'beam')
 turn(0,0,[(.48,r*.93),(.67,r),(2.54*r,r*.94)],'daub',14)
 for h in [.6,1.,1.65,2.39]:
  z=h*r
  turn(0,0,[(z,r+.02),(z+.082,r+.02)],'timber',14)
 for j in range(14):
  x,y=cos(j*pi/7),sin(j*pi/7)
  beam((x*r,y*r,.48),(x*r*.954,y*r*.954,2.55*r),.039,'lath',5)
 for k in range(3):
  z=(2.44+k*.43)*r;b=(1.21-.33*k)*r
  turn(0,0,[(z,b),(z+.114,b),(z+.65*r,b-.47*r)],'reed',22)
  for j in range(42):
   a=j*pi/21
   def stalk(a,b,h):return (b*cos(a),b*sin(a),h)
   poly([stalk(a,b,z-rand(.02,.145)),stalk(a+.14,b,z-.02),stalk(a+.05,b-.09,z+.3)],[(0,1,2)],pick(['hay','thatch','straw']))
 beam((0,0,3.37*r),(0,0,4.06*r),.135,'thatch',7,.047)
 box(0,-r,1.36,.54,.12,.54,'timber')
 box(0,-r-.08,1.36,.38,.05,.39,'coal')
 local()
binstore(4.17,11.31,1.02)
binstore(6.77,11.42,.91)
fence(3.04,9.5,4.65,9.5,5);fence(5.64,9.5,7.89,9.5,7)
fence(3,9.5,3,12.49,9)
group='Yard'
# Wheelbarrow-sized two wheeled wooden cart in the forecourt
local(-2.63,5.93,0,-.29)
for s in [-1,1]:
 x=s*.61
 for j in range(14):
  a=j*pi/7;b=(j+1)*pi/7
  p=(x,cos(a)*.51,.54+sin(a)*.51)
  q=(x,cos(b)*.51,.54+sin(b)*.51)
  beam(p,q,.056,'bark',5)
  if j%2==0:beam((x,0,.54),p,.037,'lath',5)
 beam((s*.37,-2.05,.11),(s*.37,.82,.74),.061,'timber',6)
 for j in [-1,1]:box(s*.47,j*.68,.91,.076,.08,.61,'beam')
 for k in range(2):box(s*.48,0,.83+.18*k,.1,1.61,.12,'brown')
beam((-.75,0,.54),(.75,0,.54),.084,'brown')
box(0,0,.67,1,1.69,.17,'timber')
for j in range(8):
 beam((-.38,-.59+j*.15,.82),(.38,-.57+j*.15,.82),.088,'lath',6)
local()
# Communal well
local(-1.96,9.26)
for j in range(12):
 a=j*pi/6;b=(j+.947)*pi/6
 loft([[(r*cos(t),r*sin(t),z) for t,r in [(a,.54),(a,.76),(b,.76),(b,.54)]] for z in [0,.66+rand(-.015,.018)]],'ash' if j%3 else 'rock')
turn(0,0,[(.22,.55),(.23,.55)],'water')
for s in [-1,1]:
 beam((s*.85,0,0),(s*.85,0,2.12),.085,'timber')
beam((-1.12,0,1.93),(1.12,0,1.93),.086,'beam')
beam((-.31,0,1.93),(.31,0,1.93),.16,'hay',10)
beam((0,-.135,.31),(0,-.135,1.94),.021,'thatch',5)
beam((1.11,0,1.93),(1.11,0,1.56),.052,'bark')
beam((1.11,0,1.56),(1.39,0,1.56),.038,'lath')
local()
for x,y in [(-3.06,11.22),(-3.07,10.68),(1.44,13.7),(-3.16,13.85),(6.95,13.16),(7.42,13.23),(2.82,5.68),(2.95,4.43),(-4.2,3.83),(-1.49,8.39)]:
 jar(x,y,rand(.195,.289))
# Sun-dried goods under a patched cloth awning
for x in [1.96,3.46]:
 for y in [6.52,8.12]:
  beam((x,y,0),(x,y,1.88+(x-1.96)*.34),.049,'beam',5)
 beam((x,6.44,1.87+(x-1.96)*.34),(x,8.16,1.87+(x-1.96)*.34),.056,'lath')
for i in range(6):
 y=6.43+i*.29
 for k in range(4):
  def pt(t,y):return (1.88+1.67*t,y,1.91+.5*t-.136*sin(pi*t))
  poly([pt(k/4,y),pt((k+1)/4,y),pt((k+1)/4,y+.29),pt(k/4,y+.29)],[(0,1,2,3)],'shade' if i%3==0 else 'canvas')
 poly([pt(0,y),pt(0,y+.29),(1.88,y+.29,1.68),(1.88,y,1.7)],[(0,1,2,3)],'shade' if i%3==0 else 'canvas')
box(2.28,7.29,.44,.69,1.67,.65,'timber')
for j in range(3):
 turn(2.24,6.76+j*.53,[(.77,.16),(.94,.24)],'hay',9)
 turn(2.24,6.76+j*.53,[(.938,.21),(1.023,.084)],['straw','jar','olive'][j],9)
# stacks of split wood, straw and straw mats
for j in range(4):
 for k in range(5-j):
  y=4.73+k*.198+j*.099
  beam((5.08,y,.11+j*.17),(rand(5.91,6.1),y,.11+j*.17),.103,'timber',7)
for x,y,r in [(-7.07,8.41,.48),(-6.13,8.39,.41),(7.41,8.7,.56),(6.38,8.63,.44),(-6.81,13.32,.49)]:
 turn(x,y,[(.01,r*.93),(.48,r),(.92,r*.83),(1.36,r*.27)],'reed',11)
 turn(x,y,[(.53,r+.01),(.59,r+.01)],'brown')
 beam((x,y,.86),(x,y,1.51),.044,'timber')
group='Greenery'
def crown(p,r,k):
 local(*p)
 n=8
 offs=[rand(-.1,.1) for i in range(n)]
 loft([[(r*(w+offs[j])*cos(j*2*pi/n+t),r*.89*(w+offs[j])*sin(j*2*pi/n+t),h*r+rand(-.14,.14)*r) for j in range(n)] for w,h,t in [(.37,-.61,0),(.93,-.26,.22),(.82,.28,0),(.33,.64,.21)]],k)
 local()
def tree(x,y,h):
 base=V((x,y,0));a=base+V((.11,-.03,h*.44))
 beam(base,a,.155,'bark',7,.115)
 for j in range(7):
  theta=2.4*j;p=base+V((.89*cos(theta),.82*sin(theta),h*(.68+j*.047)))
  beam(a,p,.085,'timber',6,.039)
  crown(p,.72 if j%2 else .84,['leaf3','leaf3','leaf','leaf','leaf2','leaf4','leaf2'][j])
 crown(base+V((0,0,h*1.047)),.84,'leaf2')
tree(-4.37,12.82,3.57)
tree(2.53,3.95,3.05)
for x,y in [(2.25,10.92),(-2.77,3.42),(-3.42,8.05),(-6.33,12.98),(6.96,8.29),(-2.27,13.12)]:
 for i in range(5):
  crown((x+rand(-.37,.37),y+rand(-.21,.21),.26),rand(.22,.43),pick(['olive','leaf3','leaf2','leaf']))
for i in range(160):
 x=pick([-1,1])*rand(1.28,7.87);y=rand(2.75,18)
 if i%3==0:tuft(x,y)
 else:rubble(x,y,0,rand(.025,.102))

group="Tools"
# Firewood against the forecourt wall, rough split fence and earthenware.
fence(-7.67,3.21,-6.72,3.21,4)
fence(-4.52,3.26,-3.61,3.26,4)
for k in [0,1,2]:
 for j in range(4-k):
  x=-3.78+j*.148+k*.075
  beam((x,5.87,.085+.135*k),(x,6.81,.085+.135*k),.083,'timber' if j%2 else 'lath',7)
for j in range(3):
 x=1.68+j*.33
 turn(x,12.88+.09*j,[(.01,.135),(.16,.16),(.29,.127),(.34,.064)],'canvas',8)
 turn(x,12.88+.09*j,[(.26,.146),(.294,.14)],'timber',9)
for i in range(4):
 x=-1.68-i*.41
 beam((x,12.8,0),(x+.17,13.52,1.45),.031,"lath",5)
 box(x,12.80,.092,.23,.074,.157,"iron")

