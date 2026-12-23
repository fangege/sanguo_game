extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sim.save_path="user://reg5191.test"
	for test in ["development","treasury","city","squad","transfer","wages","blockade","alliance","legion","supply","peace"]:
		print("BEGIN ",test)
		await load("res://game/"+test+"_test.gd").new().check(g)
		print("END ",test)
	quit()
