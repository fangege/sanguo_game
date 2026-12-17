"""Blender 4.3: blender -b --factory-startup -t 4 -P tools/blender4915.py [-- preview]"""
import bpy, math, sys, random
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi
scene=bpy.context.scene
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
mat=bpy.data.materials.new('Painted timber and tile')
mat.use_nodes=True
nodes=mat.node_tree.nodes
bs=nodes.get('Principled BSDF')
bs.inputs['Roughness'].default_value=.78
def face(points,c):
    i=len(verts)
    verts.extend(points)
    polys.append(tuple(range(i,len(verts))))
    colors.extend([tuple((v/255.)**2.2 for v in bytes.fromhex(c))+(1,)]*len(points))
def join(a,b,c):
    for j in range(len(a)):
        face([a[j-1],a[j],b[j],b[j-1]],c)
def box(x,y,z,w,d,h,c,t=1):
    a,b=[[(x+i*w*s/2,y+j*d*s/2,Z) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for Z,s in [(z,1),(z+h,t)]]
    join(a,b,c)
    face(b,c)
    face(a[::-1],c)
gold='edb85a'
red='ad3821'
wood='5b291e'
plaster='f5d7a1'
def roof(x,y,z,w,d,h):
    # Four curved hip slopes with kicked-up corners and capped ridge.
    ridge=max(.06,w-d*.88)
    for k in range(4):
        def p(u,v,lift=0):
            s=1-v
            a=w/2*s+v*ridge/2
            b=d/2*s
            dx,dy=[(u*a,-b),(a,u*b),(-u*a,b),(-a,-u*b)][k]
            return x+dx,y+dy,z+h*(v**1.55+.28*u**6*s**3)+lift
        n=10 if w>2.6 else 6
        for i in range(n):
            u=i*2/n-1
            r=u+2/n
            face([p(u,0,-.105),p(r,0,-.105),p(r,0),p(u,0)],gold)
            for v,q in [(0,.25),(.25,.58),(.58,1)]:
                face([p(u,v),p(r,v),p(r,q),p(u,q)],tile[i%2])
                if i==0:
                    face([p(u,v,.03),p(u+.09,v,.03),p(u+.09,q,.03),p(u,q,.03)],gold)
        box(*p(-1,0),.09,.09,h*.22,gold,.12)
    box(x,y,z+h-.04,ridge+.25,.13,.14,gold)
def hall(x,y,z,w,d,stories=1,scale=1):
    for j in range(stories):
        h=.84*scale
        box(x,y,z,w*.76,d*.78,h,red if j==0 else wood)
        box(x,y,z+h*.22,w*.78,d*.80,h*.51,plaster if j==0 else 'df963f')
        for s in (-1,1):
            for i in range(5):
                box(x+(i-2)*w*.19,y+s*d*.4,z,.096,.12,h,red)
            box(x,y+s*d*.41,z,w*.19,.07,h*.8,wood)
        box(x,y,z+h*.85,w*.9,d*.91,.15,wood)
        roof(x,y,z+h+.08,w,d,scale*.93)
        z+=h+scale*.65
        w*=.80
        d*=.79
def city(key):
    global tile,verts,polys,colors
    verts,polys,colors=[],[],[]
    luo=key=='n7'
    shu=key=='cd'
    tile={'n7':['d4791b','e88a23'],'cd':['167373','207f80'],'n8':['293e55','354d65']}[key]
    w,d=(5.9,5.1) if luo else (5.25,5.25) if shu else (5.65,4.55)
    H=1.28 if shu else 1.65 if luo else 2.03
    stone='968d7a' if shu else '807870' if luo else '606677'
    box(0,0,-.84,w*2+1.3,d*2+1.3,.94,stone,.95)
    box(0,0,.1,w*2,d*2,.1,'bc9b70')
    box(0,0,.2,1.58,d*1.6,.03,'ddc297')
    for s in (-1,1):
        for x,y,a,b in [(s*w,0,.78,2*d),(s*(w+.68)/2,-d,w-.68,.83),(s*w/2,d,w,.83)]:
            box(x,y,0,a+.31,b+.31,H,stone,.94)
            box(x,y,H,a,b,.14,'b6ac98')
            box(x,y,.23,a+.29,b+.29,.17,'524e4b')
        # Random courses and dressed stone quoins follow the batter of the wall.
        palette={'cd':['9e9584','8c8370'],'n7':['968c82','736d64'],'n8':['6a7180','52596a']}[key]
        for j in range(4):
            z=.43+j*(H-.43)/4
            for i in range(12):
                u=(i-5.5+.45*(j%2))/6
                if random.random()<.54 and (s==1 or abs(u)>.32):
                    box(w*u,s*(d+.57-.033*z/H),z,.73,.027,(H-.47)/4,random.choice(palette))
                if random.random()<.54:
                    box(s*(w+.55-.033*z/H),d*u,z,.028,.68,(H-.47)/4,random.choice(palette))
        for i in range(16):
            box(s*w,(i-7.5)*d/8,H+.13,.53,.39,.33,stone)
            if abs(i-7.5)>1.5 or s==1:box((i-7.5)*w/8,s*d,H+.13,.4,.52,.33,stone)
        for t in (-1,1):
            x,y=s*w,t*d
            box(x,y,0,1.68,1.68,H+.48,stone,.78)
            hall(x,y,H+.47,1.98,1.98,1,.71)
        for y in ([-2.25,1.6,3.55] if luo else [-2.4,.15,2.77]):
            hall(s*(w-1.6),y,.22,2.05,1.8,1,.76)
        if not shu:
            box(s*w,0,.05,1.51,2,H+.33,stone,.83)
            hall(s*w,0,H+.36,1.84,2,1,.65)
        if key=='n8':
            for j in range(3):
                box(s*2.15,-3+j*1.13,.22,.85,.85,.65,'805035',.47)
                box(s*2.15,-3+j*1.13,.87,.81,.81,.58,'b84229',.06)
        if shu:
            box(s*2,-1,.21,1.5,4.7,.05,'378586')
            box(s*2,-1,.28,1.65,.53,.13,'a94327')
            for j in range(8):
                x=s*(2.84+random.uniform(-.45,.45))
                y=-3.45+j*.89
                box(x,y,.26,.12,.12,.99,wood)
                for k in range(3):
                    a=random.random()*2*pi
                    b=1.1+k*.34
                    X,Y=x+.28*cos(a),y+.28*sin(a)
                    ring=[(X+.56*cos(i*pi/3),Y+.56*sin(i*pi/3),b) for i in range(6)]
                    for i in range(6):
                        face([ring[i-1],ring[i],(X,Y,b+.60)],['497734','659733','9faf3c'][k])
                        face([ring[i],ring[i-1],(x,y,b-.4)],'30532c')
    box(0,-d,H-.42,3.1,1.53,.61,stone)
    for s in [-1,1]:
        box(s*1.2,-d,.05,1,1.65,H-.08,stone)
        box(s*.73,-d-.83,.05,.13,.13,H-.25,wood)
    for s in (-1,1):
        for j in range(4):
            box(s*1.52,-d-.83,.08+j*.24*H,.32,.1,.20*H,'aa9d87')
        box(s*1.13,-d-.87,H-.26,.18,.18,.29,'e24721')
    box(0,-d-.79,H-.15,1.1,.11,.44,gold)
    box(0,-d-.86,H-.10,.98,.08,.34,wood)
    box(0,-d+.21,.06,1.49,.12,H-.36,'3a201c')
    hall(0,-d,H+.18,3.75,2,2 if not shu else 1,.78)
    base=.24
    for j in range(3):
        box(0,1.45,base,5.65-.26*j,4-.27*j,.24,'c7b9a2' if j!=1 else stone)
        base+=.24
    for i in range(6):box(0,-1.7+.22*i,.22,1.74,.23,.12*(i+1),'ddcdb9')
    hall(0,1.47,base,6 if luo else 4.9,3.85,3 if not shu else 2,1.28 if luo else 1.12)
    if luo:
        for s in [-1,1]:hall(s*2.14,-2.36,.21,1.64,1.56,2,.75)
    if shu:hall(-1.68,3.88,.21,2.22,1.76,3,.94)
    mesh=bpy.data.meshes.new(key)
    mesh.from_pydata(verts,[],polys)
    # Store base colour in an embedded PNG. Never rely on COLOR_0 in GL drivers.
    paint=mat.copy()
    mesh.materials.append(paint)
    palette=bpy.data.images.new(key+'_paint',32,32,alpha=False)
    slots={}
    for c in colors:
        if c in slots:continue
        i=len(slots)
        assert i<1024
        palette.pixels[4*i:4*i+4]=[v**(1/2.2) for v in c]
        slots[c]=((i%32+.5)/32,(i//32+.5)/32)
    palette.update()
    palette.pack()
    uv=mesh.uv_layers.new(name='Paint')
    uv.data.foreach_set('uv',[v for loop in mesh.loops for v in slots[colors[loop.vertex_index]]])
    texture=paint.node_tree.nodes.new('ShaderNodeTexImage')
    texture.image=palette
    texture.interpolation='Closest'
    paint.node_tree.links.new(texture.outputs['Color'],paint.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
    mesh.update()
    obj=bpy.data.objects.new(key,mesh)
    scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    path=Path('data/city_'+key+'.glb').resolve()
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,export_vertex_color='NONE',export_materials='EXPORT')
    path.replace(path.with_suffix('.bin'))
    return obj
random.seed(4915)
objects=[]
for key in ('n7','n8','cd'):objects.append(city(key))
if 'preview' in sys.argv:
    scene.render.engine='CYCLES'
    scene.cycles.samples=18
    scene.cycles.use_denoising=False
    scene.world.color=(.48,.57,.67)
    bpy.ops.object.light_add(type='SUN')
    bpy.context.object.rotation_euler=(.44,-.58,-.35)
    bpy.context.object.data.energy=3.4
    bpy.context.object.data.angle=.13
    bpy.ops.object.camera_add(location=(0,-36,28))
    scene.camera=bpy.context.object
    scene.camera.rotation_euler=(Vector((0,0,1.9))-scene.camera.location).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type='ORTHO'
    scene.camera.data.ortho_scale=51
    for i,obj in enumerate(objects):
        obj.location.x=16*(i-1)
        obj.rotation_euler.z=-.42
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.26))
    floor=bpy.data.materials.new('Ink')
    floor.diffuse_color=(.038,.052,.059,1)
    bpy.context.object.data.materials.append(floor)
    scene.render.resolution_x,scene.render.resolution_y=1920,626
    scene.render.image_settings.file_format='JPEG'
    scene.render.filepath=str(Path('preview.jpg').resolve())
    bpy.ops.render.render(write_still=True)
