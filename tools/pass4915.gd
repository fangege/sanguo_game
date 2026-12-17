extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wu","228")
	var w=g.world
	var s=g.sim
	g.styles.apply("hero",false)
	for id in ["n7","n8","cd"]:
		var p=s.by_id[id]
		g.smooth=s.point(p)
		w.update(0.,w.place(p)+Vector3.UP*30)
		var pair=w.local_lod[id]
		assert(pair[1].visible and pair[1].mesh.surface_get_material(0) is ShaderMaterial)
		w.update(0.,w.place(p)+Vector3.UP*98)
		assert(not pair[1].visible and pair[2].visible)
	for year in s.eras.YEARS:
		s.reset(s.eras.campaigns[year].starts.keys()[0],year)
		s.armies.clear()
		for c in s.cities.values():c.side=s.player
		for post in s.state.fords.values():post.side=s.player
		for id in ["tg","hl","sg","yg","jm","ng"]:
			var p=s.by_id[id]
			var c=s.cities[p]
			var axis=Vector3.BACK.rotated(Vector3.UP,w.facing(c))
			var a=[]
			var b=[]
			for n in s.links[p]:
				if not s.legal(n):continue
				var dot=(w.place(n)-w.place(p)).normalized().dot(axis)
				assert(absf(dot)>.66)
				if dot>0:a.append(n)
				else:b.append(n)
			assert(a and b)
			for i in a:
				for j in b:
					for pair in [[i,j],[j,i]]:
						var open=s.path(pair[0],pair[1])
						assert(open==[p,pair[1]])
						c.side=s.eras.campaigns[year].starts.keys()[1]
						var path=s.path(pair[0],pair[1])
						print(year," ",id," ",pair," detour=",path.size())
						assert(not path or (p not in path and path.size()>=8))
						c.side=s.player
	print("PASS pass4915 six gates and three themed cities")
	quit()
