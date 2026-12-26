import bpy,math,os
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.fps=24
def asset(name,x=0,y=0,z=0,r=0):
    before=set(sc.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath('assets/CS-'+str(name)+'.glb'))
    group=set(sc.objects)-before
    for o in group:
        if o.parent==None:
            o.location+=Vector((x,y,z))
            o.rotation_euler.z+=r
    return group
objs=asset(123)
print('ACTIONS',list(bpy.data.actions.keys()))
arm=next(o for o in objs if o.type=='ARMATURE')
act=next(a for a in bpy.data.actions if '招呼' in a.name)
arm.animation_data.use_nla=False
arm.animation_data.action=act
sc.frame_set(30)
def ground(c,z):
    bpy.ops.mesh.primitive_plane_add(size=90,location=(0,0,z))
    m=bpy.data.materials.new('ground')
    m.diffuse_color=(*c,1)
    bpy.context.object.data.materials.append(m)
ground([.42,.3,.162],-.001)
asset('039',-2.28,6,0,-.17)
asset('035',3.65,4.6)
asset('044',2.45,2.4,0,-.06)
asset('044',-2.67,2.4)
asset('030',-2.9,1,0,-.14)
asset('030',3.01,.5,0,.2)
asset('028',1.8,9)
sc.world=bpy.data.worlds.new('Sky')
sc.world.color=(.56,.68,.83)
def light(p,w,col,size):
    bpy.ops.object.light_add(type='AREA',location=p)
    l=bpy.context.object
    l.data.energy=w;l.data.color=col;l.data.shape='DISK';l.data.size=size
    l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
light((-3,-4,5),390,(1,.84,.64),3.6)
light((2,2,4),530,(1,.84,.5),2)
light((2,-4,2),90,(.7,.86,1),2)
bpy.ops.object.light_add(type='SUN',location=(0,0,5))
bpy.context.object.data.energy=1.6
bpy.context.object.data.angle=.13
bpy.context.object.rotation_euler=(.3,-.6,-.2)
bpy.ops.object.camera_add(location=(1.28,-4.34,1.69))
cam=sc.camera=bpy.context.object
target=Vector((.04,0,.935))
cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens=57
cam.data.dof.use_dof=True
cam.data.dof.focus_distance=(target-cam.location).length
cam.data.dof.aperture_fstop=1.45
sc.render.engine='CYCLES';sc.cycles.samples=108;sc.cycles.max_bounces=3
sc.cycles.use_denoising=False
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
sc.render.resolution_x=960;sc.render.resolution_y=800
sc.render.resolution_percentage=100
sc.render.filepath=os.path.abspath('out/village.png')
bpy.ops.render.render(write_still=True)
