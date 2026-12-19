extends SceneTree

func _initialize():
	call_deferred("run")

func frame(g,t):
	g.rts.scene.age=g.rts.scene.duration*t
	g.rts.scene.stage.update_units(g.rts.scene)
	g.hud.queue_redraw()
	await process_frame
	await process_frame

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.panel="选国"
	assert(g.battles.open(g,"hex",3))
	var ui=g.rts
	assert(ui.scene.valley.get_width()==2280 and ui.scene.sprites.get_height()==2112)
	ui.command("网格")
	assert(not ui.grid)
	ui.command("网格")
	for k in range(7):
		ui.command("攻城")
		var b=ui.b
		var u=b.units[k]
		var p=b.at(7,4)
		u.p=p
		var v=b.units[7]
		v.p=b.at(8,4)
		var dest=v.p
		if k==6:
			dest=b.city
			b.forts[dest]=150
		ui.select(u.id)
		var e=InputEventMouseButton.new()
		e.pressed=true
		e.button_index=MOUSE_BUTTON_RIGHT
		e.position=ui.point(dest)
		ui.input(e,[])
		assert(ui.scene.active() and ui.scene.actor==k)
		if k==6:assert(b.forts[dest]==0)
		var view=ui.scene.stage
		var resolved=[b.army.count.duplicate(),b.forts.duplicate(),b.units.duplicate(true)]
		await frame(g,.34)
		var flying=view.shots.filter(func(n):return n.visible)
		assert(flying.size()==(9 if k==3 else 1 if k==6 else 0))
		if k==3:assert(flying[0].position.distance_to(flying[8].position)>1.)
		await frame(g,ui.scene.impact)
		if k in [0,1,2,4,5]:
			var advance=view.bodies[k][0].position.distance_to(view.terrain.place(p))
			assert(advance>2.8 and advance<5.4)
		await frame(g,ui.scene.impact+.09)
		assert(view.shots.all(func(n):return not n.visible))
		if k==6:assert(view.debris.all(func(n):return n.visible))
		await frame(g,1.)
		assert(view.debris.all(func(n):return not n.visible))
		assert(resolved==[b.army.count,b.forts,b.units])
		if k==6:
			b.forts[dest]=9999
			u.done=false
			var intact=ui.scene.snapshot()
			assert(b.attack(u,dest))
			ui.scene.animate(intact)
			await frame(g,.7)
			assert(view.forts[dest][0].visible and view.debris.filter(func(n):return n.visible).size()==7)
	ui.command("野战")
	var saved=ui.scene.snapshot()
	assert(ui.b.move(ui.b.units[4],ui.b.at(4,1)))
	ui.scene.animate(saved)
	assert(ui.scene.route.size()>=3)
	await frame(g,.6)
	ui.command("暂停")
	var old=ui.scene.age
	ui.advance(.3,Vector2.ZERO)
	assert(ui.scene.age==old)
	ui.command("守城")
	ui.command("托管")
	var seen={}
	for i in 1200:
		if ui.b.winner>=0:break
		ui.advance(2.,Vector2.ZERO)
		if ui.scene.active() and not ui.scene.action in seen:
			seen[ui.scene.action]=true
			await frame(g,.23)
			await frame(g,.7)
	assert(ui.b.winner>=0)
	print("PASS visual503 ",seen.keys())
	quit()
