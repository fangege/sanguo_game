extends SceneTree

var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():
	var prefix=OS.get_cmdline_user_args()[0]
	var f=FileAccess.open(prefix+"baseline.bin",FileAccess.READ)
	var base=f.get_var(false)
	f.close()
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("dong","190")
	var world=s.map.duplicate(true)
	var ford=world.walk.crossings.pop_back()
	check(ford.name=="美稷渡" and ford.river=="黄河","new ferry")
	check(world==base.world,"unrelated map edits")
	check(base.lands==s.graph.get_point_ids() and base.kinds==s.ground_types,"land and terrain")
	check(base.water==s.river.water.get_point_ids(),"navigable water")
	check(base.route.size()==20 and base.docks.size()==53,"baseline")
	check(s.load_game(prefix+"old.sav"),"old save")
	check(s.armies[0].p==757 and s.armies[0].path==[758] and s.armies[0].queue==[[757,"行军",-1]],"orders")
	check(s.state.fords[2200].men==173,"old garrison")
	check(s.state.fords[758].side=="dong" and s.state.fords[760].side=="shao","new guards in old save")
	s.state.fords[760].side="dong"
	s.state.fords[760].men=157
	check(s.save_game(prefix+"new.sav"),"new save")
	s.reset("wei","228")
	check(s.load_game(prefix+"new.sav") and s.state.fords[760].men==157 and s.state.fords[760].side=="dong","captured guard")
	for row in [["190","dong","shao"],["196","li","shao"],["228","wei","wei"]]:
		s.reset(row[1],row[0])
		check(s.piers.size()==19 and s.piers[759]==[758,760] and s.river.docks.size()==55,"docks")
		check(s.state.fords[758].side==row[1] and s.state.fords[760].side==row[2],"bank ownership")
		check(s.state.fords[758].men==300 and s.state.fords[760].men==300,"guard count")
		check(s.river.route(758,760)==[759,760] and 760 not in s.links[758],"no land bridge")
		check(s.graph.get_id_path(757,762)==PackedInt64Array([757,758,760,761,762]),"Meiji to Jinyang")
	for dest in [760,758]:
		s.reset("wei","228")
		var a=s.armies[0]
		a.erase("station")
		a.p=1518-dest
		a.pos=s.point(a.p)
		check(s.command(a,dest) and a.path==[dest],"order")
		s.run(.125,"player")
		check(a.voyage==[759,dest],"departure")
		for i in 50:
			if not a.voyage:break
			s.run(.125,"player")
		check(a.p==dest and not a.voyage and a.port<0 and s.points(a)==0,"landing lock")
	print("Meiji checks=",checks," failures=",failures)
	quit(1 if failures else 0)
