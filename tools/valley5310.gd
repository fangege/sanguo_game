extends SceneTree
# Headless release test. No editor-only assertions.
var checks=0
var failures=0
func expect(value,label):
	checks+=1
	if not value:
		failures+=1
		if failures<=12:print("FAIL ",label)

func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.tests=true
	g.styles.tests=true
	g.set_process(false)
	seed(5310)
	g.begin("shu","228")
	var s=g.sim
	var w=g.world
	var heights=w.height.duplicate()
	var graph=s.graph.weights.duplicate(true)
	var roads=s.roads.duplicate()
	var shipping=s.river.water.get_point_ids()
	var brush={}
	var all_tiers={}
	var silhouettes={}
	var towns=[]
	g.hud.s=s
	g.hud.menu.reset()
	g.selected=[]
	for c in s.cities.values():
		g.focus=s.point(c.p)
		g.zoom=96
		g.camera(2.)
		w.update(.05,g.cam.position)
		var pair=w.local_lod[c.id]
		expect(pair[2].visible and not pair[1].visible,c.title+" far LOD")
		expect(pair[0].has_node("Standard"),c.title+" banner")
		expect(is_equal_approx(sin(pair[0].rotation.y),sin(w.facing(c))),c.title+" approach")
		if c.type!="city":
			expect(not pair[1].mesh.has_meta("climate"),"gate/port preserved")
			continue
		if c.level==2:towns.append(c.title)
		var key=pair[1].mesh.get_meta("climate")
		brush[key]=brush.get(key,0)+1
		all_tiers[c.level]=true
		silhouettes[c.p]=pair[1].mesh.get_aabb().size
		expect(pair[2].mesh.get_meta("climate")==key,c.title+" region")
		expect(pair[0].get_node("Standard").position.is_equal_approx(pair[1].mesh.get_meta("mast")),c.title+" flag height")
		for node in [pair[1],pair[2]]:
			var mesh=node.mesh
			expect(mesh.get_aabb().size.is_finite() and mesh.get_aabb().size.x<20.,c.title+" bounds")
			expect(mesh.surface_get_array_index_len(0)>0 and mesh.get_meta("pick_bounds").size()==(3 if c.level==2 or c.level>=4 else 2),c.title+" roof")
			var boxes=mesh.get_meta("pick_bounds")
			expect(boxes[1].has_point(mesh.get_meta("mast")),c.title+" hall")
			expect(is_equal_approx(mesh.get_meta("curtain_depth"),[0.,1.7712,1.48,1.74,1.98][c.level-1]),c.title+" rampart")
			expect((mesh.resource_name=="jade_earth_5312")==(c.level==2),c.title+" earth town assignment")
			if c.level==2:
				expect(mesh.get_surface_count()==6 and boxes[2].has_point(Vector3(0,4.2,4.03)),c.title+" thatched gate")
				expect(mesh.get_aabb().size.x<10.5 and mesh.get_aabb().position.y<-.7,c.title+" town foundation")
			if c.level>=4:
				expect(boxes[2].end.z>boxes[0].end.z+3. and boxes[2].size.x<boxes[0].size.x,c.title+" projecting barbican")
				expect(absf(boxes[2].end.z-mesh.get_aabb().end.z)<.18,c.title+" outer eaves")
		expect(pair[1].mesh.get_meta("mast")==pair[2].mesh.get_meta("mast"),c.title+" flag LOD")
		for distance in [96.,46.]:
			g.zoom=distance
			g.camera(2.)
			w.update(.05,g.cam.position)
			expect(pair[1].visible==(distance<72.),c.title+" LOD")
			if c.level==2:
				for spot in [Vector3(0,4.1,4.03),Vector3(0,1.,4.45),Vector3(0,2.48,-1.96)]:
					var hit=g.pick(g.screen(pair[1].global_transform*spot),true)
					expect(hit==10000+c.p or (hit in s.armies and s.armies[hit].p==c.p),[c.title,distance,spot,hit])
			var target=g.pick(g.city_xy(c))
			expect(target==10000+c.p or (target in s.armies and s.armies[target].p==c.p),[c.title,distance,target])
	print("EARTH ",towns.size()," ",towns)
	expect(towns.size()==18 and "长沙" in towns and "天水" in towns,"tier 2 coverage")
	print("REGIONS ",brush," TIERS ",all_tiers.keys()," CITIES ",silhouettes.size())
	expect(silhouettes.size()==61 and all_tiers.size()==5 and brush.size()>=7,"coverage")
	var peaks=[]
	for lite in [false,true]:
		var summit={}
		var foliage=0
		for key in w.zones:
			var group=Node3D.new()
			w.forests(key,group,lite)
			for node in group.get_children():
				if not node.has_meta("placements"):continue
				var name_key=str(node.name)
				if lite:expect(name_key not in ["Jade_7","Jade_8","Jade_9","Qingxi_6","Qingxi_8","Qingxi_9"],"reduced foliage")
				if not name_key in ["Jade_13","Jade_14","Jade_15","Qingxi_0","Qingxi_1","Qingxi_2"]:
					foliage+=node.multimesh.instance_count
					continue
				for tx in node.get_meta("placements"):
					var q=w.logical_map(Vector2(tx.origin.x,tx.origin.z))
					var i=s.nearest(q)
					expect(s.cells[i]=="m" and not s.legal(i) and i not in s.barriers,"summit on blocked mountain")
					expect(not w.staging_area(q) and not summit.has(i),["unique clear summit",q])
					expect(q.distance_to(s.point(i))<.01 and tx.origin.y<w.ground(q),"grounded spur")
					summit[i]=name_key
			group.free()
		print("LOW ",lite," SUMMITS ",summit.size()," OTHER INSTANCES ",foliage)
		peaks.append(summit)
	expect(peaks[0]==peaks[1] and peaks[0].size()>200,"stable summits")
	var keep=g.focus
	var day=s.state.day
	for style in ["hero","scroll","classic"]:
		g.styles.apply(style,false)
		g.camera(2.)
		w.update(.05,g.cam.position)
		expect(w.geography.material.get_shader_parameter("jade_valley")==(style=="classic"),"summit theme")
		expect(s.state.day==day and g.focus==keep,"campaign preserved")
		expect(w.height==heights and s.graph.weights==graph and s.roads==roads and shipping==s.river.water.get_point_ids(),"roads, water, height")
	print("VALLEY checks=",checks," failed=",failures)
	quit(int(failures>0))
