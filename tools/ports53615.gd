extends SceneTree
# Run with "write" against M5.36.14, then "read" against M5.36.15 in the same test profile.
const PORTS={"nzp":"nz","hzp":"hz","tsp":"n4","hxp":"n5"}
const PAIRS=[["nzp","yp"],["hzp","xk"],["tsp","hxp"],["hxp","mp"]]
var s
var checks=0
var errors=0

func check(ok,label):
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",label)

func voyage(year,src,dst):
	var side=s.eras.owners[year][src]
	s.reset(side,year,true)
	var p=s.by_id[src]
	var d=s.by_id[dst]
	var c=s.cities[p]
	var goal=s.cities[d]
	goal.side=side
	s.sight.refresh(s)
	var route=s.ferry(p,d)
	# Xiakou's near berth has no open landing hex. Use the other berth for both directions.
	var shortest=s.river.route(p,d)
	check(d in s.destinations(p) and shortest and route.size()==shortest.size()+int("xk" in [src,dst]),src+" route "+dst)
	check(s.war.shore(s,d,route[-2])>=0,"siege shore "+dst)
	for i in range(1,route.size()-1):
		check(s.river.water.are_points_connected(route[i-1],route[i]),"river edge")
	var reverse=s.ferry(d,p)
	reverse.pop_back()
	reverse.reverse()
	check(reverse==route.slice(0,-1),src+" reverse")
	var base=s.cities[s.by_id[s.cfg.starts[side].capital]]
	var a=s.armies[s.spawn(p,[base.pool.pop_back()],1000,side,"普通步兵",1000)]
	a.mix=[1000,0,0,0,0,0,0]
	c.ships=0
	check(not s.travel([a.id],d),"no ship")
	var gold=s.economy.funds[side]
	check(s.port_action(c,"造船",[]) and c.ships==1 and s.economy.funds[side]==gold-s.economy.ship(c),"ship")
	check(s.travel([a.id],d) and a.voyage==route and a.port==p and c.ships==0,"launch "+src)
	var seen=[]
	for i in 1200:
		if not a.voyage:break
		s.play_step(.125,"player")
		if not s.points(a) and a.voyage:s.state.day+=1
		if a.get("trail",[]):seen=a.trail.duplicate()
	check(seen==route.slice(0,-1),"water "+src+" "+dst)
	check(a.p==d and a.port<0 and s.points(a)==0,"ashore "+dst)
	# Automatic freight may prefer land on a short leg. Verify water links independently.
	var f=s.freight
	var path=f.route(s,side,p,d)
	check(path and path.back()==d and path.any(func(q):return q>=f.SEA),"freight path")
	check(f.graph.are_points_connected(p,f.SEA+route.front()),"freight berth")
	var stock=goal.grain
	var id=f.dispatch(s,side,p,d,[0,0,0,0,1000])
	check(id>=0,"freight dispatch")
	if id>=0:
		var wagon=f.find(s,id)
		var actual=1000
		for i in 30:
			if not f.find(s,id):break
			actual-=f.loss(actual)
			f.advance(s)
		check(goal.grain==stock+actual,"cargo "+src+" to "+dst)
	print("SAIL ",year," ",src," -> ",dst," water=",seen.size()," freight_sea=",path.any(func(q):return q>=f.SEA))

func migration(path):
	var old=FileAccess.open(path,FileAccess.READ).get_var(false)
	check(old.cities.size()==77,"old format")
	if not s.load_game(path):
		check(false,"load old")
		return
	check(s.cities.size()==81 and s.state.day==old.day and s.state.funds==old.funds,"state")
	check(s.armies.size()==old.armies.size() and s.heroes.size()==old.heroes.size(),"rosters")
	for p in old.cities:
		var c=old.cities[p]
		check(s.cities[p].side==c.side and s.cities[p].guard==c.guard and s.cities[p].grain==c.grain,"unchanged "+c.id)
	var titles=[]
	for id in PORTS:
		var c=s.cities[s.by_id[id]]
		check(c.side==old.cities[s.by_id[PORTS[id]]].side and c.ships==2 and not c.pool,"inherit "+id)
		titles.append([c.title,c.side])
	print("MIGRATE ",s.state.era," day=",s.state.day," ",titles)
	var dock=s.cities[s.by_id.hzp]
	var next=s.cfg.starts.keys().filter(func(x):return x!=dock.side and x not in s.state.defeated)
	if next:dock.side=next.front()
	dock.ships=5
	dock.grain=321
	var copy="user://post-port-test.save"
	check(s.save_game(copy) and s.load_game(copy),"round trip")
	var restored=s.cities[dock.p]
	check(restored.side==dock.side and restored.ships==5 and restored.grain==321,"do not reset port")

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	var args=OS.get_cmdline_user_args()
	var write=args.has("write")
	for year in ["legacy","190","196","228"]:
		var file="user://pre-ports-"+year+".save"
		if write:
			s.reset("wei" if year in ["legacy","228"] else "ma",year,true)
			s.cities[s.by_id.hz].side=s.player
			check(s.cities.size()==77 and s.save_game(file),"fixture")
			continue
		if args.has("read"):migration(file)
		for side in s.eras.campaigns[year].starts:
			s.reset(side,year)
			check(s.cities.size()==81,"sites")
			for id in PORTS:
				var p=s.by_id[id]
				var home=s.by_id[PORTS[id]]
				check(s.cities[p].side==s.cities[home].side and s.cities[p].ships==2,"owner "+id)
				check(s.path(home,p) and s.path(p,home) and p not in s.river.opposite,"land "+id)
				check(s.river.berths[p].front() in s.links[p],"adjacent "+id)
			check(s.save_game("user://port-opening.save") and s.load_game("user://port-opening.save"),"opening")
		for pair in PAIRS:
			voyage(year,pair[0],pair[1])
			voyage(year,pair[1],pair[0])
	if args.size()>1:migration(args[1])
	print("PORTS checks=",checks," errors=",errors)
	quit(int(errors>0))
