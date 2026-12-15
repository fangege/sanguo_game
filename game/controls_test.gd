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
	g.drag=g.unit_xy(s.armies[0]).min(g.unit_xy(s.armies[1]))-Vector2(30,30)
	var release=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT
	release.position=g.unit_xy(s.armies[0]).max(g.unit_xy(s.armies[1]))+Vector2(30,30)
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
	s.reset()
	g.selected=[0]
	g.follow=false
	g.pause=false
	g.panel=""
	var port=s.idx([23,7])
	var east=s.idx([30,7])
	var south=s.idx([28,9])
	assert(s.destinations(port).size()==3)
	assert(s.path(s.home(),east).size()>20)
	for road in s.map.roads:
		for j in range(1,road.size()):
			var u=s.idx(road[j-1])
			var v=s.idx(road[j])
			assert(v in s.links[u] and s.legal(v),str(road[j]))
	for route in s.map.walk.ferries:
		for cell in route.via:assert(s.cells[s.idx(cell)]=="~")
	var id=s.dispatch(s.cities[port],["曹休"],1100,"普通步兵")
	assert(id>=0)
	g.selected=[id]
	key(g,KEY_M)
	g.camera(1)
	g.world.update(0,g.cam.position)
	assert(g.world.active.is_empty())
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	assert(g.labels.has(1000+east))
	click(g,g.labels[1000+east].get_center(),MOUSE_BUTTON_RIGHT)
	assert(g.follow and g.before_map.is_empty() and s.armies[id].voyage.back()==east)
	for j in 30:s.run(.1)
	assert(s.save_game() and s.load_game())
	for j in 100:s.run(.1)
	assert(s.armies[id].p==east and s.armies[id].port==-1)
	assert(s.travel(g.selected,south))
	for j in 100:s.run(.1)
	assert(s.event.get("landing",false))
	s.retreat()
	assert(s.armies[id].voyage.front()==s.idx([29,8]))
	for j in 100:s.run(.1)
	assert(s.armies[id].p==east and s.armies[id].port==-1)
	key(g,KEY_M)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	var capital=s.idx([36,10])
	click(g,g.labels[1000+capital].get_center())
	assert(not g.before_map and g.focus==s.point(capital))
	g.camera(1)
	g.world.update(0,g.cam.position)
	assert(g.world.active.has(g.world.chunk(g.focus)) and not g.world.active.has(g.world.chunk(s.point(s.home()))))
	print("PASS atlas roads, 7 ferries, right click, voyage save, return, capital jump, streaming")
	g.yaw=PI
	key(g,KEY_N)
	assert(is_zero_approx(g.yaw))
	g.yaw=PI
	click(g,Vector2(1387,123))
	assert(is_zero_approx(g.yaw))
	g.yaw=PI
	key(g,KEY_HOME)
	g.camera(2)
	assert(is_zero_approx(g.yaw))
	assert(g.screen(g.world.at(g.focus+Vector2(0,-8))).y<g.screen(g.world.at(g.focus+Vector2(0,8))).y)
	assert(g.screen(g.world.at(g.focus+Vector2(-8,0))).x<g.screen(g.world.at(g.focus+Vector2(8,0))).x)
	key(g,KEY_M)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	for i in s.cells.size():
		assert(s.nearest(g.hud.unchart(g.hud.chart(s.point(i))))==i)
	for i in s.cities:
		assert(g.hud.map_pick(g.labels[1000+i].get_center())==i,s.cities[i].title)
		assert(g.hud.map_pick(g.hud.seals[i])==i)
	var cd=s.idx([5,7])
	assert(g.hud.seals[s.home()].y<g.hud.seals[cd].y)
	assert(g.hud.seals[cd].x<g.hud.seals[capital].x)
	key(g,KEY_G)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	assert(g.hud.national and g.hud.seals.size()==26)
	for i in g.hud.seals:
		assert(g.hud.map_pick(g.labels[1000+i].get_center())==i,s.cities[i].title)
	assert(g.hud.seals[s.home()].y<g.hud.seals[cd].y)
	assert(g.hud.seals[cd].x<g.hud.seals[capital].x)
	click(g,Vector2(100,450))
	assert(g.before_map)
	click(g,g.labels[1000+cd].get_center())
	assert(g.focus==s.point(cd) and not g.before_map and is_zero_approx(g.yaw))
	print("PASS north compass, 966 cells, 33 regional and 26 national labels")
