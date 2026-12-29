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
		for spot in [Vector3(-2.27,2.72,5.07),Vector3(4.46,3.32,1.03),Vector3(-2.8,5.,-.41),Vector3(1.74,4.91,.75)]:
			check(geo.summit_at(hill.position+spot+Vector3.UP*10,hill.position+spot-Vector3.UP*.85)==cell,spot)
	print("HENGSHAN checks ",total," failures ",failures)
	quit(int(failures>0))
