"""Heroes of the Han • 3 original architectural families. Blender 4.3: blender -b --factory-startup -P build_hero_cities.py"""
import bpy, math, random, os, sys
from mathutils import Vector
from math import sin,cos,pi
ROOT=os.path.dirname(os.path.abspath(__file__))
ASSETS=os.path.join(ROOT,'assets'); PREVIEW=os.path.join(ROOT,'preview')
os.makedirs(ASSETS,exist_ok=True);os.makedirs(PREVIEW,exist_ok=True)
P={}; B={}; R=random.Random(137)
def reset(palette):
 global P,B
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 P={};B={}
 for name,h in palette.items():
  rgb=tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
  # sRGB colors become linear for glTF and Blender PBR.
  lin=tuple(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in rgb)
  m=bpy.data.materials.new(name);m.diffuse_color=(*lin,1);m.use_nodes=True
  bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*lin,1);bs.inputs['Roughness'].default_value=.82
  P[name]=m;B[name]=[[],[]]
def poly(v,f,mat):
 vs,fs=B[mat];n=len(vs);vs.extend(v);fs.extend(tuple(n+i for i in face) for face in f)
def box(x,y,z,w,d,h,mat,ang=0):
 c,s=cos(ang),sin(ang);v=[(x+u*c-v*s,y+u*s+v*c,z+t) for t in (0,h) for u,v in [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]]
 poly(v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],mat)
def cyl(x,y,z,r,h,mat,n=12,r2=None):
 r2=r if r2 is None else r2
 vs=[(x+rr*cos(2*pi*i/n),y+rr*sin(2*pi*i/n),z+zz) for rr,zz in ((r,0),(r2,h)) for i in range(n)]
 poly(vs,[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],mat)
def sphere(x,y,z,rx,ry,rz,mat,n=9,rings=5):
 vs=[(x,y,z-rz)]
 for j in range(1,rings):
  a=-pi/2+pi*j/rings
  vs.extend((x+rx*cos(a)*cos(2*pi*i/n),y+ry*cos(a)*sin(2*pi*i/n),z+rz*sin(a)) for i in range(n))
 vs.append((x,y,z+rz));top=len(vs)-1
 fs=[(0,1+(i+1)%n,1+i) for i in range(n)]
 for k in range(rings-2):
  for i in range(n):a=1+k*n+i;b=1+k*n+(i+1)%n;fs.append((a,b,b+n,a+n))
 fs.extend((top,top-n+i,top-n+(i+1)%n) for i in range(n));poly(vs,fs,mat)
def beam(a,b,w,mat):
 # rectangular prism oriented in XY; all endpoints may have height change
 a=Vector(a);b=Vector(b);d=b-a;u=d.normalized();v=u.cross(Vector((0,0,1)))
 if v.length<.01:v=Vector((1,0,0))
 v.normalize();q=u.cross(v).normalized();vs=[tuple(p+v*i*w/2+q*j*w/2) for p in (a,b) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 poly(vs,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],mat)
def platform(points,z,h,mat,taper=1):
 cx=sum(x for x,y in points)/len(points);cy=sum(y for x,y in points)/len(points);n=len(points)
 vs=[(cx+(x-cx)*taper,cy+(y-cy)*taper,z) for x,y in points]+[(x,y,z+h) for x,y in points]
 poly(vs,[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],mat)
def octagon(w,d,cut=.8,cx=0,cy=0):
 a=w/2;b=d/2;c=min(cut,a*.8,b*.8);return [(cx+x,cy+y) for x,y in [(-a+c,-b),(a-c,-b),(a,-b+c),(a,b-c),(a-c,b),(-a+c,b),(-a,b-c),(-a,-b+c)]]
from math import tau,atan2,hypot
def begin(k,l):
 global R,L,K,ID
 K=k;L=l;ID='MAP-'+str(130+5*k+l);R=random.Random(310*k+l)
 for m in list(bpy.data.materials):bpy.data.materials.remove(m,do_unlink=True)
 pal=dict(stone='999591',stone1='BBB3A2',stone2='7A7575',stone3='64636D',mortar='494955',trim='DACFB6',iron='586373',iron1='8999A1',wood='77462D',wood1='A96537',wood2='C08249',wood3='4A2A24',beam='522F27',black='241C24',window='FFD47A',gold='E9A945',gold1='FFDC7C',bronze='99602D',plaster='E9CAA0',grass='65753C',grass1='899448',grass2='3F6437',grass3='B1AD54',ground='98804C',earth='624532',dirt='BD945E',rope='E3C07A',ivory='F4DFAB',ivory2='BC915D',water='35868D',foam='8CD8CB',silk='F2C662',cloth='F2E3BD',lantern='EE552B',leaf='79A244',leaf2='45713F',leaf3='ACC954',grain='D39842')
 colors=[['B42527','DA4030','871C27','F25A35','651F26','B41520'],['205393','2E78AE','1C385A','46AAC9','162938','2572D1'],['176464','2C8981','144953','55A48A','12343A','CE5125']][k]
 pal.update(dict(zip(['roof','roof1','roof2','roof3','roof4','flag'],colors)))
 reset(pal)
def pt(x,y,r,a,z):return (x+r*cos(a),y+r*sin(a),z)
def rod(a,b,r,m,n=8,r2=None):
 a,b=Vector(a),Vector(b);d=(b-a).normalized();v=d.orthogonal().normalized();w=d.cross(v);r2=r if r2 is None else r2
 vs=[tuple(p+rr*(v*cos(tau*i/n)+w*sin(tau*i/n))) for p,rr in [(a,r),(b,r2)] for i in range(n)]
 poly(vs,[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],m)
def face(v,m):poly(v,[tuple(range(len(v)))],m)
def cloth(v,m):face(v,m)
def log(a,b,r=.075,m='wood'):rod(a,b,r,m,7)
def banner(x,y,z,h=1.3,scale=1):
 cyl(x,y,z,.038*scale,h,'wood3',7);cyl(x,y,z+h-.09,.092*scale,.24*scale,'gold',6,.006)
 for i in range(5):
  def f(j,t):return (x+scale*j*.185,y+scale*.12*sin(j*1.7),z+h-scale*(.1+.05*sin(j*1.4)+t*(.49 if j<5 else .28)))
  cloth([f(i,0),f(i,1),f(i+1,1),f(i+1,0)],'flag')
  for t in (0,.91):beam(f(i,t),f(i+1,t),.024,'gold')
def emblem(x,y,z,r,mat='gold'):
 for i,(size,dy,m) in enumerate([(r,0,mat),(r*.7,-.018,'roof2'),(r*.4,-.038,'gold1')]):
  a=[(x+size*cos(tau*j/4),y+dy,z+size*sin(tau*j/4)) for j in range(4)]
  cloth(a,m)
def pennon(x,y,z,h=.95,w=.45):
 beam((x-w*.72,y,z),(x+w*.72,y,z),.075,'gold')
 cloth([(x-w/2,y,z),(x-w/2,y,z-h*.78),(x,y,z-h),(x+w/2,y,z-h*.78),(x+w/2,y,z)],'flag');emblem(x,y-.025,z-h*.42,w*.42)
def base(rx,ry,mat='grass',shift=0):
 pts=[(rx*cos(i*tau/24)*R.uniform(.98,1.02),shift+ry*sin(i*tau/24)*R.uniform(.98,1.02)) for i in range(24)]
 platform(pts,-.27,.22,'earth',.955);platform(pts,-.05,.08,mat,.99)
 for j in range(40):
  a=R.random()*tau;r=R.uniform(.84,.966);x,y=rx*r*cos(a),shift+ry*r*sin(a)
  if abs(x)<1.15 and y<0:continue
  if j%4==0:sphere(x,y,.04,.18,.16,.13,'stone2',6,3)
  else:
   for q in range(3):
    ax=a+q*2;v=R.uniform(.08,.3)
    cloth([(x-.055,y,.03),(x+.055,y,.03),(x+v*cos(ax),y+v*sin(ax),.04+v)],R.choice(['grass1','grass2','grass3']))
def stairs(x,y,z,w,h,n):
 for i in range(n):
  box(x,y-(n-i)*.18,z,w,.22,h*(i+1)/n,'stone1' if i%2 else 'stone')
def rampart(a,b,z,h,d=.39,top=True):
 x,y=(a[0]+b[0])/2,(a[1]+b[1])/2;u,v=b[0]-a[0],b[1]-a[1];t=atan2(v,u);l=hypot(u,v)
 box(x,y,z,l,d,h,'stone3',t)
 for j in range(max(1,round(h/.34))):
  rh=h/max(1,round(h/.34));n=round(l/.63)+j%2
  for i in range(max(1,n)):
   s=(i+.5)/max(n,1)-.5
   box(x+u*s,y+v*s,z+j*rh+.012,l/max(n,1)-.02,d+.055,rh-.019,R.choice(['stone','stone','stone2','stone1']),t)
 box(x,y,z+h-.08,l+.04,d+.19,.14,'trim',t)
 box(x,y,z+.01,l+.03,d+.18,.2,'stone2',t)
 if top:
  n=max(1,round(l/.55))
  for i in range(n):
   s=(i+.5)/n-.5;box(x+s*u,y+s*v,z+h+.055,l/n*.56,d+.04,.25,'stone1',t)
def hip(x,y,z,w,d,h,mat='roof',gold='gold',tiers=5):
 # Chinese hipped roofs, lifted corners, dark fascia, split tile bands and raised ridges
 def corner(j,i,delta=0):
  a=j/tiers;u=w*.5*(1-.5*a);v=d*.5*(1-.98*a)
  return Vector((x+(-1 if i%4 in (0,3) else 1)*(u+delta),y+(-1 if i%4<2 else 1)*(v+delta),z+h*(a**1.46)+.09*(1-a)))
 for k in range(4):
  for j in range(tiers):
   a,b=corner(j,k,.045),corner(j,k+1,.045);c,e=corner(j+1,k+1),corner(j+1,k)
   n=max(2,round((b-a).length/.25))
   def p(a,b,f):return tuple(a.lerp(b,f)-Vector((0,0,.13*(1-(2*f-1)**2)*(1-j/tiers))))
   for i in range(n):
    v=[p(a,b,i/n),p(a,b,(i+1)/n),p(e,c,(i+1)/n),p(e,c,i/n)]
    face(v,R.choice([mat,mat,mat,mat+'1',mat+'2']))
    if i%2==1 and j>0:
     beam(Vector(v[0])+Vector((0,0,.009)),Vector(v[3])+Vector((0,0,.009)),.027,mat+'2')
    face([v[0][:2]+(v[0][2]-.07,),v[1][:2]+(v[1][2]-.07,),v[1],v[0]],mat+'4')
   beam(tuple(a+Vector((0,0,.028))),tuple(e+Vector((0,0,.028))),.074,gold)
  a=corner(0,k,.05);beam(a,a+Vector(((a.x-x)*.065,(a.y-y)*.07,.2)),.082,gold)
 box(x,y,z-.11,w*.88,d*.88,.12,'wood3')
 box(x,y,z+h-.04,w*.53,.15,.13,gold)
 for s in (-1,1):beam((x+s*w*.25,y,z+h),(x+s*w*.3,y,z+h+.2),.11,gold)
def room(x,y,z,w,d,h,body='plaster',frame='wood3'):
 box(x,y,z,w,d,h,body)
 for j in range(4):
  t=j*pi/2;u,v=(w,d) if j%2==0 else (d,w)
  def post(a,b,c,ww,dd,hh,m):box(x+a*cos(t)-b*sin(t),y+a*sin(t)+b*cos(t),z+c,ww,dd,hh,m,t)
  for s in (-1,1):post(s*(u/2-.06),-v/2,0,.14,.15,h,frame)
  n=max(1,round(u/.64))
  for i in range(n):
   q=((i+.5)/n-.5)*u*.87
   post(q,-v/2-.024,h*.28,.31,.05,h*.47,'black');post(q,-v/2-.057,h*.33,.235,.04,h*.355,'window');post(q,-v/2-.086,h*.3,.036,.03,h*.42,frame)
  for a in (.15,.81):post(0,-v/2-.04,h*a,u+.13,.13,.115,frame)
def lantern(x,y,z,r=.15):
 cyl(x,y,z-.28,r*.66,.32,'bronze');sphere(x,y,z-.14,r,r,r*1.11,'lantern',8,5);cyl(x,y,z-.41,.026,.13,'gold',6)
def archer(x,y,z,r,h,cap=True):
 n=12
 for a,b,c,m in [(0,.14,1.24,'stone2'),(.14,.15,1.12,'trim'),(.28,h-.28,1,'stone'),(h-.16,.12,1.12,'stone3'),(h-.04,.14,1.21,'trim'),(h+.10,.12,1.15,'gold'),(h+.19,.53,1.03,'stone1')]:cyl(x,y,z+a,r*c,b,m,n)
 for k in range(8):
  a=k*tau/8
  for i in range(1+(h>2.7)):
   xx,yy,zz=pt(x,y,r*.99,a,z+.54+i*.91)
   box(xx,yy,zz,.07,.155,.48,'black',a);box(xx,yy,zz-.07,.19,.3,.085,'trim',a)
  xx,yy,zz=pt(x,y,r*1.015,a,z+h+.24);box(xx,yy,zz,.085,r*.44,.35,'window' if k%2 else 'black',a)
 for i in range(1,int(h/.41)):cyl(x,y,z+i*.41,r*1.009,.026,'stone2',n)
 if cap:
  for t in range(8):
   a=t*tau/8
   for j in range(5):
    q=j/6;rr=r*(1.49*(1-q)**1.25+.045);r2=r*(1.49*(1-(j+1)/6)**1.25+.045)
    beam(pt(x,y,rr+.014,a,z+h+.70+q*r*1.87),pt(x,y,r2+.014,a,z+h+.70+(q+1/6)*r*1.87),.034,'roof2')
  for i in range(6):
   q=i/6;rr=r*(1.49*(1-q)**1.25+.045);r2=r*(1.49*(1-(i+1)/6)**1.25+.045)
   cyl(x,y,z+h+.7+q*r*1.87,rr,r*.32,'roof' if i%2 else 'roof1',n,r2);cyl(x,y,z+h+.65+q*r*1.87,rr,.056,'roof2',n)
  cyl(x,y,z+h+.64,r*1.53,.08,'gold',n);cyl(x,y,z+h+.62+r*1.87,.15,.32,'gold1',8,.012)
 else:
  for k in range(8):
   a=k*tau/8;xx,yy,zz=pt(x,y,r*.95,a,z+h+.72);box(xx,yy,zz,.22,.28,.25,'trim',a)
def gatehouse(y,h):
 for s in (-1,1):
  box(s*1.04,y,0,.55,.91,h,'stone1');box(s*1.04,y,.05,.69,1.12,.29,'stone2');box(s*1.04,y,h-.28,.64,1,.13,'gold')
 box(0,y,h-.53,1.65,.85,.58,'stone')
 for i in range(9):
  x=(i-4)*.17;hh=h-.8+.35*math.sqrt(max(0,1-(x/.77)**2));box(x,y-.362,.1,.159,.18,hh,'wood' if i%2 else 'wood1')
  for zz in (.46,.94):sphere(x,y-.519,zz,.035,.035,.035,'gold',6,3)
 for zz in (.4,.88):box(0,y-.48,zz,1.58,.08,.105,'iron')
 for i in range(11):
  def arch(a,r):return (r*cos(a),y-.54,h-.82+r*sin(a)*.56)
  a=i*pi/11;b=(i+1)*pi/11
  face([arch(a,.79),arch(a,.99),arch(b,.99),arch(b,.79)],'trim' if i%2 else 'stone1')
 box(0,y,h-.03,2.86,1.18,.19,'trim');emblem(0,y-.61,h-.22,.28)
 room(0,y,h+.12,2.32,.90,.58,'plaster');hip(0,y,h+.71,3.38,1.65,.7)
 for s in (-1,1):lantern(s*1.16,y-.58,h+.6)
def citadel(l):
 begin(0,l);a=2.1+.24*l;b=1.73+.24*l
 base(a+1.52,b+1.78);platform(octagon(a*2+.44,b*2+.6,.75),.03,.22,'stone2',1.05)
 box(0,0,.25,2.28,b*2,.05,'dirt')
 for s in [-1,1]:
  rampart((s*1.09,-b),(s*(a-.38),-b),.22,.93+.13*l)
  rampart((s*a,-b+.2),(s*a,b-.25),.22,1.04+.12*l)
  archer(s*(a-.23),-b+.16,.17,.48+.042*l,1.00+.225*l,l>1)
  if l>=3:archer(s*(a-.22),b-.22,.18,.54+.02*l,1.38+.25*l,True)
  if l>=4:pennon(s*(a-.23),-b-.61,1.75,1.11,.48)
 rampart((-a+.2,b),(a-.2,b),.21,1+.11*l)
 gatehouse(-b,1.62+.1*l);stairs(0,-b-.29,.03,1.72,.24,4)
 # high central dynasty hall
 y=b*.36;w=2.6+l*.26;d=2.28+.17*l
 platform(octagon(w+.35,d+.31,.28,0,y),.25,.51,'stone',1.08);box(0,y,.7,w+.47,d+.4,.17,'trim')
 room(0,y,.87,w,d,1.16);hip(0,y,2.05,w+.87,d+.82,.97)
 z=2.64
 if l>=2:
  room(0,y,z,w*.77,d*.74,1.14,'stone1');hip(0,y,z+1.14,w*.77+.83,d*.74+.83,1.15);z+=1.83
 if l>=4:
  room(0,y,z,w*.54,d*.50,1.1);hip(0,y,z+1.1,w*.54+.71,d*.50+.66,1.04);z+=1.82
 banner(0,y,z+.28,1.24,1.13)
 if l>=3:
  for s in (-1,1):
   x=s*(a-.5);room(x,-.29,.35,.92,1.28,1.42,'stone1');hip(x,-.29,1.79,1.53,1.85,.83)
 if l==5:
  for s in (-1,1):
   x=s*2.15;archer(x,1.12,.33,.60,3.3,True);banner(x,1.12,5.51,.94,.68)
   pennon(s*1.26,y-d*.37-.12,3.70,.96,.46)
def horn(x,y,z,s=1,size=1,axis=0):
 pts=[(0,0,0,.225),(.22,.03,.24,.21),(.39,.05,.51,.155),(.52,.05,.85,.083),(.49,.025,1.15,.008)]
 for i in range(len(pts)-1):
  def tr(p):
   u,v,t,r=p;return (x+s*size*u*cos(axis)-v*sin(axis),y+s*size*u*sin(axis)+v*cos(axis),z+t*size)
  a,b=pts[i],pts[i+1];rod(tr(a),tr(b),a[-1]*size,['bronze','ivory2','ivory','ivory'][i],8,b[-1]*size)
def drum(x,y,z,r,axis=0):
 def q(v):return (x+v*sin(axis),y-v*cos(axis),z)
 rod(q(-.28),q(.25),r,'wood3',14)
 for v in (-.26,.19):rod(q(v),q(v+.08),r*1.04,'bronze',14)
 rod(q(.27),q(.31),r*.9,'ivory',14);rod(q(.311),q(.33),r*.63,'flag',12);rod(q(.34),q(.39),r*.29,'gold',8)
 for i in range(10):
  a=tau*i/10;xx,yy,zz=q(.315);sphere(xx+r*.78*cos(a)*cos(axis),yy+r*.78*cos(a)*sin(axis),zz+r*.78*sin(a),.044,.044,.044,'iron',6,3)
def tent(x,y,z,r,h,major=False):
 n=18 if major else 12
 cyl(x,y,z,r*.825,h*.44,'wood3',n)
 for i in range(n):
  a=i*tau/n
  log(pt(x,y,r*.84,a,z),pt(x,y,r*.77,a,z+h*.5),.087,'wood1')
 for i in range(n):
  a=tau*i/n;b=tau*(i+1)/n
  for j,(ra,rb,za,zb,mat) in enumerate([(1.08,.94,.33,.41,'wood1'),(.94,.77,.41,.5,'roof'),(.77,.5,.5,.67,'roof1'),(.5,.31,.67,.79,'roof'),(.31,.09,.79,1,'roof2')]):
   def at(t,u,v):return pt(x,y,r*u,t,z+h*v)
   p=[at(a,ra,za),at(b,ra,za),at(b,rb,zb),at(a,rb,zb)]
   face(p,mat if j or i%2 else 'wood2')
   if (i%2==0 or not major):beam(p[0],p[3],.056 if major else .04,'wood3' if j!=2 else 'rope')
   if j==0:
    beam(p[0],p[1],.105,'wood3')
    if i%2==0:cloth([p[0],at((a+b)/2,1.07,.23),p[1]],'flag')
   if j==2:
    face([at(a,.765,.504),at((a+b)/2,.59,.62),at(b,.765,.504)],'gold' if i%3==0 else 'flag')
 cyl(x,y,z+h*.96,r*.15,.22,'bronze',n,.05)
 if major:
  banner(x,y,z+h,1.3,1.15)
  for a in [0,pi/2,pi,3*pi/2]:
   xx,yy,zz=pt(x,y,r*.85,a,z+h*.41);horn(xx,yy,zz,1,.61,a)
def stake(x,y,z,r,h,major=False):
 cyl(x,y,z,r,h,'wood' if major else R.choice(['wood','wood1','wood2']),7,r*.9);cyl(x,y,z+h-.01,r*.91,r*1.66,'wood2',7,.006)
 if major:
  for t in (.15,h-.23):cyl(x,y,z+t,r*1.09,.15,'iron',8)
def fort(l):
 begin(1,l);r=2.38+.35*l;base(r+1.01,r+.94)
 cyl(0,0,.03,r+.05,.11,'ground',24);cyl(0,0,.14,r-.42,.035,'dirt',24)
 n=int(tau*r/.33);start=-pi/2
 for i in range(n):
  a=start+tau*i/n;x,y,z=pt(0,0,r,a,.05)
  if abs(x)<1.02 and y<0:continue
  t=1.00+.107*l+R.uniform(-.135,.135)
  stake(x,y,z,.177,t,i%6==0)
  if i%6==0:
   log(pt(0,0,r+.51,a,.12),pt(0,0,r,a,t*.8),.095,'wood3')
   if l>2:horn(x,y,z+t+.16,1,.52,a)
  if i not in (0,n-1) and not(abs(r*cos(a+tau/n))<1.02 and sin(a+tau/n)<0):
   for j in (.38,.83):beam(pt(0,0,r+.151,a,j),pt(0,0,r+.151,a+tau/n,j),.105,'wood3')
 y=-r+.12
 for s in (-1,1):
  x=1.17*s;stake(x,y,0,.245,2.1+.125*l,True)
  log((x,y-.53,.14),(x,y,1.67),.133,'wood1')
  horn(x,y,2.08+.125*l,s,.99)
  drum(x,y-.22,1.43,.44)
  if l>=3:
   xx=s*(r-.48);yy=-.85
   for a in range(4):
    xxx,yyy,zz=pt(xx,yy,.53,a*pi/2+.78,.17);stake(xxx,yyy,zz,.125,2.17,True)
   box(xx,yy,2.03,1.43,1.41,.2,'wood2')
   tent(xx,yy,2.19,.86,1.38);banner(xx,yy,3.54,.72,.57)
  if l>=4:
   tent(s*(r-1.11),1.51,.18,1.04,2.06)
 for i in range(9):box((i-4)*.23,y,.18,.202,.16,1.61,'wood' if i%2 else 'wood3')
 for t in (.39,1.45):box(0,y-.12,t,2.07,.14,.12,'iron')
 box(0,y,1.8,2.89,.43,.27,'wood2');box(0,y,2.04,2.68,.46,.12,'iron')
 for i in range(6):box(0,y-.1-i*.179,.055,1.88,.16,.17-i*.019,'wood2' if i%2 else 'wood1')
 drum(0,y-.13,2.22,.53)
 a=1.70+l*.15;z=.17
 if l>=2:
  cyl(0,.27,.15,a*.93,.48,'stone3',12,a*.84);z=.62
  for i in range(12):
   t=tau*i/12;xx,yy,zz=pt(0,.27,a*.87,t,.17);cyl(xx,yy,zz,.22,.59,'iron',7,.14)
 tent(0,.27,z,a,2.95+l*.15,True)
 if l>=2:
  for s in (-1,1):
   x=1.87*s;yy=-math.sqrt(max(.02,r*r-x*x))
   stake(x,yy,.12,.17,2.52,True);pennon(x,yy-.24,2.59,1.02,.58)
   if l<=3:banner(x,yy,2.71,1.01,.71)
 if l>=4:
  for s in (-1,1):
   x=1.31*s;y=.99
   stake(x,y,.1,.23,3.82+l*.11,True)
   horn(x,y,4.0+l*.11,s,1.29)
   pennon(x,y-.27,4.34,1.2,.53)
   log((x,y,3.72),(s*.9,.27,3.42),.095,'iron')
 if l==5:
  for x in (-1.91,1.91):
   y=-2.19;stake(x,y,0,.21,2.85,True);drum(x,y,2.51,.62);banner(x,y,2.9,1.36,.86)
def wheel(x,y,z,r):
 n=16
 def q(t,side,rad):return (x+side,y+rad*cos(t),z+rad*sin(t))
 for i in range(n):
  t=i*tau/n;t2=(i+1)*tau/n
  for s in (-.23,.23):
   beam(q(t,s,r),q(t2,s,r),.115,'wood2');beam(q(t,s,r*.81),q(t2,s,r*.81),.075,'wood3')
   if i%2==0:beam(q(t,s,0),q(t,s,r),.094,'wood1')
  beam(q(t,-.31,r*1.03),q(t,.31,r*1.03),.17,'wood1')
 rod((x-.82,y,z),(x+.47,y,z),.14,'iron',10);rod((x+.38,y,z),(x+.51,y,z),.24,'gold',10)
 for s in [-1,1]:log((x+.36,y+s*r*.69,.03),(x+.36,y,z),.11,'wood3')
def boat(x,y,s=1):
 pts=[(-1.43,0),(-.74,-.45),(.79,-.425),(1.41,0),(.81,.43),(-.76,.43)]
 platform([(x+a*s,y+b*s) for a,b in pts],.025,.32*s,'wood3',.69)
 platform([(x+a*s,y+b*s) for a,b in pts],.025+.32*s,.074*s,'wood2')
 cyl(x,y,.36*s,.047,2.06*s,'wood3',8)
 for i in range(5):
  def sail(j,k):return (x+s*(j*.86-.31)*(1-k*.10),y-.07*s-.19*s*sin(pi*k/5),s*(.76+k*.291+j*.07))
  cloth([sail(-1,i),sail(1,i),sail(1,i+1),sail(-1,i+1)],'cloth' if i!=3 else 'flag')
  beam(sail(-1,i),sail(1,i),.036,'wood1')
 banner(x,y,2.28*s,.44,.47)
def market(x,y,z,w,d,h):
 room(x,y,z,w,d,h);hip(x,y,z+h,w+.53,d+.61,.72,'roof','wood3',4)
 for i in range(6):
  a=x+(i/6-.5)*w;b=a+w/6
  m='flag' if i%2 else 'silk'
  cloth([(a,y-d/2-.65,z+h*.54),(b,y-d/2-.65,z+h*.54),(b,y-d/2,z+h*.87),(a,y-d/2,z+h*.87)],m)
  box((a+b)/2,y-d/2-.66,z+h*.54-.14,w/6,.04,.16,m)
 for s in (-1,1):cyl(x+s*w/2,y-d/2-.62,z,.046,h*.57,'wood3',6)
 box(x,y-d/2-.32,z,w*.83,.48,.41,'wood1')
 for j in range(5):sphere(x+(j-2)*w*.15,y-d/2-.36,z+.43,.13,.14,.14,'grain' if j%2 else 'leaf3',7,4)
def port(l):
 begin(2,l);w=2.26+l*.34;d=2.21+l*.25
 platform(octagon(w*2+2.7,d*2+2.9,1.47,.05,-.38),-.28,.24,'water',.96)
 platform(octagon(w*2+2.68,d*2+2.88,1.47,.05,-.38),-.04,.075,'water')
 platform(octagon(w*2,d*2-.55,.74,-.34,.44),.03,.44,'stone2',1.04)
 platform(octagon(w*2+.05,d*2-.51,.74,-.34,.44),.47,.13,'stone1')
 for i in range(45):
  x=R.uniform(-w-.45,w+.7);y=R.uniform(-d-1.29,-d+.25)
  box(x,y,.038,R.uniform(.12,.47),.038,.014,'foam',.08)
 for i in range(14):
  x=(i-6.5)*.24;box(x,-d+.12,.47,.228,1.54,.14,'wood1' if i%3 else 'wood2')
  if i%4==0:
   for s in (-1,1):cyl(x,-d+.12+s*.62,.04,.115,.85,'wood3',8);cyl(x,-d+.12+s*.62,.76,.122,.07,'rope',8)
 for s in (-1,1):
  rampart((s*(w-.61),-.9),(s*(w-.61),d-.23),.58,.65,.3,False)
  if l>=3:
   x=s*(w-1.05);room(x,d-.62,.6,1.13,1.06,1.6);hip(x,d-.62,2.2,1.78,1.66,.92)
   if l>=4:banner(x,d-.62,3.17,.98,.79)
 rampart((-w+.61,d-.26),(w-.61,d-.26),.58,.68,.31,False)
 x=-.54;y=.42
 for j in range(1+(l>=2)+(l>=4)+(l==5)):
  z=.60+j*1.23;ww=2.51-j*.35;dd=2.12-j*.27
  room(x,y,z,ww,dd,1.13);hip(x,y,z+1.14,ww+.9,dd+.84,.80,'roof','gold',5)
  for s in (-1,1):lantern(x+s*ww*.47,y-dd*.5-.19,z+1.08)
 banner(x,y,z+1.98,.97,.72)
 if l>=2:market(-w+.53,-.68,.61,1.32,1.12,1.25)
 if l>=3:
  market(w-1.18,.08,.61,1.58,1.29,1.44)
  wheel(w-.01,.16,1.29,1.06)
 else:wheel(w-.06,.2,1.03,.8)
 if l>=4:market(-1.73,1.86,.6,1.57,1.24,1.52)
 for s in [-1,1]:
  xx=s*.94;yy=-d+.67;box(xx,yy,.58,.21,.23,1.77,'wood3');lantern(xx,yy-.24,2.01,.19)
 box(0,-d+.67,2.12,2.42,.25,.24,'wood1');hip(0,-d+.67,2.35,2.89,.96,.46,'roof','wood3',3)
 box(0,-d+.52,1.97,.94,.1,.42,'wood3');emblem(0,-d+.43,2.18,.22)
 for side in (-1,1):
  xx=side*(w-1.10)
  if l>=3:
   for j in range(4):
    a=xx+(j%2)*.35;yy=-d+1.12+(j//2)*.37
    box(a,yy,.625,.30,.31,.32,'wood1')
    for t in (.68,.85):box(a,yy,t,.34,.34,.041,'wood3')
   cyl(xx,-d+1.35,.61,.056,1.45,'wood3',8)
   lantern(xx,-d+1.35,2.05,.17)
 if l>=2:boat(1.64,-d-.92,.82 if l<4 else 1)
 if l==5:boat(-2.31,-d-.75,.7)
 for i in range(2+l):
  x=-w+.14+(i%2)*.37;y=-d+1.48+(i//2)*.4
  cyl(x,y,.60,.21,.54,'wood1',10);cyl(x,y,.67,.22,.05,'iron',10);cyl(x,y,1.01,.22,.05,'iron',10)
def finish():
 for name,(vs,fs) in B.items():
  if not fs:continue
  mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],fs);mesh.update();obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);obj.data.materials.append(P[name]);obj.select_set(True)
  P[name].use_backface_culling=False
  bs=P[name].node_tree.nodes.get('Principled BSDF')
  if name.startswith(('gold','iron','bronze')):bs.inputs['Metallic'].default_value=.31;bs.inputs['Roughness'].default_value=.47
  if name.startswith('roof'):bs.inputs['Roughness'].default_value=.63
  if name=='window':bs.inputs['Emission Color'].default_value=P[name].diffuse_color;bs.inputs['Emission Strength'].default_value=.36
 bpy.ops.export_scene.gltf(filepath=ASSETS+'/'+ID+'.glb',export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_materials='EXPORT')
 if L==5:bpy.ops.wm.save_as_mainfile(filepath=ASSETS+'/'+ID+'.blend',compress=True)
if __name__=='__main__':
 for k,f in enumerate((citadel,fort,port)):
  for l in range(1,6):f(l);finish()
