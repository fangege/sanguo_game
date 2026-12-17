extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	g.selected=[]
	var s=g.sim
	var t=load("res://game/controls_test.gd").new()
	for id in s.HETAO:
		var c=s.cities[s.by_id[id]]
		for letter in c.title:
			for font in [g.hud.font,g.hud.serif]:assert(font.has_char(letter.unicode_at(0)))
		assert(s.graph.get_id_path(c.p,s.by_id[s.HETAO[id]]).size()>1)
		g.focus=s.point(c.p)
		g.smooth=g.focus
		await t.draw(g)
		g.mouse=g.city_xy(c)
		await t.draw(g)
		assert(g.labels.has(10000+c.p))
		t.click(g,g.mouse)
		assert(g.panel=="城池" and g.city_id==c.p)
		t.key(g,KEY_ESCAPE)
		print(c.title," ",c.gov," ",g.world.ground(s.point(c.p)))
	for year in ["legacy","190","196","228"]:
		s.reset(s.eras.campaigns[year].starts.keys()[0],year)
		var sides=["wei","wei","wei"]
		if year in ["190","196"]:sides=["ma","dong" if year=="190" else "li","shao"]
		for id in ["sf","mj","ls"]:
			var c=s.cities[s.by_id[id]]
			assert(c.side==sides.pop_front() and c.gov!="")
		var path="user://hetao487-test.save"
		assert(s.save_game(path))
		var snap=FileAccess.open(path,FileAccess.READ).get_var()
		for id in s.HETAO:snap.cities.erase(s.by_id[id])
		FileAccess.open(path,FileAccess.WRITE).store_var(snap)
		assert(not s.load_game(path))
		snap.erase("map_sites")
		FileAccess.open(path,FileAccess.WRITE).store_var(snap)
		assert(s.load_game(path) and s.cities.size()==77)
		for id in s.HETAO:
			var c=s.cities[s.by_id[id]]
			assert(c.side==s.cities[s.by_id[s.HETAO[id]]].side and c.gov=="" and c.pool.is_empty())
		assert(s.save_game(path) and s.load_game(path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS hetao487 cities, routes, fonts, clicks, scenarios, migration")
	quit()
