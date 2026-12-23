import os,bpy,math,sys
from mathutils import Vector
root=os.path.dirname(os.path.abspath(__file__))
for no in [int(s) for s in sys.argv[sys.argv.index('--')+1:]]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 tag='MAP-'+str(no);bpy.ops.import_scene.gltf(filepath=root+'/assets/'+tag+'.glb')
 s=bpy.context.scene
 s.render.engine='CYCLES';s.cycles.samples=12 if no%5 else 24;s.cycles.use_denoising=False;s.cycles.max_bounces=3;s.cycles.diffuse_bounces=2;s.cycles.use_adaptive_sampling=True
 s.render.resolution_x=s.render.resolution_y=1080 if no%5==0 else 620;s.render.resolution_percentage=100;s.render.film_transparent=True
 s.world=bpy.data.worlds.new('Studio');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.82,.88,1,1);s.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.79
 s.view_settings.view_transform='AgX';s.view_settings.look='AgX - High Contrast';s.view_settings.exposure=-.33
 for loc,power,color,size in [((-6,-6,12),1750,(1,.85,.67),5),((4,4,8),930,(1,.92,.79),4),((8,-3,6),430,(.73,.85,1),6)]:
  bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=color;o.rotation_euler=(Vector((0,0,1.5))-o.location).to_track_quat('-Z','Y').to_euler()
 bpy.ops.object.camera_add(location=(10,-19,14.4));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,1.8))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';s.camera=cam
 bpy.context.view_layer.update()
 verts=[cam.matrix_world.inverted()@o.matrix_world@v.co for o in s.objects if o.type=='MESH' for v in o.data.vertices]
 xs=[v.x for v in verts];ys=[v.y for v in verts]
 cam.data.ortho_scale=max(max(xs)-min(xs),max(ys)-min(ys))*1.085
 cam.location+=cam.rotation_euler.to_matrix()@Vector(((max(xs)+min(xs))*.5,(max(ys)+min(ys))*.5,0))
 s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA';s.render.filepath=root+'/preview/'+tag+'.png';bpy.ops.render.render(write_still=True)
