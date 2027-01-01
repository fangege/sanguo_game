extends SceneTree
var checks=0
var failures=0
const GRAIN=[0,0,0,0,3000]
# These unit tests call advance without changing the campaign month.
func at_fixed_rate(f,amount,age):
	for i in age:amount-=f.loss(amount)
	return amount
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var f=s.freight
	var h=s.home()
	var c=s.cities[h]
	c.grain=mini(35000,s.Works.storage(c))
	s.economy.funds.wei=50000
	var dest=s.cities.values().filter(func(city):return city.side=="wei" and city.p!=h and f.route(s,"wei",h,city.p)).front()
	var path="user://legacy52710.save"
	if OS.get_cmdline_user_args().has("baseline"):
		var key=f.dispatch(s,"wei",h,dest.p,GRAIN)
		check(key>0 and s.save_game(path),"save legacy")
		print("LEGACY saved ",key)
		quit(1 if failures else 0)
		return
	check(s.load_game(path),"load old save")
	var prev=s.state.convoys.front()
	check(not prev.has("recipient") and f.incoming(s,dest.p)[4]==f.remaining(3000,f.estimate(h,prev.path,GRAIN).days),"old reservation")
	check(f.redirect(s,prev.id,h) and not f.find(s,prev.id),"old cart return")
	c=s.cities[h]
	var rival=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var outside=s.links[rival.p].filter(func(p):return p not in s.cities and s.war.land_edge(s,p,rival.p) and f.route(s,"wei",h,p,false,true))
	check(outside.size()>0,"reachable siege")
	var a=s.armies[s.spawn(outside.front(),[c.pool.pop_back()],8000,"wei","普通步兵",10)]
	rival.guard=3000
	s.corps.sync(rival)
	s.war.start(s,a,rival)
	check(s.war.current(s,rival)==a,"active siege")
	var before=rival.siege_food
	var id=f.dispatch(s,"wei",h,-1,GRAIN,true,a.id)
	check(id>0,"send siege grain")
	var siege_cart=f.find(s,id)
	for i in 100:
		if not f.find(s,id):break
		f.advance(s)
	print("SIEGE ",c.title," to ",rival.title," ",a.grain)
	check(a.grain==10+at_fixed_rate(f,3000,siege_cart.age) and rival.siege_food==before and not f.find(s,id),"siege stores unchanged")
	check(s.war.current(s,rival)==a,"still besieging")
	s.war.clear(s,a)
	var b=s.cities[dest.p]
	var defender=s.armies[s.spawn(b.p,[c.pool.pop_back()],4500,"wei","普通步兵",800)]
	defender.station=b.p
	id=f.dispatch(s,"wei",h,-1,GRAIN,true,defender.id)
	var p=s.links[b.p].filter(func(q):return q not in s.cities and s.war.land_edge(s,q,b.p)).front()
	var enemy=s.armies[s.spawn(p,[rival.pool.pop_back()],5000,"shu","普通步兵",9000)]
	b.guard=2000
	s.corps.sync(b)
	s.war.start(s,enemy,b)
	check(s.war.current(s,b)==enemy,"city surrounded")
	var t=f.find(s,id)
	f.advance(s)
	check(t.path.is_empty() and t.cargo==[0,0,0,0,2850] and defender.grain==800 and t.status=="等待会合","blocked")
	check(f.dispatch(s,"wei",h,-1,GRAIN,true,defender.id)==-1,"block new dispatch")
	s.war.clear(s,enemy)
	s.armies.erase(enemy.id)
	for i in 100:
		if not f.find(s,id):break
		f.advance(s)
	check(defender.grain==800+at_fixed_rate(f,3000,t.age),"resume after relief")
	var node=-1
	for port in s.river.ports:
		if s.cities[port].side!="wei":continue
		for berth in s.river.berths[port]:
			if f.route(s,"wei",h,berth+f.SEA,false,true):
				node=berth
				break
		if node>=0:break
	check(node>=0,"water route")
	if node>=0:
		var previous=a.grain
		a.port=h
		a.pos=s.point(node)
		id=f.dispatch(s,"wei",h,-1,GRAIN,true,a.id)
		check(id>0 and f.find(s,id).dest==node+f.SEA,"ship waypoint")
		var boat=f.find(s,id)
		for i in 100:
			if not f.find(s,id):break
			f.advance(s)
		check(a.grain==previous+at_fixed_rate(f,3000,boat.age) and not f.find(s,id),"water delivery")
	print("ROUTES checks=",checks," failures=",failures)
	quit(1 if failures else 0)
