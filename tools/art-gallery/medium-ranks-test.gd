extends SceneTree
const FORM=preload("res://game/hex/themes/legion.gd")
var base=OS.get_environment("BASEDIR")
func _initialize():run.call_deferred()
func run():
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 var cam=Camera3D.new()
 root.add_child(cam)
 cam.current=true
 cam.set_orthogonal(9.65,.1,60.)
 cam.position=Vector3(4.85,10.44,12)
 cam.look_at(Vector3(0,1.31,0))
 var env=Environment.new()
 cam.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("444757")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e8efff")
 env.ambient_light_energy=.82
 for i in 2:
  var sun=DirectionalLight3D.new()
  root.add_child(sun)
  sun.rotation_degrees=Vector3(-48,-33,0) if not i else Vector3(-26,133,0)
  sun.light_energy=1.5 if not i else 1.16
  sun.light_color=Color("fff0e4") if not i else Color("bfd8ff")
 for k in range(7):
  var file=base+"/final/HEX-0"+str(43+k)+".glb"
  var gltf=GLTFDocument.new()
  var state=GLTFState.new()
  if gltf.append_from_file(file,state)!=OK:quit(1);return
  var actor=gltf.generate_scene(state)
  var slots=FORM.ranks(k) if k!=6 else [Vector3.ZERO]
  var scale=[.86,.78,.82,.77,.77,.78,1.0][k]
  var meshes=actor.find_children("*","MeshInstance3D",true,false)
  var triangles=0
  for mesh in meshes:
   triangles+=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
  if meshes.size()!=3 or triangles*slots.size()>320000:quit(2);return
  for batch in [false,true]:
   var unit=Node3D.new()
   root.add_child(unit)
   for mesh in meshes:
    if batch:
     var copies=MultiMesh.new()
     copies.transform_format=MultiMesh.TRANSFORM_3D
     copies.mesh=mesh.mesh
     copies.instance_count=slots.size()
     var node=MultiMeshInstance3D.new()
     node.multimesh=copies
     unit.add_child(node)
     for j in slots.size():
      copies.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),slots[j])*mesh.transform)
    else:
     for slot in slots:
      var instance=MeshInstance3D.new()
      instance.mesh=mesh.mesh
      instance.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),slot)*mesh.transform
      unit.add_child(instance)
   for j in 3:await RenderingServer.frame_post_draw
   var draws=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
   var prim=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
   print("HEX-0",43+k," n=",slots.size()," tris=",triangles," visible=",prim," batch=",batch," draws=",draws)
   if draws<1 or draws>(3 if batch else slots.size()*3):quit(3);return
   if batch:root.get_texture().get_image().save_png(base+"/rank"+str(k)+".png")
   unit.free()
  actor.free()
 print("PASS seven formations")
 quit()
