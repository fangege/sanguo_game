extends SceneTree
const Han=preload("res://game/themes/han.gd")
const Scroll=preload("res://game/themes/scroll/precinct.gd")
const Craft=preload("res://game/themes/jade/craft.gd")
const Country=preload("res://game/hex/country.gd")
const Landscape=preload("res://game/hex/themes/landscape.gd")
const ScrollLand=preload("res://game/hex/themes/scroll_land.gd")
const Legion=preload("res://game/hex/themes/legion.gd")
const Stage=preload("res://game/hex/stage.gd")
func _initialize():call_deferred("run")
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
func piece(scene,mesh,position=Vector3.ZERO):
	var n=MeshInstance3D.new()
	n.mesh=portable_mesh(mesh)
	scene.add_child(n)
	n.position=position
	return n
func run():
	var jobs=JSON.parse_string(FileAccess.get_file_as_string("res://theme-jobs.json"))
	for key in jobs:
		var j=jobs[key]
		var scene=Node3D.new()
		scene.name="Model"
		root.add_child(scene)
		var mesh
		match j.kind:
			"landmark":
				var han=Scroll.new() if j.themes[0]=="scroll" else Han.new()
				if j.themes[0]=="scroll":
					han.red="b74729"
					han.slate="325158"
					han.beam="683927"
				mesh=han.make({"type":j.site_type,"level":int(j.level)},true,j.capital,j.region,"e8b44b",j.themes[0]=="hero")
			"craft":mesh=Craft.new().make_piece(int(j.variant),false)
			"garden":mesh=preload("res://game/themes/scroll/garden.gd").new().specimen(int(j.variant),false)
			"peak":mesh=preload("res://game/themes/scroll/peaks.gd").new().build(int(j.variant),false)
			"hero_tree":mesh=preload("res://game/themes/hero_crown.gd").new().make(bool(j.variant))
			"hero_rock":mesh=preload("res://game/grove.gd").new().crag()
			"field":mesh=preload("res://game/themes/field_detail.gd").new().make(j.variant)
			"hex_tree","hex_ridge":
				var land=ScrollLand.new() if j.themes[0]=="scroll" else Landscape.new()
				land.rng.seed=7813
				for i in 4:
					var tree=land.canopy(i)
					if j.kind=="hex_tree" and i==int(j.variant):mesh=tree
				if j.kind=="hex_ridge":mesh=land.ridge()
			"produce":mesh=preload("res://game/themes/produce.gd").new().make(j.variant,j.themes[0]=="hero")
			"hex_bridge":
				mesh=Country.new().bridge() if int(j.variant)==2 else Landscape.span(4 if int(j.variant)==0 else 7)
			"hex_district":
				var cells=[Vector2i(10,4),Vector2i(9,4),Vector2i(11,4),Vector2i(9,3),Vector2i(9,5),Vector2i(10,3),Vector2i(10,5)].slice(0,int(j.size))
				for i in cells.size():cells[i].x-=cells[i].y>>1
				var board={"city":cells[0],"city_cells":cells,"DIR":[Vector2i.RIGHT,Vector2i.DOWN,Vector2i(-1,1),Vector2i.LEFT,Vector2i.UP,Vector2i(1,-1)]}
				mesh=Country.new().district(board,cells[int(j.variant)])
			"ship":
				var life=preload("res://game/life.gd").new()
				root.add_child(life)
				var boat=build_ship(life,int(j.variant))
				boat.reparent(scene,false)
				for n in boat.get_children():
					if n is MeshInstance3D and n.material_override:
						var m=n.mesh.duplicate()
						m.material=n.material_override
						n.mesh=m
						n.material_override=null
				life.free()
			"hex_fort":mesh=Country.new().fort(true)
			"hex_camp":mesh=Country.new().fort(false)
			"hex_debris":mesh=Country.new().debris()
			"hex_engine":
				var country=Country.new()
				piece(scene,country.engine())
				piece(scene,country.lever(),Vector3(0,2.26,.09))
			"hex_unit":
				var stage=Stage.new()
				stage.battle={"factions":["wei","shu"]}
				stage.style=preload("res://game/hex/themes/jade.gd").new()
				var k=int(j.variant)
				var parts=stage.uniform_kit(2 if k in [4,5] else 1 if k==3 else 0,0,k)
				stage.soldier(scene,parts,Vector3.ZERO,k in [4,5])
				for n in scene.find_children("*","MeshInstance3D",true,false):n.mesh=portable_mesh(n.mesh)
				stage.cam.free()
				stage.sparks.free()
				stage.free()
		if mesh:piece(scene,mesh)
		if scene.find_children("*","MeshInstance3D",true,false).is_empty():
			push_error("Empty "+key)
			quit(1)
			return
		var doc=GLTFDocument.new()
		var state=GLTFState.new()
		var err=doc.append_from_scene(scene,state)
		if err==OK:err=doc.write_to_filesystem(state,"res://exported/"+key+".glb")
		if err!=OK:
			push_error(key+" "+str(err))
			quit(1)
			return
		scene.free()
	print("EXPORTED ",jobs.size())
	quit()

# Ship assembly extracted unchanged from life.gd:start, eliminating map placement.
func build_ship(life,j):
	life.orb.height=1
	life.orb.radial_segments=7
	life.orb.rings=3
	var n=Node3D.new()
	life.add_child(n)
	life.shape(n,Vector3.ZERO,Vector3(1.8,.93,5.4),"713e27",true)
	life.shape(n,Vector3(0,.48,0),Vector3(1.45,.15,4.26),"ad7142")
	for side in [-1,1]:
		life.shape(n,Vector3(.74*side,.56,0),Vector3(.09,.33,4.21),"733524")
		life.shape(n,Vector3(.74*side,.76,0),Vector3(.12,.05,4.22),"d2a04c")
		for k in 6:
			life.shape(n,Vector3(.78*side,.62,k*.72-1.8),Vector3(.09,.41,.07),"522b1a")
		life.shape(n,Vector3(.39*side,1.22,-1.38),Vector3(.94,.12,1.37),"384452").rotation.z=-side*.28
	life.shape(n,Vector3(0,.88,-1.38),Vector3(1.32,.65,1.13),"944023")
	for j2 in 3:
		for side in [-1,1]:
			life.shape(n,Vector3(.67*side,.93,-1.72+j2*.34),Vector3(.04,.27,.22),"ffd589")
	life.shape(n,Vector3(0,2.13,.32),Vector3(.095,3.91,.095),"402821")
	for k in 7:
		var span=2.16-.055*k
		var v=Vector3(.04*k,1.51+k*.318,.4+.23*sin(k*.5))
		life.shape(n,v,Vector3(span,.325,.055),"f4ddab" if j%2==0 else "b45432")
		life.shape(n,v+Vector3.UP*.15,Vector3(span+.09,.04,.08),"603322")
	life.shape(n,Vector3(-.42,3.92,.32),Vector3(.84,.25,.04),"99351c")
	life.shape(n,Vector3(0,.68,2.15),Vector3(1.32,.25,.68),"804126").rotation.x=-.32
	return n
