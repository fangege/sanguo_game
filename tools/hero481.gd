extends SceneTree
const Colors=preload("res://game/shared/insignia.gd")
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("shu","228")
	g.follow=false
	var w=g.world
	var day=g.sim.state.day
	var initial=g.sim.armies[0].pos
	for simple in [false,true]:
		Colors.economy=simple
		g.styles.apply("hero",false)
		for city in ["jl","jy","cd","n20"]:
			g.focus=g.sim.point(g.sim.by_id[city])
			g.smooth=g.focus
			for zoom in [24.,54.,160.]:
				g.distance=zoom
				g.zoom=zoom
				g.camera(1.)
				w.update(0,g.cam.position)
				var detail=0
				for zone in w.active.values():
					for mesh in zone.get_children():
						if not mesh is MultiMeshInstance3D:continue
						if mesh.multimesh.mesh in [w.crowns.get("scree"),w.crowns.get("tuft")]:
							assert(not zone.get_meta("far") and mesh.visibility_range_end==112.)
							detail+=mesh.multimesh.instance_count
				assert((detail==0)==simple)
				assert(g.sim.state.day==day and g.sim.armies[0].pos==initial)
				print(city," ",zoom," simple=",simple," detail=",detail)
	Colors.economy=false
	g.styles.apply("classic",false)
	w.update(0,g.cam.position)
	assert(w.ground_paint==w.classic_ground and not w.crowns.has("tuft"))
	print("PASS hero481 four regions, three zooms, two quality settings")
	quit()
