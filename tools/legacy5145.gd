extends SceneTree

# Run with the previous pack and a temporary file prefix after --.
func _initialize():
	var prefix=OS.get_cmdline_user_args()[0]
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("dong","190")
	var a=s.armies[0]
	a.erase("station")
	a.p=757
	a.pos=s.point(757)
	a.path=[758]
	a.queue=[[757,"行军",-1]]
	s.state.fords[2200].men=173
	if s.piers.size()!=18 or not s.save_game(prefix+"old.sav"):
		quit(1)
		return
	var f=FileAccess.open(prefix+"baseline.bin",FileAccess.WRITE)
	f.store_var({world=s.map,lands=s.graph.get_point_ids(),water=s.river.water.get_point_ids(),kinds=s.ground_types,route=s.graph.get_id_path(757,762),docks=s.river.docks})
	f.close()
	print("Saved M5.14.5 baseline")
	quit()
