extends SceneTree
var s
var fails=0
var checks=0
func check(ok,label):
	checks+=1
	if not ok:
		fails+=1
		print("FAIL ",label)
func army(p,side,men=1500):
	var c=s.cities[s.by_id[s.cfg.starts[side].capital]]
	var a=s.armies[s.spawn(p,[c.pool.front()],men,side,"普通步兵",80000)]
	a.mix=[men,0,0,0,0,0,0]
	s.heroes[c.pool.front()].erase("march_day")
	return a
func audit():
	var f=s.freight
	f.build(s)
	var free=0
	var paired=0
	for p in s.river.opposite:
		var q=s.river.opposite[p]
		var w=s.crossings[s.edge(p,q)]
		var node=w+2*f.SEA
		check(s.river.opposite[q]==p and s.passage(p,q)==[w,q],"pair")
		check(p not in s.state.fords,"no post")
		check(f.graph.weights[p].has(node) and f.graph.weights[node].has(q) and f.graph.weights[node].size()==2,"isolated shuttle")
		if p in s.cities:continue
		free+=1
		check(s.river.owner(s,p)=="" and not s.hostile(p),"neutral")
		var a=army(p,s.player)
		check(not s.command(a,w) and not a.voyage and a.port<0,"no launching to channel")
		check(not s.river.launch(s,a,s.by_id["bp"]),"no direct voyage")
		if q not in s.cities:
			paired+=1
			check(s.command(a,q) and a.path==[q],"direct crossing")
			for i in 95:
				s.play_step(.125,"player")
				if a.p==q or s.event:break
			check(not s.event and a.p==q and a.port<0 and s.points(a)==0,"free landing with AP reset "+str(p))
			check(f.route(s,s.player,p,q,true,true)==[node,q],"cart across")
		s.armies.clear()
	for p in f.graph.weights:
		if p>=f.SEA:continue
		for q in f.graph.weights[p]:
			if q>=f.SEA and q<2*f.SEA:check(p in s.river.ports,"long launch from port")
	for p in s.river.water.get_point_ids():
		for q in f.graph.weights[f.SEA+p]:
			if q<f.SEA:check(q in s.river.ports,"long landing at port")
			else:check(q<2*f.SEA,"no shortcut")
	check(free==28 and s.state.fords.size()==13 and s.river.ports.size()==23,"ports and banks")
	print("MAP ",s.state.era," public=",free," free-directions=",paired," ports=",s.river.ports.size())
func engagements():
	var p=1382
	var q=1384
	for player in [true,false]:
		s.reset("ma","190")
		s.armies.clear()
		s.peace.engage(s,"ma","dong")
		var a=army(p,"ma" if player else "dong",3000)
		var b=army(q,"dong" if player else "ma")
		check(not s.freight.route(s,a.side,p,q,true,true),"guard stops freight")
		check(s.river.bank_label(s,q).contains(b.names[0]),"real troop label")
		if player:check(s.command(a,q),"attack")
		else:
			a.objective=q
			a.path=[q]
		for i in 120:
			if player:s.play_step(.125,"player")
			else:s.regent.move(s,a,.125)
			if s.event:break
		check(s.event.get("kind")=="提示" and s.event.f==(b.id if player else a.id) and s.event.other==(1500 if player else 3000),"real combat")
		if s.event.get("kind")=="提示":s.resolve()
		check(not (a.id in s.armies and b.id in s.armies and a.p==b.p and a.port<0 and b.port<0),"separate after combat")
		check(q not in s.state.fords and not s.river.owner(s,q),"victory grants no land")
func voyages():
	s.reset("ma","190")
	s.armies.clear()
	var p=s.by_id["mp"]
	var q=s.by_id["bp"]
	var c=s.cities[p]
	c.side="ma"
	c.ships=0
	s.cities[q].side="ma"
	var a=army(p,"ma")
	var water=s.river.berths[p][0]
	check(not s.command(a,water),"need ship")
	c.ships=1
	check(s.command(a,water) and c.ships==0,"pay once")
	for i in 80:
		s.play_step(.125,"player")
		if not a.voyage:break
	check(a.port==p and not s.command(a,1320),"no distant ordinary landing")
	check(s.command(a,q) and c.ships==0,"continue to port")
	var f=s.freight
	var path=f.route(s,"ma",p,q,true,true)
	check(path.any(func(n):return n>=f.SEA and n<2*f.SEA),"port freight")
func patrol():
	s.reset("ma","190")
	s.armies.clear()
	var r=s.economy.rules.ai
	var side="dong"
	var c=s.cities[s.by_id[s.cfg.starts[side].capital]]
	c.guard=6500
	c.grain=50000
	s.corps.refresh(c)
	s.economy.funds[side]=90000
	var gold=s.economy.funds[side]
	var post=-1
	for p in s.river.opposite:
		if not s.river.public_bank(s,p):continue
		var far=s.river.opposite[p]
		var d=s.point(c.p).distance_to(s.point(p))
		if d>=s.point(c.p).distance_to(s.point(far)) or d>6*s.STEP:continue
		var path=s.path(c.p,p,side)
		if path and path.size()<=7 and not path.any(func(q):return q in s.river.opposite and q!=p):
			post=p
			break
	check(post>=0,"scenario")
	if post<0:return
	var intruder=army(s.river.opposite[post],"ma",1700)
	check(not s.regent.ford_watch(s,side,r,5000),"peace")
	s.peace.engage(s,side,"ma")
	var before={}
	for town in s.cities.values():before[town.p]=[town.guard,town.grain,town.gov]
	check(not s.regent.ford_watch(s,side,r,0),"budget")
	var ok=s.regent.ford_watch(s,side,r,5000)
	check(ok,"dispatch "+str(post))
	if not ok:return
	var a=s.armies.values().filter(func(b):return b.has("ford_watch"))[0]
	var origin=s.cities[a.origin]
	var initial=before[a.origin]
	check(a.p==origin.p and a.path and a.ford_watch==a.path.back(),"depart on foot")
	check(origin.guard+a.men==initial[0] and origin.grain+a.grain==initial[1] and s.economy.funds[side]==gold,"troops and food conserved, no second training fee")
	check(a.names[0] not in origin.pool and initial[2]==origin.gov,"leave governor")
	check(not s.regent.ford_watch(s,side,r,5000),"no double dispatch")
	for i in 380:
		s.regent.move(s,a,.125)
		if not a.path or s.event:break
	check(a.p==a.ford_watch and a.mode=="驻守渡口" and not s.event,"hold")
	print("GUARD ",origin.title," -> ",s.river.docks[a.ford_watch]," men=",a.men," grain=",a.grain)
	s.armies.erase(intruder.id)
	s.state.day+=2
	s.regent.ford_watch(s,side,r,5000)
	check(not a.has("ford_watch") and a.get("returning",false) and a.path,"withdraw")
	for i in 420:
		s.regent.move(s,a,.125)
		if not s.armies.has(a.id) or not a.path:break
	check(not s.armies.has(a.id) or s.stationed(a),"returned")
func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	for y in ["190","196","228"]:
		s.reset("wei" if y=="228" else "ma",y)
		s.armies.clear()
		audit()
	engagements()
	voyages()
	patrol()
	print("BANKS checks=",checks," failed=",fails)
	quit(1 if fails else 0)
