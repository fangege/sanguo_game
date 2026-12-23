"""Original 2nd-level capital concept assets for the three Sanguo themes.
Run: blender -b --factory-startup --python build_cities.py
Each is intentionally a different plan, silhouette, material palette and terrain.
"""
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
def roof(x,y,z,w,d,h,mat,trim,angle=0,curve=.08,ribs=7):
 # hipped roof constructed of progressively narrower concentric rectangular profiles.
 c,s=cos(angle),sin(angle)
 def pt(u,v,zz):return (x+u*c-v*s,y+u*s+v*c,z+zz)
 rings=[(w/2,d/2,0),(w*.44,d*.40,h*.18),(w*.34,d*.27,h*.58),(w*.24,d*.075,h*.93),(w*.20,.015,h)]
 vs=[]
 for i,(a,b,zz) in enumerate(rings):
  vs.extend(pt(u,v,zz+(curve if i==0 else curve*.2 if i==1 else 0)) for u,v in [(-a,-b),(a,-b),(a,b),(-a,b)])
 fs=[]
 for i in range(len(rings)-1):
  for k in range(4):fs.append((i*4+k,i*4+(k+1)%4,(i+1)*4+(k+1)%4,(i+1)*4+k))
 fs+=[(0,3,2,1),(16,17,18,19)];poly(vs,fs,mat)
 # tile seams travel down both long faces; avoid excessive geometry
 for k in range(1,ribs):
  q=-1+2*k/ribs
  for sign in (-1,1):
   for j in range(len(rings)-1):
    a,b,zz=rings[j];aa,bb,zzz=rings[j+1]
    beam(pt(a*q,sign*b,zz+(curve if j==0 else curve*.2 if j==1 else 0)+.025),pt(aa*q,sign*bb,zzz+(curve*.2 if j==0 else 0)+.025),.018,trim)
 # golden/clay ridge, four corner ridges
 for i in range(4):
  for j in range(3):beam(vs[j*4+i],vs[(j+1)*4+i],.035,trim)
 beam(pt(-w*.24,0,h+.025),pt(w*.24,0,h+.025),.055,trim)
 for i in (0,1,2,3):
  a=Vector(vs[i]);b=a+Vector((0,0,.10+curve))
  beam(a,b,.045,trim)
def steps(x,y,z,w,d,h,mat,n=3,ang=0):
 for j in range(n):
  box(x,y+(j-n+1)*d/n*.5,z,w,d*(1-j/n),h/n*(j+1),mat,ang)
def hall(x,y,z,w,d,h,roofh,body='plaster',posts='wood',tiles='roof',tr='ridge',angle=0,detail=True):
 c,s=cos(angle),sin(angle)
 def local(u,v):return x+u*c-v*s,y+u*s+v*c
 box(x,y,z,w*1.07,d*1.06,.12,'stone',angle)
 box(x,y,z+.12,w,d,h,body,angle)
 for u in (-w*.43,-w*.16,w*.16,w*.43):
  for v in (-d*.5,d*.5):
   a,b=local(u,v);box(a,b,z+.13,.075,.075,h,posts,angle)
 for v in (-d*.5,d*.5):
  a,b=local(0,v);box(a,b,z+h*.85+.12,w+.045,.06,.10,posts,angle)
 if detail:
  for u in (-w*.29,0,w*.29):
   a,b=local(u,-d*.505);box(a,b,z+.25,w*.19,.045,h*.43,'window',angle)
   a,b=local(u,-d*.54);box(a,b,z+.22,w*.20,.065,.045,posts,angle)
  a,b=local(0,-d*.54);box(a,b,z+.12,w*.18,.06,h*.65,posts,angle)
 roof(x,y,z+.12+h,w*1.19,d*1.33,roofh,tiles,tr,angle,curve=.07 if tiles!='roof_dark' else .035,ribs=9 if w>1.5 else 5)
def wall(a,b,z,h,thick,mat,cap,parapet=True,step=.43):
 xa,ya=a;xb,yb=b;dx=xb-xa;dy=yb-ya;L=math.hypot(dx,dy);ang=math.atan2(dy,dx)
 box((xa+xb)/2,(ya+yb)/2,z,L,thick,h,mat,ang)
 box((xa+xb)/2,(ya+yb)/2,z+h,L+.06,thick*1.18,.12,cap,ang)
 if parapet:
  n=max(1,int(L/step))
  for j in range(n):
   q=(j+.5)/n;box(xa+q*dx,ya+q*dy,z+h+.12,min(step*.62,L/n*.75),thick*.92,.17,mat,ang)
def gate(x,y,z,w,body,tiles,wood='wood',ridge='ridge',height=.9):
 # real open portal between two thick masonry piers.
 portal=w*.46
 for u in (-(w+portal)/4,(w+portal)/4):box(x+u,y,z,(w-portal)/2,.72,height,body)
 box(x,y,z+height-.23,w,.72,.24,body)
 box(x,y,z+height,w+.18,.9,.13,'stone')
 hall(x,y,z+height+.13,w*.91,.72,.45,.36,body,wood,tiles,ridge)
 # passage paving deliberately left open
 box(x,y,z,portal,.95,.055,'path')
def tree(x,y,z,scale=1,kind='round',green='leaf'):
 cyl(x,y,z,.055*scale,.55*scale,'trunk',7)
 if kind=='pine':
  for j in range(3):cyl(x,y,z+(.27+j*.22)*scale,(.29-j*.06)*scale,.35*scale,green,9,.03*scale)
 else:
  sphere(x,y,z+.53*scale,.29*scale,.25*scale,.30*scale,green,9,5)
  sphere(x+.16*scale,y+.06*scale,z+.49*scale,.19*scale,.18*scale,.21*scale,'leaf2',7,4)
def banner(x,y,z,h=1,mat='flag'):
 cyl(x,y,z,.025,h,'wood',6)
 poly([(x,y,z+h),(x+.46,y+.05,z+h-.04),(x+.35,y+.10,z+h-.22),(x+.46,y+.08,z+h-.43),(x,y,z+h-.39)],[(0,1,2,4),(2,3,4)],mat)
def railing(a,b,z,mat,n=7):
 for i in range(n):
  q=i/max(1,n-1);x=a[0]+(b[0]-a[0])*q;y=a[1]+(b[1]-a[1])*q;box(x,y,z,.045,.045,.20,mat)
 beam((a[0],a[1],z+.17),(b[0],b[1],z+.17),.045,mat)
def assemble(id):
 for name,(vs,fs) in B.items():
  if not fs:continue
  mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],fs);mesh.update();obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);obj.data.materials.append(P[name]);obj.select_set(True)
 bpy.ops.export_scene.gltf(filepath=os.path.join(ASSETS,id+'.glb'),export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_materials='EXPORT')
 bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ASSETS,id+'.blend'))
 # rendered concept board, same angle/scale for three prototypes
 scene=bpy.context.scene
 scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=850;scene.render.resolution_y=720;scene.render.resolution_percentage=100
 shade=scene.display.shading;shade.light='STUDIO';shade.studiolight_rotate_z=.45;shade.color_type='MATERIAL';shade.show_shadows=True;shade.show_cavity=True;shade.cavity_type='BOTH';shade.curvature_ridge_factor=1.25;shade.curvature_valley_factor=1.05;shade.show_specular_highlight=True;shade.background_type='WORLD';scene.world.color=(.28,.28,.28);scene.view_settings.view_transform='Standard';scene.view_settings.exposure=.65
 bpy.ops.object.camera_add(location=(12,-16,13.2));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,.65))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=13.0;scene.camera=cam
 scene.render.image_settings.file_format='PNG';scene.render.filepath=os.path.join(PREVIEW,id+'.png');bpy.ops.render.render(write_still=True)

# DESIGN A: lively cultivated settlement, square plan around an axial plaza, cream stucco and jade tiled roofs.
def jade():
 reset(dict(stone='C6C9B0',earth='858C52',ground='A6B97A',grass='B3C68F',water='70B1AB',path='D7CFAD',wall='D6CDB1',cap='91A69B',plaster='EAE0BD',wood='966B43',window='526A62',roof='C9A15B',ridge='916E39',roof_alt='4F9980',roof_dark='445C5D',leaf='629957',leaf2='8EB65A',trunk='785D43',flag='DFAB50',gold='D8B66A'))
 platform(octagon(9.8,9.3,.65),-.48,.45,'earth',.94);platform(octagon(9.7,9.2,.65),-.03,.12,'ground')
 # square garden canal + walls, ceremonial front gate
 for x in (-4.2,4.2):box(x,0,.1,.22,7.8,.035,'water')
 box(0,-4.05,.1,8,.25,.035,'water');box(0,-4.05,.15,1.3,.65,.10,'path')
 for a,b in [((-3.75,-3.65),(-.95,-3.65)),((.95,-3.65),(3.75,-3.65)),((3.75,-3.65),(3.75,3.55)),((3.75,3.55),(-3.75,3.55)),((-3.75,3.55),(-3.75,-3.65))]:wall(a,b,.1,.64,.34,'wall','cap',True,.48)
 gate(0,-3.65,.1,1.9,'wall','roof')
 for x in (-3.75,3.75):
  for y in (-3.65,3.55):
   box(x,y,.1,.85,.85,.88,'wall');hall(x,y,.98,.71,.71,.29,.26,tiles='roof_alt',detail=False)
 # main path and courtyard in stone grid, central ancestral hall on a raised platform
 box(0,-1.69,.105,1.15,3.8,.055,'path');box(0,.35,.12,3,2.1,.12,'path')
 box(0,1.62,.12,3.45,2.42,.19,'stone');steps(0,.18,.12,1.5,.65,.19,'stone',3)
 hall(0,1.62,.31,2.65,1.64,.77,.56,tiles='roof')
 hall(0,1.62,1.73,1.50,.95,.32,.38,tiles='roof_alt',detail=False)
 for x in (-2.4,2.4):
  for y,w,d,z in [(-2.20,1.4,1.0,.10),(-.5,1.38,1.03,.10),(1.6,1.33,1.0,.10)]:
   hall(x,y,z,w,d,.48,.35,tiles='roof_alt' if y<0 else 'roof',angle=0 if y<0 else pi/2)
  for y in (-1.35,.67,2.72):
   box(x,y,.10,1.18,.55,.09,'grass');tree(x-.25,y,.19,.85);tree(x+.30,y+.06,.19,.65)
 for x in (-.88,.88):banner(x,-2.62,.17,.80,'flag')
 for x in (-4.42,4.42):
  for y in (-2.8,-1.15,.85,2.8):tree(x,y,.11,.73)
 # market awnings near the gate
 for x in (-1.48,1.48):
  box(x,-2.85,.13,.65,.48,.31,'wood')
  for u in (-.31,.31):
   for v in (-.22,.22):box(x+u,-2.85+v,.44,.045,.045,.46,'wood')
  roof(x,-2.85,.9,.81,.65,.20,'roof_alt','ridge',ribs=3)
 assemble('MAP-127')
# DESIGN B: formidable octagonal fortified citadel with angular bastions, axial stepped keep, barracks and armory.
def hero():
 reset(dict(stone='807B71',earth='70675C',ground='A59B83',path='ADA79B',wall='8B8A80',cap='BBB2A1',plaster='B09B82',wood='604537',window='303C42',roof='4A4E54',roof_dark='3D464C',ridge='776F67',leaf='626950',leaf2='828264',trunk='69543C',flag='A14036',gold='CE9D60',iron='424B50',darkstone='615D57',red='9A463A',sand='C0AD8D'))
 base=octagon(9.9,9.6,1.2);platform(base,-.58,.65,'darkstone',.91);platform(octagon(9.9,9.6,1.2),.07,.15,'ground')
 pts=octagon(8.7,8.5,1.15)
 # massive fortification perimeter; front gate at central break
 for i in range(len(pts)):
  a=pts[i];b=pts[(i+1)%len(pts)]
  if i==0:
   wall(a,(-1.18,a[1]),.22,1.11,.58,'wall','cap',True,.46);wall((1.18,a[1]),b,.22,1.11,.58,'wall','cap',True,.46)
  else:wall(a,b,.22,1.11,.58,'wall','cap',True,.46)
  # additional individual blocks/stone courses along outer face
  dx=b[0]-a[0];dy=b[1]-a[1];L=math.hypot(dx,dy);nx=dy/L;ny=-dx/L;ang=math.atan2(dy,dx)
  for row in range(3):
   for j in range(max(1,int(L/.51))):
    q=(j+.5+(.22 if row%2 else 0))/max(1,int(L/.51))
    x=a[0]+dx*q+nx*.30;y=a[1]+dy*q+ny*.30
    if i!=0 or abs(x)>1.24:box(x,y,.30+row*.27,.42,.045,.20,'darkstone' if (j+row)%5==0 else 'cap',ang)
 for x,y in pts:
  cyl(x,y,.22,.62,1.47,'darkstone',8,.55);cyl(x,y,1.69,.66,.15,'cap',8)
  for j in range(8):
   a=j*pi/4;box(x+.49*cos(a),y+.49*sin(a),1.84,.22,.20,.27,'wall',a)
  # selected rear and front flanking watchtowers
  if y>3 or y<-3:
   cyl(x,y,1.84,.39,.45,'plaster',8);roof(x,y,2.29,1.03,1.03,.4,'roof_dark','ridge',ribs=4)
 gate(0,-4.25,.22,2.30,'darkstone','roof_dark',height=1.23)
 # gatehouse banners and fortified elevated keep
 for x in (-.95,.95):banner(x,-4.66,1.48,1.18)
 box(0,-1.95,.23,1.27,4.0,.07,'path')
 platform(octagon(4.5,3.3,.42,0,1.48),.23,.56,'darkstone');platform(octagon(4.65,3.45,.42,0,1.48),.79,.13,'cap')
 steps(0,-.52,.23,1.8,1.21,.69,'stone',5)
 hall(0,1.48,.93,3.38,2.05,.88,.57,body='plaster',posts='wood',tiles='roof_dark')
 hall(0,1.48,2.50,2.08,1.35,.62,.47,body='red',posts='wood',tiles='roof_dark')
 hall(0,1.48,3.73,1.15,.81,.37,.31,body='plaster',posts='wood',tiles='roof_dark',detail=False)
 for x in (-2.8,2.8):
  hall(x,-1.4,.23,1.6,2.15,.59,.42,body='plaster',tiles='roof_dark',angle=pi/2)
  hall(x,1.8,.23,1.22,1.6,.59,.39,body='plaster',tiles='roof_dark',angle=pi/2)
  for y in (-2.73,-.25):box(x,y,.23,.70,.54,.42,'wood')
  banner(x,-3,.23,1.08)
 # training yard, weapon racks and stacked crates across the military forecourt
 for x in (-1.65,1.65):
  box(x,-2.75,.23,.64,.73,.05,'sand')
  for u in (-.25,0,.25):
   cyl(x+u,-2.75,.28,.035,.80,'wood',6);cyl(x+u,-2.75,1.08,.074,.14,'iron',5,0)
 for y in (-.48,.55):
  for s in (-1,1):box(s*1.95,y,.23,.55,.40,.38,'wood')
 assemble('MAP-128')
# DESIGN C: painterly blue-green landscape city, irregular shore, terraced hillside, pale walls, slender pagoda and covered bridge.
def scroll():
 reset(dict(stone='C2C5B0',earth='718A78',ground='9EB49C',water='83B9B2',water2='A8CEBF',path='D8D5BD',wall='E3DEC5',cap='8CAAA7',plaster='F0E7CD',wood='8B6653',window='4C7775',roof='79B5B0',roof_alt='A0C6C1',roof_dark='4B8F90',ridge='C0B491',leaf='638F78',leaf2='94B4A0',trunk='7E7762',flag='CBA96A',rock='688F83',rock2='90AA93',ink='4B7773',gold='D6B777'))
 shore=[(-4.65,-2.8),(-3.6,-4.45),(-1.3,-4.62),(1.3,-4.6),(3.8,-3.7),(4.65,-1.3),(4.5,1.6),(3.25,4.1),(1.0,4.55),(-1.55,4.25),(-3.95,2.8),(-4.65,.8)]
 platform(shore,-.48,.35,'earth',.94);platform(shore,-.13,.14,'water')
 land=[(-4.1,-.8),(-3.13,-2.2),(-1.35,-2.85),(.6,-2.3),(2.6,-2.85),(4.1,-1.1),(3.9,1.7),(2.9,3.55),(.8,4.0),(-1.5,3.65),(-3.5,2.6)]
 platform(land,.01,.25,'ground',.96)
 # irregular hillside terraces, vertically stacked and organically aligned.
 terrace=[(-3.8,.05),(-2.67,-.75),(-1.8,-.25),(.40,-.7),(2.7,.05),(3.7,1.55),(2.6,3.45),(.85,3.8),(-1.5,3.4),(-3.25,2.25)]
 platform(terrace,.26,.38,'rock',.89);platform(terrace,.64,.085,'rock2')
 upper=[(-2.65,1.22),(-1.75,.45),(-.15,.23),(1.05,.65),(2.3,1.4),(2.35,2.85),(.78,3.4),(-1.95,3.1)]
 platform(upper,.72,.55,'rock',.86);platform(upper,1.27,.09,'ground')
 # layered rock faces / ink shapes along back and side
 for x,y,z,r,h in [(-3.45,2.6,.25,.55,1.45),(-2.9,3.1,.25,.57,1.85),(-3.43,1.85,.25,.42,1.22),(2.95,2.82,.64,.52,1.24),(2.5,3.55,.47,.45,1.6),(-1.65,3.93,.40,.52,1.35)]:
  cyl(x,y,z,r,h,'rock',5,r*.28);cyl(x+.05,y,z+h*.72,r*.5,h*.32,'rock2',5,.06)
 # meandering lower cream defensive wall, rather than a square fortress
 front=[(-3.72,-.92),(-2.6,-1.72),(-1.02,-1.85)]
 for a,b in zip(front,front[1:]):wall(a,b,.26,.48,.23,'wall','cap',False)
 right=[(.90,-1.90),(2.48,-1.96),(3.45,-.84),(3.66,.25),(3.51,1.45)]
 for a,b in zip(right,right[1:]):wall(a,b,.26,.48,.23,'wall','cap',False)
 for x,y in [(-3.72,-.92),(3.45,-.84)]:
  cyl(x,y,.26,.35,.67,'stone',8);hall(x,y,.93,.58,.58,.31,.25,tiles='roof_alt',detail=False)
 gate(0,-1.87,.26,1.75,'wall','roof_alt',height=.61)
 # covered wooden approach bridge across pale-green inlet
 box(0,-3.08,.06,1.02,2.39,.24,'wood');box(0,-3.08,.30,1.13,2.39,.07,'path')
 for x in (-.50,.50):
  railing((x,-4.26),(x,-1.90),.36,'wood',8)
  for y in (-3.82,-2.64):box(x,y,.36,.065,.065,.60,'wood')
 roof(0,-3.20,.95,1.46,1.62,.32,'roof_alt','ridge',angle=pi/2,ribs=5)
 for x in (-2.65,2.65):
  hall(x,-.75,.27,1.18,1.06,.43,.32,tiles='roof_alt',angle=(-.16 if x<0 else .19))
  tree(x+(.65 if x<0 else -.65),-.50,.27,.87,'pine')
 # several courtyards on terraces, not one dominant central castle
 steps(0,-.92,.26,1.05,1.2,.47,'stone',4);steps(-.55,.02,.72,1.05,.83,.64,'stone',4)
 hall(-1.37,1.55,1.36,2.05,1.40,.56,.47,tiles='roof',angle=-.12)
 hall(1.47,1.46,1.36,1.31,1.12,.58,.40,tiles='roof_alt',angle=.19)
 hall(-2.12,.34,.72,1.31,.84,.42,.32,tiles='roof_alt',angle=-.30)
 hall(2.35,.38,.72,1.36,.82,.42,.33,tiles='roof',angle=.28)
 # graceful narrow three-tier pagoda on higher terrace
 for j,(w,d,h,rh) in enumerate([(1.16,.98,.55,.35),(.89,.79,.43,.30),(.64,.59,.34,.25)]):
  z=[1.36,2.38,3.23][j];hall(.26,2.72,z,w,d,h,rh,tiles='roof_dark',detail=True)
 cyl(.26,2.72,4.0,.048,.29,'gold',8,.008)
 for x,y,z,sc in [(-2.75,2.02,.72,1.1),(-2.24,2.85,1.36,1.0),(2.68,2.08,.72,1.05),(1.43,3.15,1.36,.75),(-3.12,.3,.26,.9),(3.0,.51,.72,.8),(-1.72,-1.4,.26,.7),(1.67,-1.34,.26,.77)]:tree(x,y,z,sc,'pine')
 # inlaid water strokes + two small riverside boats with canopies
 for x,y,w in [(-2.8,-3.1,.85),(-3.15,-3.65,.55),(2.75,-3.25,.7),(1.8,-3.85,.55),(3.8,-2.0,.55)]:box(x,y,.016,w,.045,.025,'water2',.14)
 for x,y in [(-2.0,-3.65),(2.45,-3.35)]:
  platform(octagon(.95,.33,.15,x,y),.04,.10,'wood',.78);box(x,y,.14,.56,.25,.22,'plaster');roof(x,y,.36,.62,.44,.13,'roof_alt','ridge',ribs=3)
 assemble('MAP-129')
jade();hero();scroll()
