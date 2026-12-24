extends SceneTree
var checks=0
var failures=0

func _initialize():run.call_deferred()

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		if failures<=12:push_error(msg)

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
		for index in [2,3]:
			for level in range(1,6):
				var req=ui.samples[index].duplicate(true)
				req.city_level=level
				ui.start(req,Vector2.ZERO)
				check_siege(ui)
		for index in [0,1]:
			ui.start(ui.samples[index],Vector2.ZERO)
			var stage=ui.scene.stage
			check(stage.terrain.lens==null and is_equal_approx(stage.cam.basis.z.y,.72),"field lens")
			for p in ui.b.land:
				var v=stage.terrain.place(p)
				var expected=stage.screen_center+Vector2(v.x,.72*v.z-sqrt(1.-.72*.72)*v.y)*10.
				check(ui.point(p).distance_to(expected)<.01,"field projection")
		print("Completed ",style," failures=",failures)
	print("LENS5219 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))

func hits(ui,full):
	var stage=ui.scene.stage
	for p in ui.b.land:
		ui.pointer=ui.point(p)
		if not full and not ui.on_map(ui.pointer):continue
		check(ui.pick()==p,"pick "+str([p,ui.pointer,ui.pick(),stage.zoom,stage.cinematic]))
	for p in ui.b.platforms+[ui.b.gate]:
		var v=stage.terrain.place(p)+stage.deck(p)+Vector3.UP
		ui.pointer=stage.canvas(stage.terrain.project(v))
		if not full and not ui.on_map(ui.pointer):continue
		check(ui.pick()==p,"deck "+str([p,ui.pointer,ui.pick(),stage.zoom,stage.cinematic]))

func check_siege(ui):
	var stage=ui.scene.stage
	var b=ui.b
	var hp=b.forts.duplicate()
	var army=b.units.duplicate(true)
	var dir=stage.cam.basis.z
	check(stage.cam.projection==Camera3D.PROJECTION_ORTHOGONAL and absf(rad_to_deg(asin(dir.y))-38.)<.02 and absf(rad_to_deg(atan2(dir.x,dir.z))+26.)<.02,"overview angle")
	var original=ui.point(b.gate)
	hits(ui,true)
	var anchor=stage.ground_under(original)
	stage.set_lens(original,1.48)
	check(stage.ground_under(original).distance_to(anchor)<.1,"zoom drift")
	hits(ui,false)
	var center=ui.point(b.gate)
	stage.pan(Vector2(28,-16))
	check((ui.point(b.gate)-center).distance_to(Vector2(28,-16))<.2,"drag")
	ui.command("镜头")
	check(stage.cinematic,"V")
	hits(ui,false)
	stage.update_units(ui.scene)
	ui.command("镜头")
	check(not stage.cinematic and original.distance_to(ui.point(b.gate))<.1,"return")
	check(hp==b.forts and army==b.units,"view changed tactics")
	if b.city_rank==5:
		var shell=stage.forts[b.gate][0]
		var defender=b.units[(1-b.army.attacker)*7+1]
		var body=stage.bodies[defender.id][0]
		var pos=body.position
		body.position=stage.terrain.place(b.gate)+Vector3(4.,0.,-5.)
		stage.reveal_garrison()
		check(shell.material_override.get_shader_parameter("cut_count")>0,"near occluder")
		body.position=stage.terrain.place(b.gate)-Vector3(6.,0.,0.)
		stage.reveal_garrison()
		check(shell.material_override.get_shader_parameter("cut_count")==0,"clear")
		body.position=pos
