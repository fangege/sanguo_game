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
	var original=[g.focus,g.zoom,g.yaw,g.pitch]
	g.focus=Vector2(121,37)
	g.zoom=39
	g.yaw=1.2
	g.pitch=.62
	var local=[g.focus,g.zoom,g.yaw,g.pitch]
	var button=Vector2(1365,758)
	click(g,button)
	assert(g.before_map and g.zoom==422 and not g.follow)
	g.camera(1)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	click(g,button)
	assert(g.before_map.is_empty() and [g.focus,g.zoom,g.yaw,g.pitch]==local)
	key(g,KEY_M)
	g.slide(Vector2(6,3))
	key(g,KEY_M)
	assert([g.focus,g.zoom,g.yaw,g.pitch]==local)
	g.follow=true
	g.selected=[0]
	key(g,KEY_M)
	key(g,KEY_ESCAPE)
	assert(g.follow and g.selected==[0] and g.before_map.is_empty())
	g.follow=false
	key(g,KEY_M)
	click(g,Vector2(730,420),MOUSE_BUTTON_WHEEL_UP)
	assert([g.focus,g.zoom,g.yaw,g.pitch]==local)
	key(g,KEY_M)
	click(g,Vector2(110,700))
	assert(g.before_map.is_empty() and g.zoom==39 and g.focus!=local[0])
	g.focus=original[0]
	g.zoom=original[1]
	g.yaw=original[2]
	g.pitch=original[3]
	g.camera(1)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	print("PASS overview button, keyboard, Esc, follow, scroll and minimap")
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
