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
		var m=w.showcase(id)
		assert(m!=null)
		var pair=w.local_lod[id]
		print(id," ",m.get_aabb()," ",m.surface_get_array_len(0))
		assert(pair[1].mesh==m and pair[1].visible and not pair[2].visible)
		assert(m.get_aabb().size.y>5 and m.get_aabb().size.x<15)
		var mat=pair[1].get_active_material(0)
		assert(mat is StandardMaterial3D and not mat.vertex_color_use_as_albedo)
		assert(mat.albedo_texture and mat.texture_filter==BaseMaterial3D.TEXTURE_FILTER_NEAREST)
		var paint=mat.albedo_texture.get_image()
		assert(paint.get_size()==Vector2i(32,32))
		var arrays=m.surface_get_arrays(0)
		var uv=arrays[Mesh.ARRAY_TEX_UV]
		var count={}
		assert(uv.size()==arrays[Mesh.ARRAY_VERTEX].size())
		for q in uv:
			var pixel=q*32.
			assert((pixel-pixel.floor()).distance_to(Vector2(.5,.5))<.04)
			var color=paint.get_pixelv(Vector2i(pixel)).to_html(false)
			assert(color!="ffffff" and color!="000000")
			count[color]=count.get(color,0)+1
		var idx=arrays[Mesh.ARRAY_INDEX]
		for k in range(0,idx.size(),3):
			assert(uv[idx[k]]==uv[idx[k+1]] and uv[idx[k]]==uv[idx[k+2]])
		var roof={"n7":"d4791b","n8":"293e55","cd":"167373"}[id]
		var wall={"n7":"807870","n8":"606677","cd":"968d7a"}[id]
		print(id," roof=",roof," wall=",wall," colors=",count.size()," sampled=",uv.size())
		assert(count.size()>=12 and count.get(roof,0)>500 and count.get(wall,0)>100 and count.get("ad3821",0)>100)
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
	print("PASS pass4915 six gates and three Blender cities")
	quit()
