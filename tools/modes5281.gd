extends SceneTree
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	await load("res://game/battle_modes_test.gd").new().check(g)
	load("res://game/contract_test.gd").new().check(g)
	g.queue_free()
	await create_timer(.5).timeout
	quit()
