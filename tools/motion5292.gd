extends SceneTree
# Set SHOTS to an existing directory for a rendered contact sheet source.
var g
var ui
var n=0
var failed=0
func check(ok,label):
	n+=1
	if not ok:
		failed+=1
		if failed<=6:push_error(str(label))
func _initialize():run.call_deferred()

func strike(id,target,preset=""):
	var b=ui.b
	var sc=ui.scene
	var u=b.units[id]
	if preset:
		u.plans=[preset]
		u.skill=preset
	var saved=sc.snapshot()
	if not b.attack(u,target):
		check(false,[u.title,target,preset])
		return
	sc.animate(saved)
	var after=[b.units.duplicate(true),b.army.count.duplicate(),b.forts.duplicate()]
	var pushes=0
	var stage=sc.stage
	var counter=sc.motion.riposte(sc)
	var enemy=b.occupant(target)
	var origin=stage.terrain.place(u.p)
	for f in [0.,.2,sc.impact-.04,sc.impact,sc.impact+.036,sc.impact+.075,sc.impact+.19,.87,.98,1.]:
		sc.age=f*sc.duration
		stage.update_units(sc)
		check(stage.kick.length()<3.01 and stage.kick.is_finite(),"bounded camera")
		if f<sc.impact:check(stage.kick==Vector2.ZERO,"premature impact")
		if stage.kick.length()>.05:pushes+=1
		if counter and is_equal_approx(f,sc.impact+.19):
			check(enemy>=0 and stage.bodies[enemy][0].position.distance_to(stage.terrain.place(target))>.15,"counter step")
		check(after==[b.units,b.army.count,b.forts],"presentation altered resolution")
		if OS.get_environment("SHOTS") and (is_equal_approx(f,sc.impact+.075) or (id==5 and is_equal_approx(f,sc.impact+.19))):
			g.hud.queue_redraw()
			for frame in 2:await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+"/"+sc.action+str(id)+"-"+str(f)+".png")
	check(stage.kick==Vector2.ZERO and stage.bodies[id][0].position.distance_to(origin)<.01,"return")
	if sc.action in ["冲击","盾击","投石","雷击"]:check(pushes>0,sc.action)
	sc.age=sc.duration*(sc.impact+.04)
	ui.command("震动")
	stage.update_units(sc)
	check(stage.kick==Vector2.ZERO,"J off")
	ui.command("震动")
	sc.age=sc.duration
	stage.update_units(sc)
	print("STRIKE ",sc.action," ",u.title," counter=",counter," push=",pushes)

func run():
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.battles.themes.choose("jade")
	g.battles.open(g,"hex",true)
	ui=g.rts
	ui.pointer=Vector2(720,30)
	for theme in (["jade"] if OS.get_environment("SHOTS") else ["jade","ink","hero"]):
		ui.themes.choose(theme)
		ui.command("野战")
		var b=ui.b
		var units=b.units.duplicate(true)
		var counts=b.army.count.duplicate()
		for k in [0,1,2,3,4,5,6,"火攻","水淹","雷击","救治","瘟疫","离间","迷阵","东风"]:
			b.units=units.duplicate(true)
			b.army.count=counts.duplicate()
			b.arts=load("res://game/hex/stratagems.gd").new()
			b.arts.rng.seed=5292
			var id=15 if k is String else k
			var a=b.units[id]
			var z=b.units[9]
			a.p=b.at(5,4)
			z.p=b.at(8 if k in [3,6] else 6,4)
			b.army.count[9]=900
			b.land[z.p]="平地"
			var target=z.p
			if k in ["救治","东风"]:
				target=a.p
				a.hp=65
			ui.scene.stage.update_units(ui.scene)
			if OS.get_environment("SHOTS") and k not in [2,5,6,"火攻","雷击"]:continue
			await strike(id,target,k if k is String else "")
	print("MOTION ",n," failures=",failed)
	g.queue_free()
	await process_frame
	quit(int(failed>0))
