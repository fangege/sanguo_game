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
	b.begin()
	ui.select(u.id)
	ui.advance(.1,0)
	await controls.draw(g)
	check(top in ui.area,"climb highlight")
	var state=ui.display_state(u,top,true)
	check(state.label.contains("3000") and state.label.contains("3 轮") and state.hint.contains("第 3 轮"),"preview")
	var target=ui.scene.stage.canvas(ui.path_point(top))
	click(target,MOUSE_BUTTON_RIGHT)
	ui.advance(.1,0)
	await controls.draw(g)
	check(l.climber==1 and l.progress==1000 and u.p==l.foot,"first wave")
	check(l.status(b).contains("1000/3000"),"first progress")
	var stop=g.hud.buttons.filter(func(r):return r[1]=="停止登墙")
	check(not stop.is_empty(),"cancel visible")
	click(Vector2(416,701),MOUSE_BUTTON_LEFT)
	check(l.climber<0 and not l.progress and u.done,"cancel via button")
	await advance_round()
	check(b.active(u) and l.raised and l.climber<0,"ready next turn")
	ui.select(u.id)
	await controls.draw(g)
	click(target,MOUSE_BUTTON_RIGHT)
	check(l.climber==1 and l.progress==1000 and u.p==l.foot,"restart")
	ui.command("战场换肤")
	ui.advance(.5,0)
	await controls.draw(g)
	check(l.climber==1 and l.progress==1000,"theme")
	ui.command("托管")
	ui.command("托管")
	check(l.progress==1000,"autoplay toggle")
	await advance_round()
	check(l.progress==2000 and u.p==l.foot and hero.p==u.p and b.active(u) and not u.mp,"second wave")
	await advance_round()
	check(b.turn==4 and l.aboard(u) and b.occupant(top)<0 and hero.p==u.p and l.climber<0,"third wave")
	check(ui.scene.ascending and ui.scene.duration>1.5 and not ui.ready(),"animation")
	for i in 9:
		ui.advance(.2,0)
		await controls.draw(g)
	check(ui.ready() and not ui.scene.stage.ladder_model.cart.visible,"finish")
	g.battles.close(g,{})
	await process_frame
	g.queue_free()
	await create_timer(.5).timeout
	print("WAVES_UI failed=",errors)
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
