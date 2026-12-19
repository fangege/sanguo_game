extends SceneTree
const Insignia=preload("res://game/shared/insignia.gd")
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var w=g.world
	var s=g.sim
	var previous=Insignia.economy
	var stock=s.economy.funds.duplicate()
	var day=s.state.day
	for theme in ["classic","hero"]:
		for still in [false,true]:
			Insignia.economy=still
			g.styles.apply(theme,false)
			w.refresh_display()
			assert(w.light_mode==still)
			g.distance=55.
			var visited={}
			var features={}
			var animals={}
			var points=[]
			for i in s.cities:points.append(s.point(i))
			points.sort_custom(func(a,b):return w.chunk(a)<w.chunk(b))
			for key in w.shoals:points.append(w.logical_map(w.shoals[key][0][0]))
			for pos in points:
				g.smooth=pos
				w.stream()
				var group=w.active[w.chunk(pos)]
				for n in group.get_children():
					if n.get_script()==w.Shoal:
						assert(n.is_processing()!=still)
						assert(w.Shoal.clear_water(w,Vector2(n.position.x,n.position.z)))
						var body=n.swimmers[0][0]
						var start=body.position
						if not still:n._process(.34)
						assert(body.position.is_finite())
						if not still:
							n.swim(1.,false)
							assert(start.distance_to(body.position)>.05)
						else:assert(n.sprays.is_empty() and body.position==start)
						animals[n.position]=n.whale
					if str(n.name).begins_with("Produce_"):
						var kind=str(n.name).split("_")[1]
						features[n.name]=kind
						assert((n.material_override!=null)==(not still and kind in ["horses","wheat","rice"]))
						if kind=="horses":
							var tags=n.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
							assert(tags.has(Vector2(0,0)) and Array(tags).any(func(v):return v.y<0.) and Array(tags).any(func(v):return v.y>0.))
				var i=s.nearest(pos)
				if not i in s.cities:continue
				var c=s.cities[i]
				var pair=w.local_lod[c.id]
				var near=pair[1].mesh
				var far=pair[2].mesh
				assert(near.surface_get_array_len(0)>far.surface_get_array_len(0))
				assert(near.surface_get_material(0).shader.resource_path.ends_with("keep.gdshader"))
				assert(near.get_aabb().size.is_finite() and near.get_aabb().size.y>4.)
				visited[i]=true
			print(theme," static=",still," sites=",visited.size()," plots=",features.size()," sea=",animals.size()," whales=",animals.values().count(true))
			assert(visited.size()==77 and features.size()==51 and animals.values().has(true) and animals.values().has(false))
			assert(stock==s.economy.funds and day==s.state.day)
	Insignia.economy=previous
	print("PASS han532")
	quit()
