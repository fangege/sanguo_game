# Run against a built pack with a graphics device. CAPTURE optionally stores frames.
extends SceneTree
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():run.call_deferred()

func run():
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	var light=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-45,35,0)
	light.light_energy=1.1
	var atlas=preload("res://game/sculpt.gd").surface_atlas()
	check(atlas!=null and atlas.get_width()==256,"atlas")
	for k in 7:
		var m=load("res://game/themes/medium.gd").new()
		root.add_child(m)
		check(m.build(k,[Vector3.ZERO],1.,Color.DARK_RED),"build")
		check(m.material_override.get_shader_parameter("surface_map")==atlas,"share texture")
		for near in [true,false]:
			m.pose(near,.2,0.,0.,0.)
			var colors=m.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			var kinds={}
			for c in colors:kinds[c.a8]=true
			check(kinds.has_all([1,2,4,5]),"cloth leather steel gold "+str(k))
			check(kinds.has(3)==(k in [4,5]),"coat")
			await frame(m.multimesh.mesh.get_aabb(),str(k)+str(int(near)))
		m.free()
	for level in ["near","far"]:
		var city=MeshInstance3D.new()
		city.mesh=load("res://game/themes/chique135_"+level+".res")
		root.add_child(city)
		var mat=city.mesh.surface_get_material(0)
		check(mat.get_shader_parameter("surface_map")!=null,"city texture")
		var kinds={}
		for c in city.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:kinds[c.a8]=true
		check(kinds.has_all([5,6,7,8,14]),"gold wood stone tiles walls")
		await frame(city.mesh.get_aabb(),level)
		city.free()
	print("MATERIALS5222 ",checks," checks ",failures," failures")
	quit(int(failures>0))

func frame(bounds,label):
	var cam=root.get_camera_3d()
	cam.size=bounds.size.length()*.87
	var target=bounds.get_center()
	cam.position=target+Vector3(-5.,3.2,6.)*3.
	cam.look_at(target)
	for i in 2:await RenderingServer.frame_post_draw
	if OS.get_environment("CAPTURE"):
		root.get_texture().get_image().save_png(OS.get_environment("CAPTURE")+"-"+label+".png")
