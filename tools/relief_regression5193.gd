extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sim.save_path="user://reg5193.test"
	for test in ["transfer","development","recruitment","wages","treasury","city","blockade","squad","legion","peace","supply"]:
		print("BEGIN ",test)
		await load("res://game/"+test+"_test.gd").new().check(g)
		print("END ",test)
	quit()
