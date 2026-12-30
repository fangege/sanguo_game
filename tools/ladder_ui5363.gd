extends SceneTree
var g
var controls
var ui
var errors=0
func _initialize():go.call_deferred()
func check(ok,label):
	if not ok:
		errors+=1
		print("FAIL ",label)
func click(at,button):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=true
	e.position=at
	ui.input(e,g.hud.buttons)
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	controls=load("res://game/controls_test.gd").new()
	g.panel="选国"
	check(g.battles.open(g,"hex",3),"open")
	ui=g.rts
	var b=ui.b
	var l=b.ladder
	await controls.draw(g)
	check(ui.scene.stage.ladder_model.visible,"model")
	click(ui.LADDER_BUTTON.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.selected==ui.LADDER,"button")
	ui.select(-1)
	var u=b.units[1]
	b.army.count[1]=3000
	b.army.initial[1]=3000
	l.foot=b.at(7,5)
	u.p=l.foot
	var hero=b.units[15]
	hero.p=u.p
	b.bind_at(hero)
	var top=b.at(8,5)
	b.army.count[1]=1000
	b.army.initial[1]=1000
	b.begin()
	ui.select(u.id)
	ui.advance(.1,0)
	await controls.draw(g)
	var stage=ui.scene.stage
	var mark=stage.canvas(ui.path_point(top))
	click(mark,MOUSE_BUTTON_RIGHT)
	check(l.aboard(u) and ui.scene.ascending and ui.scene.partner<0,"post in place")
	var bottom=stage.terrain.place(l.foot)
	var deck=stage.walk_point(l.foot,b.forts)
	var rampart=stage.walk_point(top,b.forts)
	check(is_equal_approx(deck.y,rampart.y) and deck.y>bottom.y,"deck level")
	ui.advance(.45,0)
	await controls.draw(g)
	var p=stage.bodies[1][0].position
	check(p.y>bottom.y and p.y<deck.y and absf(p.x-bottom.x)<.01,"vertical climb")
	for frame in 6:
		ui.advance(.2,0)
		await controls.draw(g)
	check(stage.bodies[1][0].position.distance_to(deck)<.05,"standing on deck")
	check(stage.ladder_model.platform.visible and stage.ladder_model.bridge.visible,"tower built")
	ui.select(-1)
	click(stage.canvas(ui.path_point(l.foot)),MOUSE_BUTTON_LEFT)
	check(ui.selected==1,"select elevated formation")
	var state=ui.display_state(u,top,true)
	check(state.label.contains("梯顶") and state.hint.contains("下轮"),"arrival hint")
	var target=b.at(8,6)
	var n=b.army.count[13]
	click(stage.canvas(ui.path_point(target)),MOUSE_BUTTON_RIGHT)
	check(b.army.count[13]<n and u.done and l.aboard(u),"fire from platform")
	for frame in 6:
		ui.advance(.2,0)
		await controls.draw(g)
	await advance_round()
	check(l.aboard(u) and u.mp>0 and b.occupant(top)<0,"still posted")
	ui.command("战场换肤")
	ui.advance(.2,0)
	await controls.draw(g)
	stage=ui.scene.stage
	check(stage.ladder_model.platform.visible and l.aboard(hero),"theme preserves deck")
	click(stage.canvas(ui.path_point(l.foot)),MOUSE_BUTTON_LEFT)
	check(ui.selected==1 and top in ui.area,"crossing available")
	state=ui.display_state(u,top,true)
	check(state.hint.contains("右键移上城墙"),"manual prompt")
	click(stage.canvas(ui.path_point(top)),MOUSE_BUTTON_RIGHT)
	check(l.rider<0 and u.p==top and hero.p==top and not ui.scene.ascending and ui.scene.departed,"manual order")
	ui.advance(.18,0)
	await controls.draw(g)
	check(absf(stage.bodies[1][0].position.y-stage.walk_point(top,b.forts).y)<.1,"level bridge crossing")
	for frame in 5:
		ui.advance(.2,0)
		await controls.draw(g)
	check(stage.bodies[1][0].position.distance_to(stage.walk_point(top,b.forts))<.05,"on wall")
	g.battles.close(g,{})
	await process_frame
	g.queue_free()
	await create_timer(.5).timeout
	print("DECK_UI failed=",errors)
	quit(int(errors>0))

func advance_round():
	ui.command("结束")
	var b=ui.b
	check(b.phase==1,"handoff")
	for v in b.units.values():
		if b.active(v):b.hold(v,false)
	ui.advance(.45,0)
	await controls.draw(g)
	check(b.phase==0,"resume")
