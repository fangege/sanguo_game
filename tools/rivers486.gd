extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wu","228")
	g.selected=[]
	var s=g.sim
	var w=g.world
	var h=g.hud
	var input=load("res://game/controls_test.gd").new()
	var r=s.river
	assert(r.courses.size()==5+s.map.walk.sea_lanes.size() and r.junctions.size()==2)
	for f in s.map.walk.crossings:
		var name=r.name_at(s.point(s.idx(f.water)))
		assert(f.river in name)
	var checked=0
	var visited={}
	for course in r.courses:
		for p in course.line:
			if p in visited:continue
			visited[p]=true
			assert(course.title in r.name_at(p))
			checked+=1
	var points=[[39,26],[34,7],[38,21],[43,36],[57,18],[47,25]]
	var titles=["长江","黄河","汉水","珠江","淮河",r.JUNCTION]
	for title in titles:
		for c in title:assert(h.font.has_char(c.unicode_at(0)))
	for j in points.size():
		var p=s.point(s.idx(points[j]))
		g.focus=p
		g.smooth=p
		for zoom in [32.,74.]:
			g.zoom=zoom
			g.distance=zoom
			g.camera(1.)
			var loc=w.project_map(p)
			g.mouse=g.screen(Vector3(loc.x,-.05,loc.y))
			var dest=g.hit(g.mouse)
			await input.draw(g)
			print(points[j]," ",zoom," ",h.hint," ",g.hover)
			assert(h.hint==titles[j] and h.hint_box.has_area())
			assert(g.hit(g.mouse)==dest and g.labels.is_empty())
	var land=w.project_map(s.point(s.idx([47,26])))
	g.mouse=g.screen(Vector3(land.x,-.05,land.y))
	await input.draw(g)
	assert(h.hint.is_empty())
	g.toggle_map()
	await input.draw(g)
	for j in points.size():
		g.mouse=h.chart(s.point(s.idx(points[j])))
		await input.draw(g)
		print("atlas ",points[j]," ",h.hint)
		assert(h.hint==titles[j])
	g.leave_map()
	g.focus=s.point(s.home())
	g.smooth=g.focus
	await input.draw(g)
	g.mouse=g.city_xy(s.cities[s.home()])
	await input.draw(g)
	assert(h.hint.is_empty() and g.labels.has(10000+s.home()))
	print("PASS rivers486 ",checked," vertices, 18 crossings, 5 river names, junction, atlas and hover priority")
	quit()

