extends SceneTree

func _initialize():
	call_deferred("run")

func draw(g):
	g.hud.queue_redraw()
	await process_frame
	await process_frame

func click(g,p):
	var e=InputEventMouseButton.new()
	e.position=p
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	g._input(e)
	e.pressed=false
	g._input(e)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("shu")
	var s=g.sim
	var town=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var enemy=s.spawn(town.p,[town.pool.pop_front()],2681,"wei","普通步兵",200)
	s.contact(s.armies[0],town.p,enemy)
	await draw(g)
	assert(s.event.aids.any(func(a):return a.side==1 and a.on))
	var buttons={}
	for btn in g.hud.buttons:buttons[btn[1]]=btn[0]
	var rect=buttons["六角战场"]
	print("hex ",rect," aid ",buttons["集结"])
	if rect.intersects(buttons["集结"]):
		click(g,rect.get_center())
		print("FAIL overlap, opened ",g.layout.mode)
		quit(1)
		return
	click(g,buttons["集结"].get_center())
	await draw(g)
	assert(g.layout.mode=="集结")
	click(g,Vector2(264,655))
	await draw(g)
	assert(not g.layout.mode)
	click(g,rect.get_center())
	assert(g.rts and g.battles.active_mode=="hex")
	var ui=g.rts
	assert(ui.b.spec.groups.any(func(group):return group.side==1 and group.slot>=0))
	ui.command("托管")
	for i in 1200:
		ui.advance(1.,Vector2.ZERO)
		if ui.b.winner>=0:break
	ui.command("完成")
	await draw(g)
	assert(s.event.kind=="战报" and not g.rts)
	print("PASS aid502 enemy reinforcements, return, center click, report")
	quit()
