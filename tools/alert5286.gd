extends SceneTree
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		failures+=1

func _initialize():go.call_deferred()

func besiege(s,c,n):
	var base=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var p=s.links[c.p].filter(func(q):return s.legal(q) and q not in s.cities and s.war.land_edge(s,q,c.p) and s.enemy(q)<0)[0]
	var people=s.cities.values().filter(func(v):return v.side==base.side and v.pool.size()>0)
	var a=s.armies[s.spawn(p,[people[0].pool.pop_back()],8000,base.side,"普通步兵",90000)]
	a.mix=[8000,0,0,0,0,0,0]
	c.level=n
	c.wall=s.war.WALL[n-1]
	c.guard=500
	c.grain=50000
	s.corps.sync(c)
	s.war.start(s,a,c)
	return a

func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	var controls=load("res://game/controls_test.gd").new()
	var s=g.sim
	var t=g.turns
	g.panel=""
	var c=s.cities[s.home()]
	var a=besiege(s,c,3)
	check(a.need==3 and not t.offer_defense(g),"three turns")
	s.war.tick(s)
	check(a.elapsed==0,"arrival")
	s.state.day+=1
	s.war.tick(s)
	check(s.war.remaining(a)==2,"tick 2")
	g.panel="处置俘将"
	check(not t.offer_defense(g),"defer")
	g.panel=""
	s.state.food_alert_day=s.state.day
	t.advance(g,.02)
	check(g.panel=="守城告急" and t.defenses.size()==1 and t.defenses[0].days==2,"two")
	check(s.state.has("food_alert_day"),"food still queued")
	await controls.draw(g)
	check(g.hud.buttons.any(func(row):return row[1]=="查围/"+str(c.p)),"locate button")
	g.action("查围/"+str(c.p))
	check(not g.panel and g.focus==s.point(c.p) and not t.offer_defense(g),"locate once")
	t.advance(g,.02)
	check(not s.state.has("food_alert_day"),"food resumed")
	g.panel=""
	s.state.day+=1
	s.war.tick(s)
	check(s.war.remaining(a)==1,"tick 1")
	t.start(g,true)
	check(not t.active and g.panel=="守城告急" and t.defenses[0].days==1,"one stops repeat")
	g.action("关闭")
	s.state.day+=1
	a.elapsed=a.need
	check(t.offer_defense(g) and t.defenses[0].days==0,"eligible")
	g.action("关闭")
	s.state.day+=1
	check(t.offer_defense(g),"continued blockade")
	g.action("关闭")
	s.war.cancel(s,a)
	s.state.day+=1
	check(not t.offer_defense(g) and not t.defenses,"cleared")
	g.begin("wei","228")
	g.panel=""
	s=g.sim
	t=g.turns
	var count=0
	for city in s.cities.values():
		if city.side!=s.player or city.type!="city":continue
		if not s.links[city.p].any(func(q):return s.legal(q) and q not in s.cities and s.war.land_edge(s,q,city.p) and s.enemy(q)<0):continue
		besiege(s,city,2 if count%2==0 else 1)
		count+=1
		if count>=8:break
	check(count==8 and t.offer_defense(g) and t.defenses.size()==8 and t.defenses[0].days==1,"sorted merged")
	await controls.draw(g)
	check(g.hud.buttons.filter(func(r):return r[1].begins_with("查围/")).size()==7,"first page")
	g.action("守后")
	await controls.draw(g)
	check(g.hud.buttons.filter(func(r):return r[1].begins_with("查围/")).size()==1,"second page")
	g.action("关闭")
	g.begin("wei","228")
	g.panel=""
	s=g.sim
	t=g.turns
	c=s.cities[s.home()]
	a=besiege(s,c,2)
	var file="user://alert.sav"
	check(s.save_game(file) and s.load_game(file),"pending save")
	check(t.offer_defense(g),"pending on reload")
	g.action("关闭")
	check(s.save_game(file) and s.load_game(file) and not t.offer_defense(g),"seen on reload")
	print("ALERT checks=",checks," failed=",failures)
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
