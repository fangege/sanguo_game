extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
const March=preload("res://game/march.gd")
const Transfer=preload("res://game/transfer.gd")
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():run.call_deferred()

func exercise(year,side):
	var s=Campaign.new()
	s.reset(side,year)
	var c=s.cities[s.home()]
	var id=s.dispatch(c,[c.pool.back()],0,"普通步兵")
	check(id>=0,"dispatch")
	if id<0:return
	var a=s.armies[id]
	var leader=s.heroes[a.names.front()]
	var march=March.new()
	check(s.march_score(a)==120 and s.corps.pace(a.mix)==120,"base pace")
	check(s.points(a)==64 and s.grain_base(a)==0,"points and food")
	check(not s.command(a,s.cities.values().filter(func(o):return o.side!=side)[0].p),"cannot attack")
	var old=a.duplicate(true)
	old.erase("mix")
	old.kind="重骑兵"
	check(s.march_score(old)==120 and s.march_mix(old)==s.corps.ZERO,"older party")
	check(s.Terrain.score([],0)==60 and s.Terrain.WATER==180,"default route and water")
	var destination=s.links[c.p].filter(func(p):return s.legal(p) and p not in s.cities and p not in s.state.fords and not s.occupied(a,p) and s.edge(c.p,p) not in s.crossings)[0]
	var edge=s.edge(c.p,destination)
	var results=[]
	for kind in 4:
		for road in [false,true]:
			s.ground_types[destination]=kind
			if road:s.roads[edge]=true
			else:s.roads.erase(edge)
			s.stop(a)
			a.p=c.p
			a.pos=s.point(c.p)
			a.morale=100
			leader.energy=100
			leader.erase("march_day")
			var rate=s.Terrain.score(s.march_mix(a),kind)
			check(is_equal_approx(rate,[120.,96.,120./1.8,75.][kind]),"terrain")
			check(is_equal_approx(s.speed(a),17.6) and s.speed(a)/s.cost(c.p,destination,a)<s.sailing(a),"water faster")
			var plan=march.forecast(s,a,[destination])
			check(s.command(a,destination) and a.path==[destination],"single tile order")
			var actual=0
			while a.path and actual<64:
				s.play_step(.125,"player")
				actual+=1
			check(a.p==destination and actual==plan.ticks and s.points(a)==64-actual,"preview vs actual")
			results.append(actual)
	check(results==[9,6,11,7,15,11,14,9],"movement costs "+str(results))
	print(year," empty party AP by terrain (off-road, road) ",results)
	a.p=c.p
	a.pos=s.point(c.p)
	a.station=c.p
	s.stop(a)
	var left=s.points(a)
	var t=Transfer.new()
	t.city=c.p
	t.uid=a.id
	t.soldiers=100
	t.food=a.grain
	t.mix=[100,0,0,0,0,0,0]
	check(t.commit(s,a.names.duplicate()) and s.march_score(a)==60,"add infantry")
	check(s.points(a)==left,"no movement refill")
	t.soldiers=0
	t.mix=s.corps.ZERO.duplicate()
	check(t.commit(s,a.names.duplicate()) and s.march_score(a)==120,"remove infantry")
	check(s.points(a)==left,"still no movement refill")
	var file="user://pace5198_%d.test"%OS.get_process_id()
	check(s.save_game(file) and s.load_game(file),"save and load")
	a=s.armies[id]
	check(s.march_score(a)==120 and s.points(a)==left,"reload pace and AP")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	for i in 7:
		a.mix=s.corps.ZERO.duplicate()
		a.mix[i]=1
		a.men=1
		check(s.march_score(a)==[60,60,60,60,100,90,40][i],"one soldier")
	a.mix=[0,0,0,0,300,0,1]
	a.men=301
	check(s.march_score(a)==40,"slowest troop")
	a.landed=s.state.day
	check(s.points(a)==0,"landing")

func full_turn():
	var s=Campaign.new()
	s.reset("ma","190")
	var a=s.armies[0]
	var march=March.new()
	var start=-1
	var path=[]
	# Use a real straight line without fords, cities or battles.
	for origin in s.graph.get_point_ids():
		if origin%s.w+9>=s.w:continue
		var line=range(origin,origin+10)
		if line.any(func(p):return not s.legal(p) or p in s.cities or p in s.state.fords or s.occupied(a,p)):continue
		if line.slice(1).any(func(p):return s.edge(p-1,p) in s.crossings or p not in s.links[p-1]):continue
		start=origin
		path=line.slice(1)
		break
	check(start>=0,"test corridor")
	if start<0:return
	for p in path:
		s.ground_types[p]=0
		s.roads.erase(s.edge(p-1,p))
	for men in [0,100]:
		s.stop(a)
		a.p=start
		a.pos=s.point(start)
		a.men=men
		a.mix=[men,0,0,0,0,0,0]
		a.morale=100
		for name in a.names:
			s.heroes[name].energy=100
			s.heroes[name].erase("march_day")
		var costs=march.forecast(s,a,path).costs
		a.path=path.duplicate()
		for tick in 64:s.play_step(.125,"player")
		var tiles=a.p-start
		check(tiles==(7 if not men else 3) and s.points(a)==0,"full turn")
		check(costs[tiles-1]<=64 and costs[tiles]>64,"range matches")
		print("officers=",a.names.size()," soldiers=",men," complete tiles=",tiles)

func run():
	full_turn()
	exercise("190","ma")
	exercise("196","cao")
	exercise("228","wei")
	print("PACE5198 checks=",checks," failures=",failures)
	quit(int(failures>0))
