extends SceneTree
var total=0
var failures=0
func check(ok,label):
	total+=1
	if not ok:
		print("FAIL ",label)
		failures+=1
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
	g.hud.s=s
	g.hud.menu.reset()
	g.selected=[]
	g.follow=false
	g.hidden=true
	g.hud.visible=false
	var geo=w.geography
	check(geo.summit_hits.size()==5,"Five summits")
	for cell in s.summits:
		var name_key=s.summits[cell]
		var hill=geo.summit_hits[cell][0]
		var bounds=hill.mesh.get_aabb()
		var special=name_key=="南岳·衡山"
		check((hill.mesh.resource_name=="hengshan_5313")==special,name_key)
		check(hill.position.is_equal_approx(w.at(s.point(cell))),"ground origin")
		check(not s.legal(cell),name_key+" blocked")
		check(geo.reserve(s.point(cell)),name_key+" reserved")
		check(hill.get_child_count()==(4 if special else 0),"mist count")
		check(is_equal_approx(geo.anchors[name_key].y,hill.position.y+bounds.end.y*hill.scale.y),"height anchor")
		if not special:
			var a=geo.PEAK_SHAPES[name_key]
			var old=load("res://game/themes/scroll/peaks.gd").new().build(a[2],false,true)
			check(hill.scale.is_equal_approx(Vector3(a[0],a[1],a[0]*.91)),name_key+" scale")
			check(old.surface_get_arrays(0)==hill.mesh.surface_get_arrays(0),name_key+" unchanged")
			continue
		var arr=hill.mesh.surface_get_arrays(0)
		var max_r=0.
		var finite=true
		for p in arr[Mesh.ARRAY_VERTEX]:
			finite=finite and p.is_finite()
			max_r=maxf(max_r,Vector2(p.x,p.z).length())
		print("HENGSHAN max radius ",max_r," triangles ",arr[Mesh.ARRAY_INDEX].size()/3," vertices ",arr[Mesh.ARRAY_VERTEX].size())
		check(finite and max_r<9.0,"inside blocked cell")
		check(bounds.end.y>11. and bounds.end.y<12. and bounds.position.y<-.9,"summit dimensions")
		check(arr[Mesh.ARRAY_INDEX].size()/3<90000,"triangle budget")
		# Check for old masonry/furniture on the slope, excluding foliage and
		# the shrine foundations. Verify the dirt surface at each bend.
		var gate_vertices=0
		var paving_vertices=0
		var falls_vertices=0
		for i in arr[Mesh.ARRAY_VERTEX].size():
			var pt=arr[Mesh.ARRAY_VERTEX][i]
			var color=arr[Mesh.ARRAY_COLOR][i]
			if color.a>.7:falls_vertices+=1
			if color.a>.3:continue
			# The pine at the west side reaches x=-3.366. Check all
			# geometry in the entrance and pale stone along both sides.
			if pt.z>4.76 and pt.x> -3.83 and pt.x<-.63 and pt.y>1.2:
				if pt.x> -3.36 or color.r>.34:gate_vertices+=1
			if pt.z>1.64 and pt.x> -3.1 and pt.x<3.4 and color.r>.62 and color.g>.59 and color.b>.47:paving_vertices+=1
		check(gate_vertices==0,["arch removed",gate_vertices])
		check(paving_vertices==0,["no dressed stone on path",paving_vertices])
		check(falls_vertices==1104,["water retained",falls_vertices])
		for path_pt in [Vector3(-2.14,.78,6.35),Vector3(-1.71,1.01,5.78),Vector3(.15,1.19,5.49),Vector3(1.31,1.35,5.02),Vector3(2.33,1.62,4.86),Vector3(2.89,1.91,4.14),Vector3(2.5,2.33,3.43),Vector3(1.41,2.73,2.96),Vector3(.22,3.18,2.64),Vector3(-.44,3.46,2.32),Vector3(-1.71,3.88,1.97),Vector3(-2.47,4.19,1.55),Vector3(-2.76,4.55,.92),Vector3(.39,3.42,2.07),Vector3(.84,3.67,1.73)]:
			var hit=geo.summit_hits[cell][1].intersect_segment(path_pt+Vector3.UP*.17,path_pt-Vector3.UP*.17)
			check(hit!=null,["trail surface",path_pt])
		g.focus=s.point(cell)
		for yaw in [0.,.71,2.7,4.4]:
			for distance in [29.,64.,108.]:
				g.zoom=distance
				g.yaw=yaw
				g.pitch=.74
				g.camera(2.)
				w.update(.1,g.cam.position)
				for spot in [Vector3(.35,10.41,-2.32),Vector3(0,4.23,0)]:
					var origin=g.cam.position
					var target=hill.global_transform*spot
					check(geo.summit_at(origin,origin+2.*(target-origin))==cell,["ray",distance,yaw,spot])
					check(g.hit(g.screen(target))==cell,["hit",distance,yaw,spot])
		for spot in [Vector3(4.46,3.32,1.03),Vector3(-2.8,5.,-.41),Vector3(1.74,4.91,.75)]:
			check(geo.summit_at(hill.position+spot+Vector3.UP*10,hill.position+spot-Vector3.UP*.85)==cell,spot)
	print("HENGSHAN checks ",total," failures ",failures)
	quit(int(failures>0))
