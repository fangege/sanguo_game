extends RefCounted
func click(g,pos,button=MOUSE_BUTTON_LEFT,shift=false,ctrl=false):
	var ev=InputEventMouseButton.new()
	ev.button_index=button
	ev.position=pos
	ev.shift_pressed=shift
	ev.ctrl_pressed=ctrl
	ev.pressed=true
	g._input(ev)
	ev.pressed=false
	g._input(ev)
func key(g,k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)
func draw(g):
	g.camera(1.)
	g.world.update(0,g.cam.position)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
func run(g):
	var s=g.sim
	var index=0
	for side in ["wei","shu","wu"]:
		await draw(g)
		assert(g.panel=="选国")
		click(g,Vector2(330+381*index,574))
		index+=1
		assert(s.player==side and g.panel=="" and s.armies[0].side==side)
		await draw(g)
		assert(g.labels.has(10000+s.home()))
		for z in [25,90]:
			g.distance=z
			g.zoom=z
			await draw(g)
			var nodes=g.world.landmarks[s.cfg.starts[side].capital]
			assert(nodes[1].visible==(z==25) and nodes[2].visible==(z==90))
		key(g,KEY_B)
		assert(g.panel=="内政")
		key(g,KEY_ESCAPE)
		key(g,KEY_M)
		await draw(g)
		assert(g.before_map and not g.hud.national)
		for view in 2:
			if view:
				key(g,KEY_G)
				await draw(g)
				assert(g.hud.national and g.hud.domains.size()==74)
			for c in s.cities.values():
				assert(g.hud.map_pick(g.labels[10000+c.p].get_center())==c.p,c.title)
		click(g,g.labels[10000+s.home()].get_center())
		assert(not g.before_map and g.focus==s.point(s.home()))
		key(g,KEY_M)
		await draw(g)
		click(g,Vector2(1365,770))
		assert(not g.before_map)
		key(g,KEY_T)
		assert(g.panel=="战局")
		await draw(g)
		click(g,Vector2(630,600))
		await draw(g)
		var dest=s.nearest(g.focus)
		assert(g.panel=="" and s.hostile(dest))
		click(g,g.labels[10000+dest].get_center(),MOUSE_BUTTON_RIGHT)
		assert(s.armies[0].path.back()==dest and g.follow)
		key(g,KEY_M)
		await draw(g)
		click(g,g.labels[10000+dest].get_center(),MOUSE_BUTTON_RIGHT)
		assert(not g.before_map and s.armies[0].path.back()==dest)
		key(g,KEY_S)
		var base=s.cities[s.home()]
		var total=base.guard+s.armies[0].men
		g.action("补给")
		assert(s.armies[0].men>6800 and base.guard+s.armies[0].men==total)
		key(g,KEY_F5)
		g.action("重新出征")
		key(g,KEY_F9)
		assert(s.player==side and g.selected==[0] and g.panel=="")
		g.action("重新出征")
	print("PASS controls three starts, LOD, 74 labels both maps, exit, save/load")
	if FileAccess.file_exists("res://build/cities/models.json"):
		g.world.external_catalog(ProjectSettings.globalize_path("res://build/cities"))
		for side in s.cfg.starts:
			g.begin(side)
			await draw(g)
			var id=s.cfg.starts[side].capital
			assert(not g.world.catalog[id].model.begins_with("res://"))
			for model in g.world.landmarks[id].slice(1):
				var inst=model as MeshInstance3D
				if not inst:inst=model.find_child("*",true,false) as MeshInstance3D
				assert(inst and inst.mesh and inst.mesh.get_surface_count()>=10)
		print("PASS external all capitals")
