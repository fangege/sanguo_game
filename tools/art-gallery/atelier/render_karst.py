"""Render actual GLBs in Blender using a consistent ortho review camera."""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
root=Path.cwd(); ids=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [f'ENV-{i:03d}' for i in range(49,55)]
for id in ids:
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=str(root/'assets'/f'{id}.glb'))
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 pts=[o.matrix_world@Vector(c) for o in objs for c in o.bound_box]
 lo=Vector((min(v[i] for v in pts) for i in range(3)));hi=Vector((max(v[i] for v in pts) for i in range(3)))
 c=(lo+hi)/2; size=hi-lo
 scene=bpy.context.scene
 scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.use_denoising=False
 scene.render.resolution_x=540;scene.render.resolution_y=480;scene.render.resolution_percentage=100
 scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
 scene.world.color=(.18,.18,.18)
 scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=-.25
 bpy.ops.object.camera_add(location=c+Vector((.22,-8,.42)))
 cam=bpy.context.object;cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=max(size.x,size.z*540/480,size.y)*1.13;scene.camera=cam
 def light(name,pos,power,color,size):
  bpy.ops.object.light_add(type='AREA',location=c+Vector(pos));l=bpy.context.object;l.name=name;l.rotation_euler=(c-l.location).to_track_quat('-Z','Y').to_euler();l.data.energy=power;l.data.color=color;l.data.shape='DISK';l.data.size=size
 light('Sky',(-3,-4,6),750,(1,.96,.91),4)
 light('Cool bounce',(4,-2,2),160,(.72,.84,1),3)
 light('Backlight',(0,4,5),430,(.94,1,.95),3)
 scene.render.filepath=str(root/'out'/f'{id}-preview.png')
 bpy.ops.render.render(write_still=True)
