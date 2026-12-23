"""Original 2nd-level capital, inspired by chunky high-fantasy stone/blue roof art direction.
Different silhouette: broad central gatehouse and two forward watchtowers, a single tall
rear central command tower and two low flanking service wings; original pennant ornament.
Run with Blender 4.x. The shared primitive library is build_cities.py.
"""
import os,math,random,bpy
from mathutils import Vector
from math import sin,cos,pi
ROOT=os.path.dirname(os.path.abspath(__file__))
# Reuse primitive generators only, not the previous cities.
lib=os.path.join(ROOT,'build_cities.py')
if not os.path.exists(lib):lib=os.path.join(ROOT,'build_city_concepts.py')
if not os.path.exists(lib):lib=os.path.join(ROOT,'../city-designs/build_cities.py')
exec(open(lib,encoding='utf-8').read().split('# DESIGN A:')[0],globals())
ROOT=os.path.dirname(os.path.abspath(__file__))
ASSETS=ROOT+'/assets';PREVIEW=ROOT+'/preview';os.makedirs(ASSETS,exist_ok=True);os.makedirs(PREVIEW,exist_ok=True)
R=random.Random(23130)
reset(dict(base='505A62',ground='6F7855',grass='536B3F',path='7A8181',stone='788895',stone1='8898A0',stone2='697C8D',stone3='98A4AE',stone4='65727F',mortar='46545F',trim='A1ADB3',trim_dark='556571',wood='4C3529',wood1='6B4933',wood2='856148',iron='8B9AA7',iron_dark='49576A',blue='1946B9',blue1='2354CC',blue2='163997',blue3='285DDF',blue4='173285',blue_shadow='122956',black='18232E',flag='1847B5',gold='D8AA55',bronze='AD8144',leaf='49693C',leaf2='668B48',trunk='5B4B36',earth='686747'))
stones=['stone','stone','stone1','stone2','stone3','stone4'];blues=['blue','blue','blue1','blue2','blue3','blue4']
# Rounded/chamfered hand-cut ashlar, not sharply extruded rectangular gray boxes.
def ashlar(x,y,z,w,d,h,mat,ang=0,bevel=.035):
 b=min(bevel,w*.17,d*.17,h*.21);a=w/2;c=d/2;co,si=cos(ang),sin(ang)
 vs=[]
 layers=[(0,b),(b,0),(h-b,0),(h,b)] if min(w,d,h)>.32 else [(0,0),(h,0)]
 for zz,inset in layers:
  u=a-inset;v=c-inset;k=min(b,u*.4,v*.4)
  for xx,yy in [(-u+k,-v),(u-k,-v),(u,-v+k),(u,v-k),(u-k,v),(-u+k,v),(-u,v-k),(-u,-v+k)]:
   vs.append((x+xx*co-yy*si,y+xx*si+yy*co,z+zz))
 fs=[tuple(reversed(range(8))),tuple(range((len(layers)-1)*8,len(layers)*8))]
 for j in range(len(layers)-1):
  for i in range(8):fs.append((j*8+i,j*8+(i+1)%8,(j+1)*8+(i+1)%8,(j+1)*8+i))
 poly(vs,fs,mat)
def masonry(a,b,z,h,thick,block=.57,row=.32):
 dx=b[0]-a[0];dy=b[1]-a[1];L=math.hypot(dx,dy);ang=math.atan2(dy,dx);nx,ny=-dy/L,dx/L
 box((a[0]+b[0])/2,(a[1]+b[1])/2,z,L,thick,h,'mortar',ang)
 rows=max(1,round(h/row));rh=h/rows
 for r in range(rows):
  breaks=[0];pos=(block*.50 if r%2 else block)*R.uniform(.84,1.10)
  while pos<L-.12:breaks.append(pos);pos+=block*R.uniform(.82,1.18)
  breaks.append(L)
  for u,v in zip(breaks,breaks[1:]):
   if v-u<.09:continue
   xc=a[0]+dx*(u+v)/2/L;yc=a[1]+dy*(u+v)/2/L
   # Two outer skins with a recessed mortar core. Minor stone size and depth variation.
   for sign in ((-1,) if thick<=.12 else (-1,1)):
    t=.10+R.uniform(-.015,.025)
    ashlar(xc+sign*nx*(thick/2-.022),yc+sign*ny*(thick/2-.022),z+r*rh+.012,v-u-.025,t,rh-.026,R.choice(stones),ang,.026)
def trimwall(a,b,z,h,thick,parapet=True):
 masonry(a,b,z,h,thick)
 dx,dy=b[0]-a[0],b[1]-a[1];L=math.hypot(dx,dy);ang=math.atan2(dy,dx)
 ashlar((a[0]+b[0])/2,(a[1]+b[1])/2,z+h,L+.06,thick+.19,.16,'trim',ang,.045)
 if parapet:
  n=round(L/.56)
  for j in range(n):
   u=(j+.5)/n;ashlar(a[0]+dx*u,a[1]+dy*u,z+h+.16,.32,thick+.10,.25,R.choice(stones),ang,.036)
def front_panel(x,y,z,w,h,ang=0):
 # original recessed-feeling slit with wedge-shaped arch moulding. Face points toward local -Y.
 co,si=cos(ang),sin(ang)
 def pt(u,v,zz):return x+u*co-v*si,y+u*si+v*co,z+zz
 r=w/2;spring=h-r
 shape=[(-r,0),(r,0),(r,spring)]+[(r*cos(i*pi/8),spring+r*sin(i*pi/8)) for i in range(1,9)]
 poly([pt(u,-.025,v) for u,v in shape],[tuple(range(len(shape)))],'black')
 out=r+.10
 for i in range(9):
  a=i*pi/9;b=(i+1)*pi/9
  verts=[pt(rr*cos(q),dep,spring+rr*sin(q)) for dep in (-.11,-.03) for rr,q in [(r,a),(out,a),(out,b),(r,b)]]
  poly(verts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],R.choice(['trim','stone1','stone3']))
 for s in (-1,1):
  a,b,_=pt(s*(r+.05),-.075,0);ashlar(a,b,z,.10,.10,spring,'trim',ang,.012)
 a,b,_=pt(0,-.06,0);ashlar(a,b,z-.06,w+.25,.24,.085,'trim_dark',ang,.024)
# Independently model rows of glazed cobalt tiles, with thicker eaves and raised metal hip ridges.
def tile_roof(x,y,z,w,d,h,pyramid=False):
 rings=[(w*.5,d*.5,0),(w*.43,d*.43,h*.10),(w*.35,d*.35,h*.31),(w*.265,d*.265,h*.57),(w*.16,d*.16,h*.82),(w*.045 if pyramid else w*.15,.025,h)]
 def corners(a,b,zz):return [Vector((x-a,y-b,z+zz)),Vector((x+a,y-b,z+zz)),Vector((x+a,y+b,z+zz)),Vector((x-a,y+b,z+zz))]
 rr=[corners(*v) for v in rings];v=[tuple(a) for row in rr for a in row];fs=[(0,3,2,1),(20,21,22,23)]
 for j in range(5):
  for k in range(4):fs.append((j*4+k,j*4+(k+1)%4,(j+1)*4+(k+1)%4,(j+1)*4+k))
 poly(v,fs,'blue_shadow')
 for k in range(4):
  for j in range(5):
   a,b=rr[j][k],rr[j][(k+1)%4];c,d1=rr[j+1][(k+1)%4],rr[j+1][k]
   normal=(b-a).cross(d1-a).normalized()
   if normal.z<0:normal=-normal
   cols=max(3,round((b-a).length/.19))
   for i in range(cols):
    u=(i+.025)/cols;v1=(i+.975)/cols
    p=a.lerp(b,u);q=a.lerp(b,v1);r=d1.lerp(c,v1);s=d1.lerp(c,u)
    # rounded barrel profile: raised middle strip along slope, joints stagger with organically varied color.
    mid0=p.lerp(q,.5)+normal*.047;mid1=s.lerp(r,.5)+normal*.036
    p+=normal*.014;q+=normal*.014;r+=normal*.012;s+=normal*.012
    poly([tuple(t) for t in (p,mid0,q,s,mid1,r)],[(0,1,4,3),(1,2,5,4)],R.choice(blues))
   # pronounced dark shadowed row underlay above the tiles
   if j==0:beam(tuple(a+Vector((0,0,-.03))),tuple(b+Vector((0,0,-.03))),.095,'blue_shadow')
  for j in range(5):beam(tuple(rr[j][k]+Vector((0,0,.045))),tuple(rr[j+1][k]+Vector((0,0,.045))),.065,'iron')
 beam((x-rings[-1][0],y,z+h+.04),(x+rings[-1][0],y,z+h+.04),.10,'iron')
 for sign in (-1,1):
  cyl(x+sign*rings[-1][0],y,z+h+.02,.08,.20,'iron',6,.012)
def tower(x,y,z,w,d,h,roofh,detail=True):
 # stepped plinth, chamfered corners, narrow windows and dark timber tie beams
 ashlar(x,y,z,w+.40,d+.40,.27,'base',bevel=.09);ashlar(x,y,z+.27,w+.20,d+.20,.16,'trim_dark',bevel=.045)
 z0=z+.43;h0=h-.43
 corners=[(x-w/2,y-d/2),(x+w/2,y-d/2),(x+w/2,y+d/2),(x-w/2,y+d/2)]
 # core and stone facade panel; leave all surfaces neutral and chunky.
 box(x,y,z0,w-.12,d-.12,h0,'mortar')
 for i in range(4):masonry(corners[i],corners[(i+1)%4],z0,h0,.10,block=.46,row=.29)
 for sx in (-1,1):
  for sy in (-1,1):
   n=round(h0/.32)
   for j in range(n):ashlar(x+sx*(w/2-.07),y+sy*(d/2-.07),z0+j*h0/n,.27,.27,h0/n-.015,R.choice(['stone1','trim','stone3']),bevel=.045)
 if detail:
  for a in (0,pi/2,pi,3*pi/2):
   rr=d/2+.065 if a in (0,pi) else w/2+.065;xx=x+sin(a)*rr;yy=y-cos(a)*rr
   front_panel(xx,yy,z0+.52,.24,.65,a)
   front_panel(xx,yy,z0+h0*.57,.21,.53,a)
  for hz in (z0+.29,z0+h0*.71):
   for shift in (-1,1):
    box(x,y+shift*(d/2+.09),hz,w-.33,.12,.13,'wood')
    box(x+shift*(w/2+.09),y,hz,.12,d-.33,.13,'wood')
 ashlar(x,y,z+h,w+.26,d+.26,.16,'trim',bevel=.04)
 # top open-looking observation arcade with heavy stone columns and dark apertures
 box(x,y,z+h+.16,w-.12,d-.12,.36,'black')
 for side in (-1,1):
  for i in range(4):
   u=-w*.42+i*w*.84/3;ashlar(x+u,y+side*d*.44,z+h+.15,.14,.24,.37,'stone1',bevel=.022)
   v=-d*.42+i*d*.84/3;ashlar(x+side*w*.44,y+v,z+h+.15,.24,.14,.37,'stone1',bevel=.022)
 ashlar(x,y,z+h+.53,w+.28,d+.28,.11,'trim_dark',bevel=.026)
 tile_roof(x,y,z+h+.64,w+.58,d+.58,roofh,True)
def emblem(x,y,z,scale=.35,mat='gold'):
 # original simple sun/diamond motif, explicitly not the reference heraldry
 v=[(x,y,z+scale),(x+scale*.65,y,z),(x,y,z-scale),(x-scale*.65,y,z),(x,y-.055,z)]
 poly(v,[(4,0,1),(4,1,2),(4,2,3),(4,3,0)],mat)
 for a in range(0,8,2):
  t=a*pi/4;beam((x+cos(t)*scale*.76,y-.04,z+sin(t)*scale*.76),(x+cos(t)*scale*1.24,y-.04,z+sin(t)*scale*1.24),.036,mat)
def pennant(x,y,z):
 ashlar(x,y,z,.42,.42,.22,'base',bevel=.055);cyl(x,y,z+.22,.06,1.35,'wood',9);beam((x-.48,y,z+1.49),(x+.48,y,z+1.49),.092,'wood')
 # Dark blue split-tail cloth, gold piping, central invented sun sigil.
 coords=[(-.36,0),(.36,0),(.36,-.86),(.13,-.78),(0,-.99),(-.13,-.78),(-.36,-.86)]
 vs=[(x+u,y-.022-.025*cos(u*5),z+1.45+h) for u,h in coords];poly(vs,[(0,1,2,3,4,5,6)],'flag')
 for i in range(len(vs)):beam(vs[i],vs[(i+1)%len(vs)],.021,'gold')
 emblem(x,y-.07,z+.98,.20)
# plan: 9x8 raised footprint, imposing gatehouse, two towers in the front, tall octagonal-like
# command building at the rear (single dominant tower rather than the reference's four equal towers).
platform(octagon(9.6,8.9,.56),-.43,.38,'base',.94);platform(octagon(9.6,8.9,.56),-.05,.14,'ground')
# stepped, gently bevelled fortress base
platform(octagon(8.8,7.8,.52,0,.12),.09,.22,'trim_dark',.98)
# outer walls, open gate cut in front
for a,b in [((-3.9,-3.22),(-1.36,-3.22)),((1.36,-3.22),(3.9,-3.22)),((3.9,-3.22),(3.9,3.54)),((3.9,3.54),(-3.9,3.54)),((-3.9,3.54),(-3.9,-3.22))]:trimwall(a,b,.30,1.30,.46,True)
# front flanking towers: broad squared ashlar forms, shorter than rear keep
tower(-2.87,-2.62,.31,1.66,1.64,2.52,.98)
tower(2.87,-2.62,.31,1.66,1.64,2.52,.98)
# gatehouse spans front, deep projecting canopy with blue tiles. Original doorway segmented stone arch.
for x in (-1.10,1.10):masonry((x,-3.60),(x,-2.40),.31,1.38,.58,.42,.28)
box(0,-2.98,1.68,2.88,1.20,.64,'mortar')
masonry((-1.44,-3.61),(1.44,-3.61),1.68,.64,.10,.43,.27)
ashlar(0,-2.98,2.32,3.10,1.52,.13,'trim')
# doors set back inside entrance; visibly planked and iron banded
for i in range(10):
 x=-.93+i*.205;ashlar(x,-3.41,.32,.196,.12,1.43,R.choice(['wood','wood1','wood2']),bevel=.018)
for x in (-.49,.49):
 for z in (.53,1.14):
  box(x,-3.50,z,.85,.075,.09,'iron_dark')
  for u in (-.34,.0,.34):sphere(x+u,-3.57,z+.046,.042,.022,.042,'iron',8,4)
for x in (-.17,.17):sphere(x,-3.56,1.00,.073,.035,.073,'bronze',10,4)
# elaborate doorway arch ring (larger original semi-circular opening)
r=1.04;spring=1.09
for i in range(12):
 a=i*pi/12;b=(i+1)*pi/12;verts=[(rr*cos(q),y,spring+rr*sin(q)) for y in (-3.82,-3.60) for rr,q in [(r,a),(r+.25,a),(r+.25,b),(r,b)]]
 poly(verts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],R.choice(['stone1','trim','stone3']))
for s in (-1,1):
 for j in range(3):ashlar(s*1.16,-3.73,.32+j*.27,.26,.25,.26,'trim',bevel=.033)
# gatehouse separate upper floor (timber-lined arcade).
box(0,-2.98,2.45,2.73,1.17,.48,'black')
for x in (-1.19,-.60,0,.60,1.19):
 for y in (-3.56,-2.41):ashlar(x,y,2.45,.17,.22,.48,'trim',bevel=.022)
tile_roof(0,-2.98,2.93,3.40,1.90,.84,False)
emblem(0,-3.86,2.10,.25)
# dominant inner watch/command tower, distinct taller rear silhouette.
tower(0,1.32,.31,2.60,2.22,3.52,1.36)
# lower administrative wings: sloped blue roof, timber-brace inset details, rear and side courtyards
for x in (-2.47,2.47):
 box(x,.62,.31,1.74,2.28,.97,'mortar')
 for a,b in [((x-.87,-.52),(x+.87,-.52)),((x+.87,-.52),(x+.87,1.76)),((x+.87,1.76),(x-.87,1.76)),((x-.87,1.76),(x-.87,-.52))]:masonry(a,b,.31,.97,.10,.40,.25)
 for u in (-.54,.54):
  front_panel(x+u,-.60,.53,.22,.46)
  beam((x+u,-.62,.39),(x-u*.45,-.62,1.22),.09,'wood')
 ashlar(x,.62,1.28,1.98,2.45,.14,'trim')
 tile_roof(x,.62,1.42,2.10,2.57,.82,False)
# back corner low stone sentry bastions capped with battlements instead of duplicating roof towers.
for x in (-3.35,3.35):
 ashlar(x,2.98,.31,1.30,1.24,1.74,'stone2',bevel=.10)
 for y in (2.43,3.52):
  for j in range(3):ashlar(x-.39+j*.39,y,2.05,.23,.27,.29,'trim',bevel=.035)
 ashlar(x,2.98,1.97,1.42,1.38,.13,'trim_dark')
# stone steps lead to entry and open front stone path
for j in range(4):ashlar(0,-4.04+j*.18,.11,2.23,.74-j*.12,.07*(j+1),'trim_dark',bevel=.025)
for x in (-2.05,2.05):pennant(x,-4.10,.10)
# paving road in inner courtyard and outer perimeter detail
for j in range(6):
 for i in range(3):
  ashlar((i-1)*.52,j*.37-1.80,.31,.49,.35,.035,R.choice(['path','stone2','stone1']),bevel=.010)
for x in (-4.35,4.35):
 for y in (-2.2,-.8,.8,2.4):
  for k in range(3):
   xx=x+R.uniform(-.13,.13);yy=y+R.uniform(-.18,.18)
   sphere(xx,yy,.13,R.uniform(.10,.19),R.uniform(.09,.17),R.uniform(.04,.09),'grass',7,3)
for x,y in [(-4.3,-3.3),(4.1,-3.6),(-3.6,3.98),(3.7,3.94)]:
 sphere(x,y,.13,.19,.15,.09,'stone4',7,4)
# Mesh batching, PBR roughness and stone/grain tile textures. Uses small generated image materials;
# exported GLB embeds them, no external texture dependencies.
import numpy as np
rng=np.random.default_rng(130)
def texture(mat_name,scale=.08):
 m=P[mat_name];bs=m.node_tree.nodes.get('Principled BSDF');base=np.array(bs.inputs['Base Color'].default_value[:3])
 n=128
 # multiply linear material colors by multi-scale low-contrast variation; 8-bit image in sRGB.
 def coarse(k):
  a=rng.random((k,k));yy,xx=np.meshgrid(np.linspace(0,k-1,n),np.linspace(0,k-1,n),indexing='ij')
  i=np.minimum(yy.astype(int),k-2);j=np.minimum(xx.astype(int),k-2);dy=yy-i;dx=xx-j
  return a[i,j]*(1-dy)*(1-dx)+a[i+1,j]*dy*(1-dx)+a[i,j+1]*(1-dy)*dx+a[i+1,j+1]*dy*dx
 noise=(coarse(5)-.5)*.24+(coarse(15)-.5)*.15+(rng.random((n,n))-.5)*.14
 if mat_name.startswith('wood'):noise+=(coarse(7)-.5)*.12
 val=np.clip(base[None,None,:]*(1+noise[:,:,None]),0,1)
 # Image pixels expressed in linear; Blender packs PNG with color conversion.
 rgba=np.concatenate((val,np.ones((n,n,1))),axis=2).astype(np.float32)
 im=bpy.data.images.new('Patina_'+mat_name,n,n,alpha=True);im.colorspace_settings.name='sRGB';im.pixels.foreach_set(rgba.ravel());im.pack()
 tx=m.node_tree.nodes.new('ShaderNodeTexImage');tx.image=im;tx.interpolation='Linear';m.node_tree.links.new(tx.outputs['Color'],bs.inputs['Base Color'])
for name in list(P):
 vs,fs=B[name]
 if not fs:continue
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],fs);mesh.update();obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);obj.data.materials.append(P[name]);obj.select_set(True)
 if name.startswith(('stone','wood','blue')) or name in ('base','trim','trim_dark','mortar'):
  texture(name)
  uv=mesh.uv_layers.new(name='SurfaceUV')
  for face in mesh.polygons:
   normal=face.normal;axis=max(range(3),key=lambda q:abs(normal[q]));axes=[i for i in range(3) if i!=axis]
   for li in face.loop_indices:
    p=mesh.vertices[mesh.loops[li].vertex_index].co;uv.data[li].uv=(p[axes[0]]*1.3,p[axes[1]]*1.3)
 if name.startswith('iron'):P[name].node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.35
bpy.ops.export_scene.gltf(filepath=ASSETS+'/MAP-130.glb',export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_materials='EXPORT')
bpy.ops.wm.save_as_mainfile(filepath=ASSETS+'/MAP-130.blend')
# Matched isometric workbench image of exported geometry (no in-game lighting/terrain).
scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=1100;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
s=scene.display.shading;s.light='STUDIO';s.studiolight_rotate_z=.45;s.color_type='MATERIAL';s.show_shadows=True;s.show_cavity=True;s.cavity_type='BOTH';s.curvature_ridge_factor=1.30;s.curvature_valley_factor=1.15;s.show_specular_highlight=True;s.background_type='WORLD';scene.world.color=(.20,.20,.20);scene.view_settings.view_transform='Standard';scene.view_settings.exposure=.60
bpy.ops.object.camera_add(location=(13,-18,14.4));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,1.75))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=12.8;scene.camera=cam
scene.render.image_settings.file_format='PNG';scene.render.filepath=PREVIEW+'/MAP-130.png';bpy.ops.render.render(write_still=True)
