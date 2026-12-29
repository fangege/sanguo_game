extends SceneTree
const Kit=preload("res://game/themes/qingxi_kit.gd")
var checks=0
var failures=0
func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		if failures<=6:push_error(str(msg))

func _initialize():run.call_deferred()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.styles.tests=true
	g.begin("shu","228")
	var w=g.world
	var s=g.sim
	var graph=s.graph.weights.duplicate(true)
	var roads=s.roads.duplicate()
	var water=s.river.water.get_point_ids()
	var heights=w.height.duplicate()
	g.styles.apply("classic",false)
	g.chengdu()
	g.camera(1.)
	w.update(.2,g.cam.position)
	check(Kit.available() and Kit.models.size()==10,"shared kit")
	var peaks=[]
	var max_gap=-100.
	for reduced in [false,true]:
		var totals={}
		var activity=[]
		var belts=[0,0]
		for key in w.zones:
			var group=Node3D.new()
			group.set_meta("far",reduced)
			w.forests(key,group,reduced)
			for item in group.get_children():
				if not str(item.name).begins_with("Qingxi_"):continue
				var kind=int(str(item.name).get_slice("_",1))
				var mm=item.multimesh
				check(item.material_override.get_shader_parameter("campaign"),"map shader")
				check(mm.mesh.get_aabb().size.is_finite(),"bounds")
				if reduced:check(kind not in [6,8,9],"far foliage")
				if kind<3:
					check(mm.mesh.surface_get_array_index_len(0)<Kit.models[kind].surface_get_array_index_len(0),"simplified")
				else:check(mm.mesh==Kit.models[kind],"mesh reuse")
				totals[kind]=totals.get(kind,0)+mm.instance_count
				var base=mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].slice(0,54) if kind<3 else []
				for tx in item.get_meta("placements"):
					var p=w.logical_map(Vector2(tx.origin.x,tx.origin.z))
					var i=s.nearest(p)
					belts[int(p.y>359.999)]+=1
					check(not w.staging_area(p),["clearance",p])
					if kind<3:
						check(s.cells[i]=="m" and not s.legal(i) and i not in s.barriers,["peak",i])
						check(p.distance_to(s.point(i))<.01 and tx.origin.y<w.ground(p),["foundation",i])
						# The baked rock skirt starts with a 54-vertex closed ring.
						for v in base:
							var foot=tx*v
							var q=w.logical_map(Vector2(foot.x,foot.z))
							max_gap=maxf(max_gap,foot.y-w.ground(q))
						activity.append(i)
					else:
						check(w.ground(p)>.039 and s.terrain_at(i)!=3,["tree placement",p])
			group.free()
		if not reduced:peaks=activity
		check(peaks==activity and peaks.size()>25,"stable summits")
		check(totals.size()>=7,"variety")
		check(belts[0]>500 and belts[1]>500,"northern and southern placement")
		print("NORTH SOUTH ",belts)
		print("REDUCED ",reduced," ",totals)
	print("SKIRT maximum separation ",max_gap)
	check(max_gap<=0.,"cliff foot above terrain")
	for id in 3:
		print("PEAK ",id," ",Kit.models[id].surface_get_array_index_len(0)/3," -> ",w.renderer.south.mesh(16+id,false).surface_get_array_index_len(0)/3," -> ",w.renderer.south.mesh(16+id,true).surface_get_array_index_len(0)/3)
	for style in ["hero","scroll","classic"]:
		g.styles.apply(style,false)
		w.update(.1,g.cam.position)
		var present=false
		for group in w.active.values():
			for item in group.get_children():
				if str(item.name).begins_with("Qingxi_"):present=true
		check(present==(style=="classic"),style)
		check(heights==w.height and graph==s.graph.weights and roads==s.roads and water==s.river.water.get_point_ids(),"unchanged routes")
	print("SOUTH5250 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
