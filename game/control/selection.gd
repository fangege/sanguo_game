extends RefCounted

func location(g, a):
	var q=a.pos
	if g.sim.stationed(a):return q
	if a.port>=0:return g.world.sea_point(a)
	if a.port<0 and a.p in g.sim.cities:
		var others=g.sim.armies.values().filter(func(b):return b.p==a.p and not g.sim.stationed(b))
		var index=others.find(a)
		var offset=Vector2(-9 if index%2==0 else 9,5-int(index/2)*5)
		q+=offset*clampf(1.-q.distance_to(g.sim.point(a.p))/13,0,1)
	return q

func unit_xy(g, a):return g.screen(g.world.at(g.location(a))+Vector3.UP*2.4)

func city_xy(g, c):return g.screen(g.world.place(c.p)+Vector3.UP*(6.4 if c.type=="city" else 4.6))

func hit(g, pos):
	var ray=g.cam.project_ray_normal(pos)
	if ray.y>=-.01:return -1
	var origin=g.cam.project_ray_origin(pos)
	# Find the first visible surface. Iterating from the ocean plane skips
	# mountains at a shallow pitch and can select a tile behind a ridge.
	var start=maxf(0.,(origin.y-g.world.max_elevation-1.)/-ray.y)
	var stop=(origin.y+2.)/-ray.y
	var stride=maxf(2.,(stop-start)/160.)
	var end=start
	while end<stop:
		var q=origin+ray*end
		if q.y<=g.world.surface(g.world.logical_map(Vector2(q.x,q.z))):break
		start=end
		end=minf(end+stride,stop)
	for j in 9:
		var mid=(start+end)*.5
		var q=origin+ray*mid
		if q.y>g.world.surface(g.world.logical_map(Vector2(q.x,q.z))):start=mid
		else:end=mid
	var p=origin+ray*end
	var summit=g.world.geography.summit_at(origin,p)
	if summit>=0:return summit
	var v=g.world.logical_map(Vector2(p.x,p.z))
	var n=g.sim.nearest(v)
	return n if g.sim.point(n).distance_to(v)<12 else -1

func pick(g, pos,hover_only=false):
	for idx in g.labels.keys():
		if not g.labels[idx].has_point(pos):continue
		if idx>=10000 and g.sim.sight.seen(idx%10000):return idx
		if idx in g.sim.armies and g.sim.sight.army(g.sim,g.sim.armies[idx]):return idx
	var best=clampf(1000/g.distance,15,62)
	var id=-1
	for a in g.sim.armies.values():
		if g.sim.stationed(a) or not g.sim.sight.army(g.sim,a):continue
		var feet=g.screen(g.world.at(g.location(a)))
		var top=g.unit_xy(a)
		if top.x<0 or feet.x<0:continue
		var d=Geometry2D.get_closest_point_to_segment(pos,feet,top).distance_to(pos)
		if d<best:
			id=a.id
			best=d
	if id>=0:return id
	if not g.hidden:
		# Hit the pavilion, planks or boat, without a permanent marker.
		best=INF
		for p in g.hud.dock_hits:
			if not g.sim.sight.seen(p):continue
			var dock=g.world.landings[p]
			var head=g.world.dock_point(p)
			var top=g.screen(head)
			var base=g.screen(head-Vector3.UP*2.55)
			if top.x<0 or base.x<0:continue
			var along=Vector3(dock.axis.x,0,dock.axis.y)
			var foot=head-Vector3.UP*2.55
			var start=g.screen(foot-along*(dock.span-(5. if p in g.sim.cities else 1.5))+Vector3.UP*g.world.place(p).y)
			var boat=g.screen(foot+along*1.7)
			var d=Geometry2D.get_closest_point_to_segment(pos,top,base).distance_to(pos)
			if boat.x>=0:d=minf(d,pos.distance_to(boat))
			if start.x>=0:d=minf(d,Geometry2D.get_closest_point_to_segment(pos,start,base).distance_to(pos)*1.65)
			if d<best and d<clampf(1180./g.distance,6.,54.):
				best=d
				id=30000+p
		if id>=0:return id
	# Roofs can project outside the ground tile at shallow camera angles.
	var radius=clampf(2200./g.distance,9.,112.)
	for c in g.sim.cities.values():
		if not g.sim.sight.seen(c.p):continue
		var top=g.city_xy(c)
		var foot=g.screen(g.world.place(c.p))
		if foot.x<0 or top.x<0:continue
		var models=g.world.local_lod.get(c.id)
		if models and is_instance_valid(models[0]) and models[1].mesh.has_meta("pick_bounds"):
			var local=models[1].global_transform.affine_inverse()
			var origin=local*g.cam.project_ray_origin(pos)
			var direction=local.basis*g.cam.project_ray_normal(pos)
			for box in models[1].mesh.get_meta("pick_bounds"):
				if box.intersects_ray(origin,direction)!=null:return 10000+c.p
		if g.styles.current=="scroll":
			# Pick the actual oriented footprint up to the eaves, plus the
			# central keep. Open sky beside the roof remains clickable.
			var pair=g.world.local_lod.get(c.id)
			if pair and is_instance_valid(pair[0]):
				var local=pair[0].global_transform.affine_inverse()
				var body=pair[1 if pair[1].visible else 2].mesh.get_aabb()
				body.position.y=0.
				body.size.y=minf(body.size.y,2.8)
				if body.intersects_ray(local*g.cam.project_ray_origin(pos),local.basis*g.cam.project_ray_normal(pos))!=null:
					return 10000+c.p
		var d=Geometry2D.get_closest_point_to_segment(pos,foot,top).distance_to(pos)
		if d<radius:
			id=10000+c.p
			radius=d
	if id>=0:return id
	var cell=g.hit(pos)
	if not g.sim.sight.seen(cell):return -1
	if not hover_only and cell in g.sim.cities:return 10000+cell
	if cell in g.sim.state.buildings:return 20000+cell
	return -1

func choose(g, pos,shift=false,twice=false):
	g.hud.menu.city=-1
	var id=g.pick(pos)
	if id>=30000:
		g.selected_build=id-30000
		g.panel="渡口"
	elif id>=20000:
		g.selected_build=id-20000
		g.panel="设施"
	elif id>=10000:g.open_city(id-10000)
	elif id>=0:
		var a=g.sim.armies[id]
		if a.side!=g.sim.player:
			g.office=id
			g.page=0
			g.panel="军情"
			return
		g.wash.muted=[]
		if not shift:g.selected=[]
		if id in g.selected and shift:g.selected.erase(id)
		elif id not in g.selected:g.selected.append(id)
		g.follow=twice
		if twice:
			g.leave_map()
			g.focus=g.location(a)
			g.follow=true
	elif not shift:g.selected=[]
