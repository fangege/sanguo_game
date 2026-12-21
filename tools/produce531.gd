extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	assert(g.styles.themes.keys()==["classic","hero"])
	var w=g.world
	var s=g.sim
	for year in ["190","196","228"]:
		g.begin(s.eras.campaigns[year].starts.keys()[0],year)
		var gold=s.economy.funds.duplicate()
		var day=s.state.day
		var first={}
		for theme in ["classic","hero"]:
			g.styles.apply(theme,false)
			g.distance=60.
			w.update(.2,g.cam.position)
			var counts={}
			for c in s.cities.values():
				var wanted=w.produce.types(s,c)
				var actual=[]
				for entry in w.produce.plots.get(c.p,[]):
					var p=entry[1]
					var kind=entry[0]
					actual.append(kind)
					counts[kind]=counts.get(kind,0)+1
					assert(w.ground(p)>.05 and s.cells[s.nearest(p)]!="~")
					assert(p.distance_to(s.point(c.p))<40.)
					for id in s.roads:
						var a=s.point(int(id/10000))
						var b=s.point(id%10000)
						assert(Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)>6.2)
				if wanted!=actual:print("Missing ",c.title," ",wanted," ",actual)
				assert(wanted==actual)
			if theme=="classic":first=w.produce.plots.duplicate(true)
			else:assert(first==w.produce.plots)
			for kind in ["wood","horses","iron","rice","wheat","market"]:
				assert(counts.has(kind))
				var mesh=w.produce.make(kind,theme=="hero")
				assert(mesh.get_aabb().size.is_finite() and mesh.get_aabb().size.y>.5)
			print(year," ",theme," ",counts)
			for i in w.produce.plots:
				g.smooth=s.point(i)
				w.stream()
				var group=w.active[w.chunk(g.smooth)]
				for pair in w.produce.plots[i]:
					var item=group.get_node("Produce_%s_%d"%[pair[0],i])
					assert(item and item.mesh and item.position.distance_to(w.at(pair[1]))<.01)
			assert(day==s.state.day and gold==s.economy.funds)
	print("PASS produce531")
	quit()
