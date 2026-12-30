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
	var guard=b.units[10]
	guard.p=top
	var hp=b.wall_hp(top)
	b.begin()
	ui.select(u.id)
	ui.advance(.1,0)
	await controls.draw(g)
	var state=ui.display_state(u,top,true)
	check(top in ui.area and state.hint.contains("再右键攻击"),"contested preview")
	var target=ui.scene.stage.canvas(ui.path_point(top))
	click(target,MOUSE_BUTTON_RIGHT)
	ui.advance(.2,0)
	await controls.draw(g)
	check(ui.selected==u.id and l.climber==1 and b.active(u) and l.progress==1000,"select after start")
	state=ui.display_state(u,top,true)
	check(not state.hint.contains("破墙") and state.hint.contains("反击"),"attack preview")
	var n=b.army.count[guard.id]
	click(target,MOUSE_BUTTON_RIGHT)
	check(b.army.count[guard.id]<n and b.wall_hp(top)==hp and u.done,"second click attacks troop")
	check(ui.scene.action=="盾击","attack animation")
	for i in 10:
		ui.advance(.2,0)
		await controls.draw(g)
	var after=b.army.count[guard.id]
	ui.select(u.id)
	click(target,MOUSE_BUTTON_RIGHT)
	check(b.army.count[guard.id]==after and b.wall_hp(top)==hp,"no duplicate attack")
	g.battles.close(g,{})
	await process_frame
	g.queue_free()
	await create_timer(.5).timeout
	print("LIP_UI failed=",errors)
	quit(int(errors>0))
