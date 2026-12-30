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
	var dest=b.units[2].p
	check(dest in ui.area,"pikeman reachable")
	await controls.draw(g)
	click(ui.point(dest),MOUSE_BUTTON_RIGHT)
	check(l.bound==2 and ui.selected==2,"click binding")
	ui.command("云梯")
	click(ui.point(dest),MOUSE_BUTTON_RIGHT)
	check(l.bound==-1,"click unload")
	var u=b.units[1]
	l.bound=1
	l.foot=b.at(7,5)
	u.p=l.foot
	var hero=b.units[15]
	hero.p=u.p
	b.bind_at(hero)
	var top=b.at(8,5)
	b.begin()
	ui.select(u.id)
	ui.advance(.1,0)
	await controls.draw(g)
	check(top in ui.area,"climb highlight")
	var state=ui.display_state(u,top,true)
	check(state.label.contains("云梯") and state.hint.contains("攀梯"),"preview")
	var target=ui.scene.stage.canvas(ui.path_point(top))
	click(target,MOUSE_BUTTON_RIGHT)
	check(l.aboard(u) and l.raised and hero.p==u.p,"deploy")
	for i in 8:
		ui.advance(.12,0)
		await controls.draw(g)
	check(not ui.scene.stage.ladder_model.cart.visible,"raised")
	for i in 3:
		ui.command("战场换肤")
		await controls.draw(g)
		check(ui.scene.stage.ladder_model!=null and l.raised,"preserve")
	g.battles.close(g,{})
	await process_frame
	g.queue_free()
	await create_timer(.5).timeout
	print("LADDER_UI failed=",errors)
	quit(int(errors>0))
