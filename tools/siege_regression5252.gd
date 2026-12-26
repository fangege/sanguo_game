extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("shu","228")
	for k in ["blockade","city","station","contract","supply","prisoners","development","alliance","peace","eras","treasury","menu","strategy"]:
		var t=load("res://game/"+k+"_test.gd").new()
		print("RUN ",k)
		if k=="strategy":
			g.begin("wei","legacy")
			await t.run(g)
		else:await t.check(g)
	print("DONE")
	g.queue_free()
	await process_frame
	quit()
