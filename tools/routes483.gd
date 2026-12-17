extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wu","228")
	var s=g.sim
	var w=g.world
	var sites={}
	var error=0.
	var clicked=0
	for c in s.cities.values():
		var p=s.point(c.p)
		sites[c.title]=p
		g.focus=p
		g.smooth=p
		g.camera(1.)
		if g.hit(g.screen(w.place(c.p)))==c.p:clicked+=1
	print("centers ",clicked)
	assert(clicked==74)
	for names in [["寿春","合肥"],["合肥","建业港"],["寿春","建业"],["下邳","建业港"]]:
		var a=sites[names[0]]
		var b=sites[names[1]]
		var ratio=(w.project_map(b).y-w.project_map(a).y)/(b.y-a.y)
		print(names," ",ratio)
		assert(ratio>1.32)
	var curves=0
	for edge in s.roads:
		var a=s.point(int(edge/10000))
		var b=s.point(edge%10000)
		var start=w.project_map(a)
		var end=w.project_map(b)
		var deviation=0.
		for j in 19:
			var p=a.lerp(b,j/18.)
			var q=w.project_map(p)
			error=maxf(error,w.logical_map(q).distance_to(p))
			deviation=maxf(deviation,q.distance_to(Geometry2D.get_closest_point_to_segment(q,start,end)))
		if deviation>.25:curves+=1
	print("curves ",curves,"/",s.roads.size()," error ",error)
	assert(curves>s.roads.size()*.70 and error<.01)
	var min_area=INF
	for j in 351:
		for i in 647:
			var p=Vector2(i-6,j-6)*2.25
			var a=w.project_map(p)
			var b=w.project_map(p+Vector2(2.25,0))
			var c=w.project_map(p+Vector2(0,2.25))
			var d=w.project_map(p+Vector2(2.25,2.25))
			min_area=minf(min_area,minf((b-a).cross(c-a),(c-d).cross(b-d)))
	assert(min_area>0)
	print("PASS routes483 minimum double area ",min_area)
	quit()
