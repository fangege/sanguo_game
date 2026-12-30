extends SceneTree
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		failures+=1
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	var s=g.sim
	var t=g.turns
	var e=s.economy
	var a=s.my_units()[0]
	var h=s.home()
	var c=s.cities[h]
	s.rng.seed=1234
	a.grain=roundi(e.ration(a,s)*1.5)
	t.fast=true
	for i in 5:
		var day=s.state.day
		t.start(g,true)
		for j in 500:
			if not t.active or s.event:break
			t.advance(g,.2)
		print("TURN ",s.state.day," ",g.panel," ",a.grain," ",a.get("empty_days",0))
		check(s.state.day==day+1 and not t.active and g.panel=="军粮告急","actual turn "+str(i))
		check(t.low_food.any(func(row):return row.id==a.id and row.stock==a.grain),"exact")
		g.action("关闭")
		if s.event or a.get("empty_days",0)>=2:break
	check(a.get("empty_days",0)==2,"second dry turn")
	s.reset("wei","228")
	c=s.cities[h]
	var rival=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var p=s.links[h].filter(func(q):return q not in s.cities and s.war.land_edge(s,q,h)).front()
	var enemy=s.armies[s.spawn(p,[rival.pool.pop_back()],6000,"shu","普通步兵",9000)]
	var defender=s.my_units()[0]
	defender.p=h
	defender.pos=s.point(h)
	defender.station=h
	defender.grain=0
	c.guard=2000
	s.corps.sync(c)
	s.war.start(s,enemy,c)
	check(s.war.current(s,c)==enemy,"setup siege")
	c.siege_food=s.war.consumption(s,c)*2+1
	check(not t.food_checks(s).any(func(r):return r.id==defender.id),"plenty")
	c.siege_food-=1
	check(t.food_checks(s).any(func(r):return r.id==defender.id and r.source.ends_with("守粮")),"low siege")
	c.siege_food=0
	check(t.food_checks(s).any(func(r):return r.id==defender.id and not r.stock),"empty siege")
	s.reset("wei","228")
	var minister=s.cities[h].pool[0]
	check(e.court.appoint(s,"wei","丞相",minister),"promote")
	var b=s.recruits.balance(s,"wei")
	var funds=e.funds.wei
	e.close_books(s)
	check(e.funds.wei==funds+b.net,"actual settlement")
	s.heroes[minister].status="被俘"
	e.court.clean(s)
	check(not e.court.appointments(s,"wei"),"remove captive")
	s.heroes[minister].status="在役"
	check(not e.court.appointments(s,"wei"),"no resurrection")
	print("ALARMS checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
