extends RefCounted
func run(g):
	await preload("res://game/station_test.gd").new().check(g)
	await preload("res://game/transfer_test.gd").new().check(g)
	await preload("res://game/squad_test.gd").new().check(g)
	await preload("res://game/camera_test.gd").new().check(g)
	await preload("res://game/registry_test.gd").new().check(g)
	await preload("res://game/city_test.gd").new().check(g)
	await preload("res://game/controls_test.gd").new().run(g)
	await preload("res://game/controls_test.gd").new().rounds(g)
	preload("res://game/test.gd").new().run(g)
	preload("res://game/strategy_test.gd").new().run(g)
	await preload("res://game/staff_test.gd").new().verify(g)
	await preload("res://game/controls_test.gd").new().enemy_phases(g)
