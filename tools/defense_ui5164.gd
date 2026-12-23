extends SceneTree
const Driver=preload("res://game/controls_test.gd")
var driver=Driver.new()
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.begin("cao","190")
	var s=g.sim
	var c=s.cities[s.home()]
	g.open_city(c.p)
	g.chosen=c.gov
	await driver.draw(g)
	g.action("守将")
	check(not c.leaders,"automatic governor")
	g.panel="选国"
	check(g.battles.open(g,"hex",1),"hex practice")
	var ui=g.rts
	for trial in ["野战","攻城","守城","援军"]:
		ui.command(trial)
		var b=ui.b
		var siege=trial in ["攻城","守城"]
		check(b.units.has(21)==siege,trial+" officer cap")
		if not siege:continue
		var gov=b.units[21]
		check(gov.title==("刘备" if trial=="守城" else "荀彧"),trial+" governor")
		check(gov.s!=b.army.attacker and b.companion(b.units[gov.bound])==21,"automatic binding")
		for i in 2:
			await driver.draw(g)
			check(ui.scene.stage.bodies[21] != null and ui.scene.stage.bodies[21][0].visible and ui.b.units.has(18),"fourth model "+ui.themes.current)
			ui.command("战场换肤")
		var steps=0
		while b.winner<0 and steps<2000:
			b.brain.step(b)
			steps+=1
		check(b.winner>=0 and not b.result().is_empty(),trial+" complete")
		print(trial," turn ",b.turn," actions ",steps," ",b.reason)
	ui.command("退出")
	await process_frame
	print("Defense UI checks=",checks," failures=",failures)
	quit(1 if failures else 0)
