extends SceneTree
var s
var checks=0
var fails=0
var cases={}
var results={}
var hero=""
var rival=""
var human=""
var target=-1
var bank=-1

func check(ok,label):
	checks+=1
	if not ok:
		fails+=1
		print("FAIL ",label)

func init_case(year):
	human="wei" if year=="228" else "ma"
	s.reset(human,year)
	s.rng.seed=5275
	rival=s.cfg.starts.keys().filter(func(x):return x!=human)[0]
	s.armies.clear()
	hero=s.cfg.captains[s.cities[s.home()].id]
	for c in s.cities.values():
		if c.title=="安定":target=c.p
	for f in s.map.walk.crossings:
		if f.name=="安定渡":bank=s.idx(f.banks[1])

func set_owner(p,side):
	if p in s.cities:
		s.cities[p].side=side
	elif p in s.state.fords:s.state.fords[p].side=side

func make(p,side):
	var a=s.armies[s.spawn(p,[hero],7500,side,"普通步兵",90000)]
	a.mix=[7500,0,0,0,0,0,0]
	s.heroes[hero].erase("march_day")
	return a

func step(a,player):
	if player:
		# Isolate movement. Long voyages and returns may span player turns.
		if s.points(a)==0 and a.voyage:
			print("NEXT TURN ",a.port," ",a.voyage.size()," waypoints remain")
			s.state.day+=1
		s.play_step(.125,"player")
	else:s.regent.move(s,a,.125)

func exercise(origin,dest,player,kind,course=[]):
	var side=human if player else rival
	var foe=rival if player else human
	var title="%s %s %d->%d %s"%[s.state.era,kind,origin,dest,side]
	cases[kind]=cases.get(kind,0)+1
	s.armies.clear()
	s.event={}
	set_owner(origin,side)
	var a=make(origin,side)
	var city=dest in s.cities
	set_owner(dest,foe if city else side)
	var c=s.cities.get(dest,{})
	if city:
		c.guard=700
		s.corps.sync(c)
		c.grain=50000
		c.wall=40
		c.erase("store_limit")
	var water=course[-2] if course else s.passage(origin,dest)[-2]
	var beach=-1
	if city:
		beach=s.war.shore(s,dest,water)
		check(not s.war.positioned(s,a,dest),title+" remote bank")
		s.war.start(s,a,c)
		check(not a.has("block") and not c.has("siege_food") and not c.has("besieger") and not s.event,title+" remote rejected")
		if a.id not in s.armies:s.armies[a.id]=a
		s.armies.erase(a.id)
		a=make(origin,side)
		if not course:
			var path=s.path(origin,dest,side,a.mix)
			if beach<0:check(not path or path!=[dest],title+" no direct ferry")
			check(s.graph.are_points_connected(origin,dest),title+" restore graph")
	if course:
		s.cities[origin].ships=1
		check(s.port_action(s.cities[origin],"启航",[a.id],dest),title+" embark")
	else:
		# Deliberately submit direct routes too, as in old in-flight saves.
		a.path=[dest]
		if not player:a.objective=dest
	for i in 480:
		step(a,player)
		if a.has("block") or (a.port<0 and a.p==dest) or a.get("returning",false) or a.mode=="返航":break
		if s.event:break
		if city and (c.has("besieger") or c.wall!=40):check(false,title+" progress while afloat")
	if not city:
		check(a.port<0 and a.p==dest and not a.has("block"),title+" normal crossing")
		results["ordinary"]=results.get("ordinary",0)+1
	elif beach<0:
		check(not a.has("block") and not c.has("besieger") and not c.has("siege_food") and c.wall==40 and not s.event,title+" no beach")
		check(a.get("returning",false) or a.mode=="返航",title+" returns")
		for i in 480:
			if a.port<0:break
			step(a,player)
		check(a.port<0 and a.p==origin and not a.has("block"),title+" returned")
		results["returned"]=results.get("returned",0)+1
	else:
		check(a.has("block") and s.war.current(s,c)==a,title+" active")
		check(a.p==beach and a.p in s.links[dest] and a.p in s.links[water] and s.legal(a.p) and a.port<0 and not a.voyage and a.pos==s.point(beach),title+" physical landing")
		check(s.points(a)==0 and a.get("elapsed",-1)==0 and c.wall==40,title+" arrival")
		if a.has("block"):
			s.war.tick(s)
			check(a.elapsed==0 and c.wall==40 and not s.event,title+" first full turn")
			s.war.clear(s,a)
		results["landed"]=results.get("landed",0)+1
	if city:print("DEST ",title," ",c.title," shore=",beach)

func safety(player):
	init_case("190")
	var side=human if player else rival
	var foe=rival if player else human
	set_owner(bank,side)
	set_owner(target,foe)
	var c=s.cities[target]
	c.guard=1000
	c.grain=9000
	s.corps.sync(c)
	var w=s.war
	var water=s.passage(bank,target)[0]
	var q=w.shore(s,target,water)
	var a=make(bank,side)
	var wall=c.wall
	var grain=c.grain
	a.port=bank
	a.voyage=[target]
	a.pos=s.point(water)
	w.start(s,a,c,true)
	check(not c.has("besieger") and not s.event,"cannot start at sea")
	a.p=q
	a.pos=s.point(q)
	w.start(s,a,c,true)
	check(not c.has("besieger"),"boat flag even on a shore")
	a.port=-1
	a.voyage=[]
	a.pos=s.point(bank)
	w.start(s,a,c)
	check(not c.has("besieger"),"position mismatch")
	s.armies.clear()
	a=make(bank,side)
	s.peace.engage(s,side,foe)
	if player:check(s.command(a,target) and a.path==[target],"player route")
	else:
		a.path=s.path(bank,target,side,a.mix)
		a.objective=target
	for i in 50:
		step(a,player)
		if a.port>=0 and a.voyage.size()==1:break
	check(a.port>=0 and not a.has("block"),"mid ferry")
	var blocker=make(q,foe)
	for i in 50:
		step(a,player)
		if a.port<0:break
	check(not c.has("besieger") and a.p==bank and a.port<0 and c.wall==wall and c.grain==grain,"late blocker")
	var route=s.path(bank,target,side)
	check(route!=[target],"blocked shore must detour")
	print("BLOCKED player=",player," detour=",route.size())
	s.armies.erase(blocker.id)
	check(s.path(bank,target,side)==[target],"route restored")
	s.armies.clear()
	a=make(q,side)
	w.start(s,a,c)
	check(w.current(s,c)==a,"land siege accepted")
	if not a.has("block"):return
	a.p=bank
	a.pos=s.point(bank)
	a.elapsed=a.need
	a.erase("arrival")
	a.ready=true
	check(not w.current(s,c),"invalid active siege")
	w.launch(s,a)
	check(not a.has("block") and not c.has("besieger") and not s.event and c.grain==grain and c.wall==wall,"cannot force from opposite bank")
	s.armies.clear()
	a=make(q,side)
	w.start(s,a,c)
	a.p=bank
	a.pos=s.point(bank)
	w.tick(s)
	check(not a.has("block") and not c.has("siege_food") and c.grain==grain and c.wall==wall,"no settlement on wrong bank")

func migrate(player,valid):
	init_case("190")
	var side=human if player else rival
	var foe=rival if player else human
	set_owner(bank,side)
	set_owner(target,foe)
	var c=s.cities[target]
	var q=s.war.shore(s,target,s.passage(bank,target)[0])
	var a=make(q,side)
	var id=a.id
	var grain=c.grain
	var wall=c.wall
	s.war.start(s,a,c)
	check(a.has("block"),"save fixture")
	if not valid:
		a.p=bank
		a.pos=s.point(bank)
		a.elapsed=a.need
		a.erase("arrival")
		a.ready=true
		if player:
			a.port=bank
			a.landing_siege=true
			a.outbound=s.passage(bank,target)
			a.pos=s.point(target)
	var filename="user://ferry5275.save"
	var saved=s.save_game(filename) and s.load_game(filename)
	check(saved,"saved and restored")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))
	if not saved:return
	c=s.cities[target]
	a=s.armies.get(id,{})
	if valid:check(a and a.has("block") and s.war.current(s,c)==a and a.elapsed==0,"valid siege preserved")
	else:
		check(not a.has("block") and not c.has("besieger") and not c.has("siege_food") and c.grain==grain and c.wall==wall and not s.event,"stale siege cleared")
		if player:check(a.mode=="返航" and a.voyage.back()==bank,"old player landing returns")
		else:check(a.get("returning",false),"old AI returns")

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	for year in ["190","196","228"]:
		init_case(year)
		s.peace.engage(s,human,rival)
		for f in s.map.walk.crossings:
			for i in 2:
				for player in [true,false]:
					exercise(s.idx(f.banks[i]),s.idx(f.banks[1-i]),player,"ford")
		for pair in s.map.walk.sea_links:
			for i in 2:
				for player in [true,false]:
					exercise(s.idx(pair[i]),s.idx(pair[1-i]),player,"sea")
		for f in s.map.walk.ferries:
			for i in 2:
				var p=s.by_id[f.ports[i]]
				var to=s.by_id[f.ports[1-i]]
				exercise(p,to,true,"port",s.ferry(p,to))
	for player in [true,false]:
		safety(player)
		for valid in [true,false]:migrate(player,valid)
	print("FERRY cases=",cases," outcomes=",results," checks=",checks," failed=",fails)
	quit(1 if fails else 0)
