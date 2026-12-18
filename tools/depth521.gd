extends SceneTree
func _initialize():
	call_deferred("run")
func click(ui,p,button):
	var e=InputEventMouseButton.new()
	e.position=ui.point(p)
	e.button_index=button
	e.pressed=true
	ui.input(e,[])
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.panel="选国"
	assert(g.battles.open(g,"hex",1))
	var ui=g.rts
	var checked=0
	for kind in ui.TRIALS:
		ui.command(kind)
		await process_frame
		var stage=ui.scene.stage
		var b=ui.b
		assert(ui.view.own_world_3d and ui.view.get_child_count()==1 and stage.cam.current)
		assert(stage.forts.size()==b.forts.size())
		assert(stage.bodies[15][1].skeleton.get_bone_count()>6)
		for unit in b.units.values():
			if unit.k>=7:continue
			var group=stage.bodies[unit.id]
			assert(group[0].find_children("*","MultiMeshInstance3D",true,false).is_empty())
			assert(group[1].size()==(2 if unit.k==6 else 3 if b.mounted(unit) else 9))
			var dye=Color(stage.DYES[unit.s])
			var match_color=false
			for c in group[1][0][0].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
				if absf(c.r-dye.r)+absf(c.g-dye.g)+absf(c.b-dye.b)<.014:match_color=true
			assert(match_color)
			for member in group[1]:assert(member[0].mesh==group[1][0][0].mesh)
		var snapshot=[b.units.duplicate(true),b.forts.duplicate(),b.turn,b.phase,b.army.count.duplicate()]
		for lens in [1.,1.5,2.65,1.84,2.2]:
			if lens==1.84:ui.command("镜头")
			stage.set_lens(Vector2(525,470),lens/stage.zoom)
			ui.select(15)
			g.hud.queue_redraw()
			await process_frame
			await process_frame
			ui.select(-1)
			for p in b.land:
				if lens>1.:
					for attempt in 3:
						stage.pan((stage.shift-ui.scene.point(p))*lens)
						if ui.REGION.has_point(ui.point(p)):break
				var screen=stage.cam.unproject_position(stage.terrain.place(p))/1.5+ui.REGION.position
				assert(screen.distance_to(ui.point(p))<.03)
				ui.pointer=screen
				if ui.pick()!=p:print(kind," ",lens," at ",p," pixel ",screen," shift ",stage.shift," picked ",ui.pick())
				assert(ui.pick()==p)
				checked+=1
		assert(snapshot==[b.units,b.forts,b.turn,b.phase,b.army.count])
		stage.overview()
		if kind=="野战":
			var hero=b.units[16]
			var source=hero.p
			var squad=b.units[1].p
			var rider=stage.bodies[16][0]
			for destination in [squad,source]:
				var start_pos=rider.position
				ui.select(16)
				click(ui,destination,MOUSE_BUTTON_RIGHT)
				assert(hero.p==destination and ui.scene.joining==(destination==squad))
				ui.advance(0.,Vector2.ZERO)
				assert(rider.position.distance_to(start_pos)<.01)
				ui.advance(ui.scene.duration-.19,Vector2.ZERO)
				g.hud.queue_redraw()
				await process_frame
				var close=rider.position
				ui.advance(.2,Vector2.ZERO)
				if destination==squad:assert(close.distance_to(rider.position)<.01 and rider.scale.x<.7)
				else:assert(rider.scale.x>1.)
			var u=b.units[1]
			click(ui,u.p,MOUSE_BUTTON_WHEEL_UP)
			click(ui,u.p,MOUSE_BUTTON_LEFT)
			var dest=b.at(3,4)
			click(ui,dest,MOUSE_BUTTON_RIGHT)
			assert(u.p==dest and ui.scene.action=="行军")
			assert(ui.scene.duration>.49)
			ui.advance(.14,Vector2.ZERO)
			ui.command("暂停")
			var old=stage.bodies[1][0].position
			ui.advance(.7,Vector2.ZERO)
			assert(old==stage.bodies[1][0].position)
		if kind=="攻城":
			var gun=b.units[6]
			gun.p=b.at(7,4)
			b.forts[b.city]=1
			click(ui,gun.p,MOUSE_BUTTON_LEFT)
			click(ui,b.city,MOUSE_BUTTON_RIGHT)
			assert(b.forts[b.city]==0)
			ui.advance(ui.scene.duration*.23,Vector2.ZERO)
			assert(stage.shots[0].visible and stage.forts[b.city][0].visible)
			ui.advance(ui.scene.duration*.39,Vector2.ZERO)
			assert(stage.debris[0].visible and stage.forts[b.city][2].visible)
			ui.advance(1.,Vector2.ZERO)
			assert(not stage.forts[b.city][0].visible and not stage.shots[0].visible)
			for p in b.forts:
				if p!=b.city:assert(stage.forts[p][0].visible)
	ui.command("退出")
	await process_frame
	assert(not g.rts and g.cam.current)
	print("PASS depth521 camera/pick ",checked," movement pause impact collapse cleanup")
	quit()
