extends SceneTree
# Run with M5.14.3 only. The prefix belongs in a temporary test directory.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var prefix=OS.get_cmdline_user_args()[0]
	if s.map.has("lakes"):
		quit(1)
		return
	for cell in [2201,2202,2211,2291,2292,2371]:
		s.reset("jian","190")
		var army=s.armies[0]
		army.p=cell
		army.pos=s.point(cell)
		army.erase("station")
		army.queue=[[2292,"行军",-1],[2290,"行军",-1]]
		if not s.legal(cell) or not s.save_game(prefix+str(cell)+".sav"):
			quit(1)
			return
	s.reset("jian","190")
	var a=s.armies[0]
	a.erase("station")
	a.p=2212
	a.pos=s.point(a.p).lerp(s.point(2292),.4)
	a.path=[2292,2371,2451]
	a.mode="行军"
	if not s.save_game(prefix+"march.sav"):
		quit(1)
		return
	a.p=2282
	a.pos=s.point(a.p)
	a.path=[2202]
	if not s.save_game(prefix+"goal.sav"):
		quit(1)
		return
	# Old paths may still contain a land leg beyond a crossing.
	a.p=2039
	a.pos=s.point(a.p)
	a.port=2039
	a.local_ferry=true
	a.voyage=s.passage(2039,2200)
	a.path=[2201,2202,2203]
	if a.voyage.is_empty() or not s.save_game(prefix+"ferry.sav"):
		quit(1)
		return
	print("PASS six lakeside migrations, route, target and crossing fixtures")
	quit()
