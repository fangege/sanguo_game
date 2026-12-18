extends SceneTree

func _initialize():
	call_deferred("run")

func touch(g,i,x,y,on):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=Vector2(x,y)
	e.pressed=on
	g._input(e)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	assert(g.Profile.lite and g.styles.themes.keys()==["hero"] and g.styles.current=="hero")
	assert(g.battles.factories.keys()==["formation"] and not g.open_field(1))
	assert(g.world.light_mode and not g.world.sun.shadow_enabled)
	for name in ["command","skirmish","realtime_ai"]:
		assert(not ResourceLoader.exists("res://game/battle/"+name+".gd"))
	assert(not ResourceLoader.exists("res://art/basin.jpg"))
	assert(not ResourceLoader.exists("res://art/cities/chengdu.glb"))
	assert(g.open_field(1,true))
	for i in 4:
		g.rts.command("演/"+str(i))
		assert(g.rts.model.spec.siege==(i>=2))
		assert(not g.rts.field.bodies.is_empty())
	g.rts.command("退出")
	assert(not g.rts)
	for year in ["190","196","228"]:
		g.begin(g.sim.eras.campaigns[year].starts.keys()[0],year)
		assert(g.sim.cities.size()==77)
		g.zoom_in(100)
		assert(g.zoom==110.)
		touch(g,0,300,400,true)
		touch(g,1,400,400,true)
		var e=InputEventScreenDrag.new()
		e.index=1
		e.position=Vector2(500,400)
		g._input(e)
		touch(g,1,500,400,false)
		touch(g,0,300,400,false)
		assert(g.zoom==55. and not g.drag)
		var path="user://web413-test.save"
		assert(g.save_campaign(path) and g.restore_campaign(path))
		DirAccess.remove_absolute(path)
	print("PASS web413 lite exclusions, four practices, camera, three eras, save and load")
	quit()
