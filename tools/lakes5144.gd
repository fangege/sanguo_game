extends SceneTree
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<15:push_error(label)
func _initialize():call_deferred("run")

func run():
	var s=load("res://game/strategy/campaign.gd").new()
	var planner=load("res://game/march.gd").new()
	var chart=load("res://game/ui/territories.gd").new()
	chart.build(s)
	var expected=[2201,2202,2211,2291,2292,2371]
	check(s.lakes.size()==6,"six lake cells")
	for p in expected:
		check(p in s.lakes and not s.legal(p) and not s.graph.has_point(p),"blocked "+str(p))
		check(p not in chart.owner and p not in s.cities and p not in s.state.buildings,"no claim or site")
		check(not s.river.water.has_point(p) and p not in s.river.docks,"no added sailing")
	for edge in s.roads:
		var left=edge/10000
		var right=edge%10000
		check(left not in s.lakes and right not in s.lakes,"road in water")
	for c in s.cities:
		check(s.graph.get_id_path(s.by_id.n7,c).size()>0,"lost route to "+s.cities[c].title)
	for year in s.eras.YEARS:
		for side in s.eras.campaigns[year].starts:
			s.reset(side,year,false,true)
			for ends in [[2200,2203],[2212,2451],[2131,2451]]:
				var from_cell=ends[0]
				var to=ends[1]
				for intel in [false,true]:
					var route=s.path(from_cell,to,side,[0,0,0,0,1],intel)
					check(route and route.back()==to and not route.any(func(p):return p in s.lakes),"fog/AI "+year+side+str(ends))
	s.reset("jian","190")
	var a=s.armies[0]
	a.erase("station")
	a.p=2212
	a.pos=s.point(a.p)
	check(s.command(a,2451) and a.path==[2293,2372,2452,2451],"east bank")
	var prior=a.path.duplicate()
	planner.refresh(s,a)
	for p in expected:
		check(not s.command(a,p) and not s.command(a,p,true),"click and shift-click")
		check(s.note.contains(s.lakes[p]) and a.path==prior and not a.queue,"preserve orders")
		check(not planner.hover(s,a,p) and p not in planner.reach,"no preview")
	check(s.path(2200,2203)==[2281,2282,2283,2203],"Dongting south bank")
	check(s.path(2131,2451)==[2210,2290,2370,2451],"Poyang west bank")
	var expected_days=planner.forecast(s,a,a.path).days
	var departure=s.state.day
	for i in 150:
		if not a.path:break
		if s.points(a)==0:s.daily()
		s.run(.125,"player")
		check(a.p not in s.lakes and s.nearest(a.pos) not in s.lakes,"step through lake")
	check(s.state.day-departure+1==expected_days,"duration matches preview")
	check(a.p==2451 and not a.path,"arrival")
	var args=OS.get_cmdline_user_args()
	if args:
		for p in expected:
			check(s.load_game(args[0]+str(p)+".sav"),"load old lake")
			a=s.armies[0]
			check(s.legal(a.p) and a.p in s.links[p] and a.pos==s.point(a.p) and a.p not in s.cities and a.p not in s.state.fords,"relocate "+str(p))
			check(a.queue==[[2290,"行军",-1]],"remove queued lake only")
			var pos=a.p
			var file="user://lake5144.test"
			check(s.save_game(file) and s.load_game(file) and s.armies[0].p==pos,"stable reload")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		check(s.load_game(args[0]+"march.sav") and s.armies[0].path==prior,"old path")
		check(s.load_game(args[0]+"goal.sav") and not s.armies[0].path,"old lake target")
		check(s.load_game(args[0]+"ferry.sav"),"old ferry")
		a=s.armies[0]
		check(a.port==2039 and a.voyage.back()==2200 and a.path==[2281,2282,2283,2203],"ferry continuation")
	print("lake checks=",checks," failures=",failures)
	quit(1 if failures else 0)
