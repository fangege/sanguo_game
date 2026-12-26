extends SceneTree
var g
var tests
var failures=0
func _initialize():go.call_deferred()
func check(ok,label):
	if not ok:
		failures+=1
		print("FAIL ",label)
func press(key):
	await tests.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			tests.click(g,row[0].get_center())
			return
	print("FAIL missing ",key," in ",g.panel)
	failures+=1
	g.action(key)
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	tests=load("res://game/controls_test.gd").new()
	var s=g.sim
	var f=s.freight
	var h=s.home()
	var target=-1
	var view=g.world.freight_view
	for city in s.cities.values():
		if city.side!=s.player or h==city.p:continue
		var path=f.route(s,s.player,h,city.p)
		var node=h
		while path:
			var step=f.leg(node,path)
			if step[0]>=f.SEA:
				target=city.p
				break
			node=step[0]
			path=path.slice(step[1])
		if target>=0:break
	if target<0:
		print("FAIL no route")
		quit(1)
		return
	s.cities[target].grain=0
	s.cities[h].grain=20000
	s.economy.funds[s.player]=20000
	g.city_id=h
	g.panel="城池"
	await press("物资运输")
	await press("运终")
	await tests.draw(g)
	g.action("运选/"+str(target))
	await press("运货/4/1")
	await press("运发")
	var id=g.freight_panel.current
	var t=f.find(s,id)
	if not t:
		print("FAIL create ",s.note,g.freight_panel.message)
		quit(1)
		return
	await tests.draw(g)
	check(view.fleet[id] is MeshInstance3D and view.fleet[id].mesh.get_surface_count()>0,"wagon")
	await press("运览")
	await press("运看/"+str(id))
	await press("运定位")
	check(not g.panel and g.focus==s.point(t.p),"focus")
	await tests.draw(g)
	g.action("运队/"+str(id))
	await press("运改")
	await press("运返")
	await press("运召回")
	await tests.draw(g)
	check(not f.find(s,id) and not view.fleet.has(id) and s.cities[h].grain==20000,"recall")
	id=f.dispatch(s,s.player,h,target,[0,0,0,0,1000])
	var water=false
	for i in 30:
		f.advance(s)
		await tests.draw(g)
		t=f.find(s,id)
		if not t:break
		if t.node>=f.SEA:
			var boat=view.fleet[id]
			water=boat.get_meta("water") and boat.get_child_count()>0
			check(water,"boat and cargo")
	check(water and not view.fleet.has(id) and s.cities[target].grain==1000,"arrive")
	print("UI ",s.cities[h].title," → ",s.cities[target].title," water=",water," failures=",failures)
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
