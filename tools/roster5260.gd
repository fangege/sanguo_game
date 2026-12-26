extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("shu","228")
	for k in ["transfer","wages","squad","controls"]:
		var t=load("res://game/"+k+"_test.gd").new()
		print("RUN ",k)
		if k=="controls":
			g.begin("wei","legacy")
			await t.run(g)
		else:await t.check(g)
	print("DONE")
	g.queue_free()
	await process_frame
	quit()
