extends SceneTree
const Han=preload("res://game/themes/han.gd")
const Mount=preload("res://game/mount.gd")
func _initialize():
	call_deferred("run")
func portable_mesh(mesh:Mesh):
	var out=ArrayMesh.new()
	for i in mesh.get_surface_count():
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(i),mesh.surface_get_arrays(i))
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var old=mesh.surface_get_material(i)
		if old is StandardMaterial3D:
			mat.metallic=old.metallic
			mat.roughness=old.roughness
		else:mat.roughness=.85
		out.surface_set_material(i,mat)
	return out
func run():
	var jobs=JSON.parse_string(FileAccess.get_file_as_string("res://jobs.json"))
	for key in jobs:
		var j=jobs[key]
		var target="res://exported/"+key+".glb"
		if j.kind=="binary":
			var f=FileAccess.open(target,FileAccess.WRITE)
			f.store_buffer(FileAccess.get_file_as_bytes("res://"+j.path))
			continue
		var scene=Node3D.new()
		scene.name="Model"
		root.add_child(scene)
		if j.kind=="rider":
			var rider=Mount.new()
			root.add_child(rider)
			rider.build(j.hero,j.side,j.chief,true)
			# Freeze the rest pose to allow identical game variants to share the same geometry.
			for n in rider.skeleton.find_children("*","MeshInstance3D",true,false):
				var attachment=n.get_parent() as BoneAttachment3D
				var part=MeshInstance3D.new()
				part.mesh=portable_mesh(n.mesh)
				scene.add_child(part)
				part.name="Part"+str(scene.get_child_count())
				part.transform=rider.skeleton.get_bone_global_rest(attachment.bone_idx)*n.transform
			rider.free()
		else:
			var part=MeshInstance3D.new()
			part.mesh=portable_mesh(Han.new().make({"type":j.kind,"level":int(j.level)},true,j.capital,j.region,"e8b44b",false))
			scene.add_child(part)
		var doc=GLTFDocument.new()
		var state=GLTFState.new()
		var err=doc.append_from_scene(scene,state)
		if err==OK:err=doc.write_to_filesystem(state,target)
		if err!=OK:
			push_error(key+" "+str(err))
			quit(1)
			return
		scene.free()
	print("EXPORTED ",jobs.size())
	quit()
