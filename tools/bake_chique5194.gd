# godot --headless --path . --script tools/bake_chique5194.gd -- /private/MAP-135.glb
extends SceneTree
const SOURCE_SHA="b4e3cf625f9b3ad940097df30b94b25f64719d8bc158acce29f30ba373b31813"
# Omit only decorative batches. Keep walls, the underlying tiled roofs and the mast.
const DETAIL=["roof2","roof4","grass1","grass2","grass3","window","iron","lantern"]

func bake(scene,near):
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	for obj in scene.find_children("*","MeshInstance3D",true,false):
		if not near and str(obj.name) in DETAIL:continue
		var mesh=obj.mesh
		for i in mesh.get_surface_count():
			var a=mesh.surface_get_arrays(i)
			var color=mesh.surface_get_material(i).albedo_color
			var part=str(obj.name)
			var kind=7
			if part.begins_with("stone"):kind=14
			elif part.begins_with("roof"):kind=8
			elif part.begins_with("wood"):kind=6
			elif part.begins_with("gold") or part=="bronze":kind=5
			elif part=="iron":kind=4
			elif part=="flag":kind=1
			elif part in ["black","window","lantern"]:kind=0
			color.a=kind/255.
			var start=vertices.size()
			vertices.append_array(a[Mesh.ARRAY_VERTEX])
			normals.append_array(a[Mesh.ARRAY_NORMAL])
			for j in a[Mesh.ARRAY_VERTEX].size():colors.append(color)
			if a[Mesh.ARRAY_INDEX]!=null:
				for index in a[Mesh.ARRAY_INDEX]:indices.append(start+index)
			else:
				for index in range(start,vertices.size()):indices.append(index)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://game/themes/chique.gdshader")
	var atlas=preload("res://game/sculpt.gd").surface_atlas()
	if atlas==null:return ERR_FILE_NOT_FOUND
	paint.set_shader_parameter("surface_map",atlas)
	result.surface_set_material(0,paint)
	result.set_meta("model_id","MAP-135")
	# Low walls and raised keep in local space, excluding the grass apron.
	result.set_meta("pick_bounds",[
		AABB(Vector3(-3.75,0,-3.35),Vector3(7.5,2.4,6.85)),
		AABB(Vector3(-1.9,2.4,-2.62),Vector3(3.8,4.2,3.8))
	])
	result.set_meta("source_sha256",SOURCE_SHA)
	var lod="near" if near else "far"
	print(lod," ",vertices.size()," vertices, ",indices.size()/3," triangles ",result.get_aabb())
	return ResourceSaver.save(result,"res://game/themes/chique135_"+lod+".res",ResourceSaver.FLAG_COMPRESS)

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or FileAccess.get_sha256(args[0])!=SOURCE_SHA:
		push_error("Expected the private MAP-135.glb from Hero Cities V1.9.0")
		quit(1)
		return
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_file(args[0],state)!=OK:
		quit(1)
		return
	var scene=doc.generate_scene(state)
	var ok=bake(scene,true)==OK and bake(scene,false)==OK
	scene.free()
	quit(0 if ok else 1)
