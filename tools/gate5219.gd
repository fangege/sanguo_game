extends SceneTree
var checks=0
var failures=0

func _initialize():run.call_deferred()

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func click(ui,p,button):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.position=p
	e.pressed=true
	ui.input(e,[])

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.battles.open(g,"hex",3)
	var ui=g.rts
	for style in ["jade","hero","ink"]:
		ui.themes.choose(style)
		var req=ui.samples[2].duplicate(true)
		req.city_level=4
		ui.start(req,Vector2.ZERO)
		var b=ui.b
		var gun=b.units[6]
		gun.p=b.at(5,4)
		var stage=ui.scene.stage
		stage.update_units(ui.scene)
		stage.set_lens(ui.point(b.gate),1.5)
		click(ui,ui.point(gun.p),MOUSE_BUTTON_LEFT)
		check(ui.selected==gun.id,"engine")
		var expected=b.preview(gun,b.gate)
		var hp=b.forts.duplicate()
		var screen=ui.point(b.gate)
		ui.command("战场换肤")
		check(ui.selected==gun.id and ui.point(b.gate).distance_to(screen)<.1,"F8")
		click(ui,screen,MOUSE_BUTTON_RIGHT)
		check(expected and b.wall_hp(b.gate)==hp[b.gate]-expected[1],"door damage")
		for p in hp:
			if p!=b.gate:check(b.wall_hp(p)==hp[p],"adjacent wall")
		check(ui.scene.active() and ui.scene.cell==b.gate,"impact")
		ui.advance(3.,Vector2.ZERO)
		ui.command("镜头")
		var event=InputEventKey.new()
		event.pressed=true
		event.keycode=KEY_HOME
		ui.input(event,[])
		check(not ui.scene.stage.cinematic and ui.scene.stage.zoom==1.,"Home")
		ui.start(ui.samples[3],Vector2.ZERO)
		b=ui.b
		stage=ui.scene.stage
		for p in b.platforms:
			var pixel=stage.canvas(stage.terrain.project(stage.terrain.place(p)+stage.deck(p)+Vector3.UP))
			ui.pointer=pixel
			check(ui.pick()==p and b.occupant(p)>=0,"defender on deck")
	print("GATE5219 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
