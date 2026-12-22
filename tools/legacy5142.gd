extends SceneTree
# Run only against M5.14.2 with -- <temporary directory and filename prefix>.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var prefix=OS.get_cmdline_user_args()[0]
	if s.by_id.n7!=s.idx([42,17]):
		quit(1)
		return
	for side in ["dong","cao","yan","jian"]:
		s.reset(side,"190")
		s.armies[0].station=s.armies[0].p
		s.bulletin(s.armies[0].p,"内政","检验")
		if not s.save_game(prefix+side+".sav"):
			quit(1)
			return
	s.reset("cao","190")
	var attacker=s.armies[0]
	var base=s.cities[s.by_id.n7]
	attacker.p=s.idx([43,17])
	attacker.pos=s.point(attacker.p)
	s.war.start(s,attacker,base)
	var column=s.armies[1]
	column.p=s.idx([57,24])
	column.pos=s.point(column.p)
	column.path=[s.by_id.jy]
	column.queue=[[s.by_id.cd,"行军",-1]]
	if not attacker.has("block") or not s.save_game(prefix+"march.sav"):
		quit(1)
		return
	print("PASS legacy fixtures")
	quit()
