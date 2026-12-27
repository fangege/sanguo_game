extends SceneTree
var g
var tests
var checks=0
var failed=0
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func press(key):
	await tests.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			tests.click(g,row[0].get_center())
			return
	check(false,"missing "+key)
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	tests=load("res://game/controls_test.gd").new()
	var s=g.sim
	var f=s.freight
	var h=s.home()
	var dp=-1
	for d in s.cities.values():
		if d.title=="广陵":dp=d.p
	var a=s.cities[h]
	var b=s.cities[dp]
	var ec=s.economy
	var gates=s.cities.values().filter(func(c):return c.type=="gate")
	var ports=s.cities.values().filter(func(c):return c.type=="port")
	check(gates and ports,"sites exist")
	check(ec.limits(ports.front()).crop>0 and ec.limits(a).coin>0,"port and city output unchanged")
	var initial={}
	for c in gates:
		c.guard=500
		c.material=[15,20,30]
		c.grain=9000
		initial[c.p]=c.pop
	for i in 12:
		var books=ec.close_books(s)
		for c in gates:
			var l=books[c.p]
			check(l.coin==0 and l.crop==0 and l.gold<=0 and l.food<0,"gross and net "+c.title)
			ec.collect(s,c,l)
	for c in gates:
		var forecast=ec.forecast(s,c)
		check(forecast.net==0 and forecast.men==0 and forecast.growth==0 and forecast.rate==0 and c.guard==500 and initial[c.p]==c.pop,c.title+" growth")
		check(c.material==[15,20,30] and c.grain<9000 and c.grain>0,c.title+" deductions")
		print("GATE ",c.title," food 9000 -> ",c.grain," men ",c.guard," raw ",c.material)
	var depot=gates.front()
	depot.side=s.player
	g.city_id=depot.p
	g.panel="城池"
	await tests.draw(g)
	g.panel=""
	ec.funds[s.player]=20000
	var loaded=f.dispatch(s,s.player,depot.p,-1,[0,0,0,500,1000])
	check(loaded>0 and f.transfer(s,loaded,[0,0,0,500,1000]) and depot.guard==500,"gate manual resupply")
	check(not s.arrivals(),"manual stock not an arrival")
	depot.grain=0
	var deficit=ec.close_books(s)[depot.p]
	ec.collect(s,depot,deficit)
	check(deficit.shortage and depot.guard<500 and depot.grain==0,"attrition")
	g.begin("wei","228")
	a=s.cities[h]
	b=s.cities[dp]
	a.grain=20000
	b.grain=0
	ec.funds[s.player]=20000
	var first=f.dispatch(s,s.player,h,dp,[0,0,0,0,1000])
	var second=f.dispatch(s,s.player,h,dp,[0,0,0,0,1000],false)
	var days=f.estimate(h,f.find(s,first).path,[0,0,0,0,1000]).days
	for i in days:
		s.daily()
		if i<days-1:check(not s.arrivals(),"no premature arrival")
	check(not f.find(s,first) and f.parked(s,f.find(s,second)),"auto and parked")
	check(s.arrivals().size()==2,"group deliveries")
	check(s.save_game("user://arrivals.sav") and s.load_game("user://arrivals.sav") and s.arrivals().size()==2,"save unread")
	await press("抵达速报")
	check(g.panel=="军务" and g.turns.tab==4 and g.turns.agenda.size()==2 and not s.arrivals(),"open list")
	await press("定位/0")
	check(not g.panel and g.focus==s.point(dp) and g.carts.active(g) and g.carts.selected.id==second,"jump parked")
	check(s.save_game("user://seen.sav") and s.load_game("user://seen.sav") and not s.arrivals(),"seen stays seen")
	g.action("军务")
	await press("分类/4")
	await press("定位/1")
	check(not g.panel and g.focus==s.point(dp) and not g.carts.active(g),"jump after unload")
	var t=f.find(s,second)
	t.auto_store=true
	t.retry=true
	f.advance(s)
	check(not f.find(s,second) and not s.arrivals(),"no repeat on retry")
	g.begin("wei","228")
	a=s.cities[h]
	var u=s.armies[0]
	s.stop(u)
	u.p=h
	u.pos=s.point(h)
	var target=-1
	for q in s.links[h]:
		if s.legal(q) and not s.hostile(q) and q not in s.cities and not s.occupied(u,q):
			target=q
			break
	check(target>=0 and s.command(u,target),"land march")
	for i in 200:
		if not u.path:break
		s.play_step(.125,"player")
	check(u.p==target and s.arrivals().size()==1,"field army arrived")
	check(s.command(u,h,false,"入城"),"enter")
	for i in 200:
		if not u.path:break
		s.play_step(.125,"player")
	check(s.stationed(u) and s.arrivals().size()==2 and s.arrivals()[0].body.contains(a.title),"station army")
	var lone=a.pool.pop_back()
	var courier=s.spawn(h,[lone],0,s.player,"普通步兵",100)
	s.armies[courier].mode="入城"
	s.arrive(s.armies[courier])
	check(courier not in s.armies and s.arrivals().size()==3 and s.arrivals()[0].body.contains(lone),"officer auto settle")
	s.daily()
	check(s.arrivals().size()==3,"player arrivals visible after settlement")
	await press("收起抵达")
	check(not s.arrivals() and s.arrivals(false).size()==3,"dismiss keeps history")
	s.daily()
	check(not s.arrivals(),"no stale alert")
	g.begin("wei","228")
	var unit=s.armies[0]
	unit.p=h
	unit.pos=s.point(h)
	s.stop(unit)
	unit.mode="跟随"
	s.arrive(unit)
	check(not s.arrivals(),"following not arrival")
	unit.mode="行军"
	unit.queue=[[target,"行军",-1]]
	s.arrive(unit)
	check(not s.arrivals() and unit.path,"no waypoint alert")
	for i in 200:
		if not unit.path:break
		s.play_step(.125,"player")
	print("WAYPOINT ",unit.p," expected ",target," left ",unit.path," actual ",s.arrivals())
	check(s.arrivals().size()==1 and unit.p==target,"only final waypoint")
	s.read_arrivals()
	var enemy=s.cities.values().filter(func(c):return c.side!=s.player and c.type=="city").front()
	unit.men=20000
	unit.grain=30000
	# Put the fixture at the destination approach before testing the notice.
	unit.p=s.links[enemy.p].filter(func(q):return s.war.land_edge(s,q,enemy.p) and q not in s.cities)[0]
	unit.pos=s.point(unit.p)
	s.war.start(s,unit,enemy)
	check(s.arrivals().size()==1 and s.arrivals()[0].p==enemy.p,"siege reached")
	g.begin("wei","228")
	s.cities[h].grain=20000
	var cart=f.dispatch(s,s.player,h,-1,[0,0,0,0,1000])
	check(f.order(s,cart,target),"field cart order")
	for i in 200:
		if not f.marching(s):break
		s.play_step(.125,"player")
	check(s.arrivals().size()==1 and s.arrivals()[0].p==target and s.arrivals()[0].cart_id==cart,"field cart")
	await press("抵达速报")
	await press("定位/0")
	check(g.focus==s.point(target) and g.carts.active(g),"field cart jump")
	g.begin("wei","228")
	unit=s.armies[0]
	var shore=-1
	var water=-1
	for p in s.river.ports:
		if s.river.owner(s,p)!=s.player or s.hostile(p) or s.occupied(unit,p):continue
		if not s.river.berths[p]:continue
		shore=p
		water=s.river.berths[p][0]
		break
	check(shore in s.river.ports,"owned port")
	if shore in s.cities:s.cities[shore].ships=1
	unit.p=shore
	unit.pos=s.point(shore)
	check(s.river.launch(s,unit,water),"launch")
	for i in 200:
		if not unit.voyage:break
		s.play_step(.125,"player")
	check(unit.p==water and s.arrivals().size()==1,"water stop")
	check(s.river.launch(s,unit,shore),"return bank")
	for i in 200:
		if not unit.voyage:break
		s.play_step(.125,"player")
	check(unit.p==shore and unit.port<0 and s.arrivals().size()==2,"landing once")
	g.begin("wei","228")
	s.cities[h].grain=20000
	b=s.cities[dp]
	b.grain=f.limits(s,b)[4]-150
	first=f.dispatch(s,s.player,h,dp,[0,0,0,0,1000])
	for i in days:f.advance(s)
	t=f.find(s,first)
	check(t and t.cargo[4]==850 and s.arrivals().size()==1,"partial storage arrives")
	b.grain-=300
	f.advance(s)
	check(t.cargo[4]==550 and s.arrivals().size()==1,"no second notice on retry")
	s.read_arrivals()
	b.grain-=1000
	f.advance(s)
	check(not f.find(s,first) and not s.arrivals(),"retry retires quietly")
	g.begin("wei","228")
	for a1 in s.armies.values():a1.camp=true
	s.arrival(h,"抵达测试")
	g.turns.start(g,true)
	g.turns.fast=true
	for i in 400:
		if not g.turns.active or s.event:break
		g.turns.advance(g,.2)
	check(not g.turns.active and s.state.day==1 and s.arrivals().size()==1,"stop consecutive turns")
	print("SENTRY checks=",checks," failures=",failed," gates=",gates.size())
	quit(1 if failed else 0)
