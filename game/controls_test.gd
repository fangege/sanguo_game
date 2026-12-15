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
func run(g):
	var s=g.sim
	s.reset()
	g.camera(1)
	g.world.update(0,g.cam.position)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	print("Controls ",g.labels.keys(),g.hud.buttons.size())
	assert(g.labels.has(1000+s.home()))
	click(g,g.labels[1000+s.home()].get_center())
	assert(g.panel=="城池")
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	click(g,Vector2(813,526))
	assert(s.cities[s.home()].guard==2300)
	click(g,Vector2(1026,591))
	assert(g.panel=="出征")
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	click(g,Vector2(349,286))
	click(g,Vector2(469,286))
	assert(g.draft.size()==2)
	click(g,Vector2(985,598))
	assert(g.selected==[4] and s.armies[4].names.size()==2)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	click(g,g.labels[0].get_center())
	assert(g.selected==[0])
	click(g,g.labels[1].get_center(),MOUSE_BUTTON_LEFT,true)
	assert(g.selected.size()==2)
	g.drag=Vector2(410,290)
	var release=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT
	release.position=Vector2(1320,650)
	g._input(release)
	assert(0 in g.selected and 1 in g.selected)
	key(g,KEY_SPACE)
	assert(g.pause)
	key(g,KEY_4)
	assert(not g.pause and g.speed==4)
	click(g,g.labels[0].get_center())
	click(g,g.labels[2].get_center(),MOUSE_BUTTON_RIGHT)
	s.run(.03)
	assert(s.event.kind=="提示")
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	click(g,Vector2(980,593))
	assert(s.event.kind=="提示")
	click(g,Vector2(372,593))
	assert(s.armies[0].retreat)
	print("PASS controls city, recruit, deploy, select, box, speed, contact, disabled manual, retreat")
