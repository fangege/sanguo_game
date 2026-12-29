extends SceneTree
const Insignia=preload("res://game/shared/insignia.gd")
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var w=g.world
	var s=g.sim
	var day=s.state.day
	var funds=s.economy.funds.duplicate()
	g.styles.apply("classic",false)
	assert(w.renderer.detailed and w.renderer.use_catalog)
	assert(w.river_paint.get_shader_parameter("jade"))
	for tex in ["details","roads","tiles","districts"]:
		print(tex," ",w.ground_paint.get_shader_parameter(tex).get_size())
	var seen={}
	var checked={}
	var placed=0
	for id in ["n7","jl","n20","jy","n13"]:
		if not id in s.by_id:continue
		g.focus=s.point(s.by_id[id])
		g.smooth=g.focus
		for distance in [55.,245.]:
			g.zoom=distance
			g.distance=distance
			g.camera(1.)
			w.update(.2,g.cam.position)
			var n=0
			for zone in w.active.values():
				for item in zone.get_children():
					if str(item.name).begins_with("Jade_") or str(item.name).begins_with("Qingxi_"):
						var mm=item.multimesh
						assert(mm.mesh.get_aabb().size.y>0.01 and mm.mesh.get_aabb().size.is_finite())
						n+=mm.instance_count
						seen[item.name]=true
						if item.has_meta("placements"):
							for t in item.get_meta("placements"):
								if checked.has(t.origin):continue
								checked[t.origin]=true
								var pos=w.logical_map(Vector2(t.origin.x,t.origin.z))
								assert(not w.staging_area(pos))
								if str(item.name) in ["Jade_6","Jade_13","Jade_14","Jade_15","Qingxi_0","Qingxi_1","Qingxi_2"]:continue
								assert(w.ground(pos)>.039)
								placed+=1
			print(id," ",distance," instances ",n)
			assert(n>0)
	assert(seen.size()>=13 and "Qingxi_3" in seen and "Jade_13" in seen)
	print("staging checks ",checked.size()," ground checks ",placed)
	var before=Insignia.economy
	Insignia.economy=true
	w.refresh_display()
	w.update(.2,g.cam.position)
	assert(w.light_mode and w.river_paint.get_shader_parameter("simple"))
	for zone in w.active.values():
		for item in zone.get_children():
			assert(str(item.name) not in ["Jade_7","Jade_8","Jade_9","Qingxi_6","Qingxi_8","Qingxi_9"])
	Insignia.economy=before
	w.refresh_display()
	g.styles.apply("hero",false)
	assert(not w.river_paint.get_shader_parameter("jade"))
	assert(w.ground_paint.get_shader_parameter("atlas")!=null)
	g.styles.apply("classic",false)
	assert(w.ground_paint.get_shader_parameter("districts").get_width()==3888)
	assert(s.state.day==day and s.economy.funds==funds)
	print("PASS Jade ",seen.keys())
	quit()
