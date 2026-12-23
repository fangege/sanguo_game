extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	for test in ["development","city","squad","transfer","wages","blockade","chronicle","legion","supply"]:
		print("BEGIN ",test)
		await load("res://game/"+test+"_test.gd").new().check(g)
		print("END ",test)
	quit()
