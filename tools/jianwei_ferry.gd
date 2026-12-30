extends SceneTree
# Exercise real orders on the campaign graph. No direct placement after departure.
var s
var checks=0
var failed=0
var north
var south
var water
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func setup(year,ai=false,fog=false):
	var x="shu" if year=="228" else "ma"
	var y="wei" if year=="228" else "zhang" if year=="196" else "yan"
	s.reset(y if ai else x,year,true,fog)
	check(x in s.cfg.starts and y in s.cfg.starts,"sides "+year)
	for id in ["cd","ja","jz","nz","yp"]:
		s.cities[s.by_id[id]].side=x
		s.cities[s.by_id[id]].grain=5000
	s.sight.refresh(s)
	return [x,y]

func unit(p,x):
	var c=s.cities[p]
	var a=s.armies[s.spawn(p,[c.pool.pop_back()],6000,x,"普通步兵",25000)]
	a.mix=[6000,0,0,0,0,0,0]
	return a

func travel(a,d,ai):
	var afloat=false
	var landed=false
	var seen_water=false
	for i in 800:
		if a.has("block"):break
		if ai:s.regent.move(s,a,.125)
		else:s.play_step(.125,"player")
		if s.event:
			if s.event.kind=="宣战":s.answer_conflict(true)
			else:break
		if a.port>=0:
			afloat=true
			if a.pos.distance_to(s.point(water))<.1:seen_water=true
			if a.has("block"):check(false,"offshore blockade")
		if a.get("landed",-1)==s.state.day:
			check(a.port<0 and a.p in [north,south] and not a.has("block"),"landing")
			check(s.points(a)==0,"AP")
			landed=true
			s.state.day+=1
		elif not ai and s.points(a)==0:s.state.day+=1
	check(afloat and seen_water and landed,"crossing")
	check(a.get("block",-1)==d and s.war.positioned(s,a,d) and s.war.current(s,s.cities[d])==a,"land siege")
	check(a.get("elapsed",-1)==0 and a.get("arrival",false),"arrival not counted")
	print("MARCH ",s.state.era," AI=",ai," fog=",s.state.fog," target=",s.cities[d].title," position=",a.p," mode=",a.mode)

func march(year,ai,reverse,fog):
	var pair=setup(year,ai,fog)
	var p=s.by_id.ja if reverse else s.by_id.cd
	var d=s.by_id.cd if reverse else s.by_id.ja
	s.cities[d].side=pair[1]
	var a=unit(p,pair[0])
	s.sight.refresh(s)
	if ai:
		a.objective=d
		a.path=s.path(p,d,a.side,a.mix)
	else:check(s.command(a,d,false,"攻城"),"command")
	check(north in a.path and south in a.path and a.path.back()==d,"paired public banks")
	travel(a,d,ai)
	if not reverse:check(a.p==south,"east shore")

func coast(year):
	var x=setup(year)[0]
	var east=s.idx([35,27])
	var route=s.path(south,east,x)
	check(east in route,"south bank route")
	for coord in [[31,29],[32,29],[33,28]]:
		var p=s.idx(coord)
		check(s.legal(p) and p in route and p in s.land.owner,"district "+str(coord))
	var last=south
	for p in route:
		check(s.war.land_edge(s,last,p),"no shortcut")
		last=p
	check(s.path(east,south,x).size()>0,"reverse south bank")
	check(not s.legal(s.idx([33,29])) and not s.legal(s.idx([31,28])) and not s.legal(s.idx([4,33])),"barriers")
	for p in [north,south]:
		check(s.river.public_bank(s,p) and p not in s.cities and p not in s.state.fords,"public")
		check(water in s.links[p] and s.river.water.has_point(water),"water neighbour")
	check(s.river.opposite[north]==south and s.river.opposite[south]==north,"opposites")
	# The northern approach runs through Zitong territory. A hostile
	# district must continue to block automatic supply (but not an army).
	if year in ["190","196"]:
		check(not s.freight.route(s,x,s.by_id.jz,s.by_id.nz),"enemy district")
	s.cities[s.by_id.zt].side=x
	for pair in [[s.by_id.cd,s.by_id.ja],[s.by_id.ja,s.by_id.cd],[s.by_id.jz,s.by_id.nz],[s.by_id.nz,s.by_id.jz]]:
		var path=s.freight.route(s,x,pair[0],pair[1])
		check(water+2*s.freight.SEA in path,"supply "+str(pair))
		var goal=s.cities[pair[1]]
		var stock=goal.grain
		var id=s.freight.dispatch(s,x,pair[0],pair[1],[0,0,0,0,1000])
		check(id>=0,"dispatch")
		if id<0:continue
		var cart=s.freight.find(s,id)
		for k in 40:
			if not cart.path:break
			cart.left=s.freight.AP
			s.freight.step(s,cart)
		check(goal.grain==stock+1000,"cargo")
	check(s.path(s.by_id.yp,s.by_id.ja,x).size()>0,"Yufu")
	var force=unit(s.by_id.ja,x)
	for dest in [east,south]:
		check(s.command(force,dest),"walk")
		for tick in 650:
			if force.p==dest:break
			s.play_step(.125,"player")
			if not s.points(force):s.state.day+=1
		check(force.p==dest and force.port<0,"walk south in both directions")

func detour(year):
	var pair=setup(year)
	var p=s.by_id.yp
	var d=s.by_id.ja
	s.cities[d].side=pair[1]
	var a=unit(p,pair[0])
	var foe=unit(d,pair[1])
	foe.p=north
	foe.pos=s.point(north)
	check(s.command(a,d,false,"攻城"),"Yufu order")
	check(a.path and a.path[0]==s.idx([35,27]) and north not in a.path and s.edge(p,a.path[0]) in s.crossings,"Yufu ferry")
	var walked=[]
	for i in 900:
		if a.has("block"):break
		s.play_step(.125,"player")
		if s.event and s.event.kind=="宣战":s.answer_conflict(true)
		if a.port<0:walked.append(a.p)
		if not s.points(a):s.state.day+=1
	for xy in [[33,28],[32,29],[31,29]]:
		check(s.idx(xy) in walked,"detour passes "+str(xy))
	check(a.get("block",-1)==d and s.war.positioned(s,a,d),"detour siege")
	print("DETOUR ",year," target=",s.cities[d].title," mode=",a.mode)

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	north=s.idx([27,26])
	south=s.idx([28,28])
	water=s.idx([27,27])
	for year in ["190","196","228"]:
		coast(year)
		detour(year)
		for ai in [false,true]:
			for reverse in [false,true]:
				for fog in [false,true]:march(year,ai,reverse,fog)
	print("FERRY checks=",checks," failed=",failed)
	quit(int(failed>0))
