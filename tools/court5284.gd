extends SceneTree
var ui=preload("res://game/controls_test.gd").new()
var g
func _initialize():go.call_deferred()
func press(key):
	await ui.draw(g)
	ui.hit_button(g,key)
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	var s=g.sim
	var e=s.economy
	var t=e.court
	var side="wei"
	g.begin(side,"228")
	assert(s.load_game("user://old5284.sav"))
	assert(t.appointments(s,side)=={"丞相":s.state.fixture[0],"太尉":s.state.fixture[1]})
	print("PASS migration ",t.appointments(s,side))
	g.begin(side,"228")
	var c=s.cities[s.home()]
	var a=s.armies[0]
	var n=c.pool[0]
	var m=a.names[0]
	var start=s.recruits.balance(s,side).salary
	assert(not t.appointments(s,side))
	await press("中枢任免")
	for role in t.JOBS:
		await press(role)
		await ui.draw(g)
		var btn=g.hud.buttons.filter(func(b):return b[1].begins_with("授职/"))[0]
		ui.hit_button(g,btn[1])
		assert(t.appointments(s,side).has(role))
		await press("卸任")
		assert(not t.appointments(s,side))
	await press("关闭")
	print("PASS all appointment tabs and buttons")
	assert(e.govern(s,c,n))
	assert(t.appoint(s,side,"丞相",n))
	assert(not t.appoint(s,side,"太尉",n))
	assert(t.appoint(s,side,"太尉",m))
	assert(s.recruits.balance(s,side).salary==start+1520)
	assert(t.appoint(s,side,"司空",c.pool[1]))
	assert(t.appoint(s,side,"司徒",c.pool[2]))
	assert(s.recruits.balance(s,side).salary==start+2640)
	var posts=t.appointments(s,side)
	assert(s.save_game("user://new5284.sav") and s.load_game("user://new5284.sav"))
	assert(posts==t.appointments(s,side))
	c=s.cities[s.home()]
	a=s.armies[0]
	assert(t.appoint(s,side,"丞相",s.armies[1].names[0]))
	assert(s.recruits.balance(s,side).salary==start+2800)
	assert(t.appoint(s,side,"丞相",n))
	s.heroes[m].injury=1
	assert(t.rate(s,side).military==0. and s.recruits.balance(s,side).salary==start+2640)
	s.heroes[m].injury=0
	for person in posts.values():
		for key in ["politics","war","wit","lead","charm"]:s.heroes[person][key]=110
	var base=e.raw_ledger(s,c,t.rate(s,side,{}))
	var l=e.raw_ledger(s,c)
	var r=t.rate(s,side)
	assert(is_equal_approx(r.morale,5.) and is_equal_approx(r.birth,.25) and is_equal_approx(r.training,.15))
	assert(l.coin==roundi(base.coin*1.15) and l.crop==roundi(base.crop*1.10))
	assert(l.pay==roundi(base.pay*.85) and l.mouths==base.mouths)
	assert(l.army==roundi(base.army*.90))
	assert(e.ration(a,s)==roundi(e.upkeep(a.men,a.mix,e.FOOD,e.rate(s,a))*.90))
	assert(e.provisions(1000,[1000,0,0,0,0,0,0],r.rations)==1350)
	assert(is_equal_approx(l.birth_factor/base.birth_factor,1.25) and is_equal_approx(l.training,1.15))
	var raw=s.corps.output(c,l.bonus)
	var produced=s.corps.output(c,l.bonus,l.resources)
	assert(produced==[roundi(raw[0]*1.15),roundi(raw[1]*1.2),roundi(raw[2]*1.2)])
	assert(s.Works.price(s,c,1)==800 and s.Works.price(s,c,2)==2400 and s.Works.price(s,c,3)==4800)
	var gold=e.funds[side]
	assert(s.Works.order(s,c,side,"城墙"))
	assert(e.funds[side]==gold-800)
	var hp=e.limits(c).wall-30
	c.wall=hp
	for i in 2:
		var b=e.accounts(s,side)[c.p]
		b.shortage=false
		b.unpaid=false
		e.collect(s,c,b)
	assert(c.wall==hp+13)
	print("PASS salary, roles, save, injury, tax, harvest, army, provisions, materials, growth, building, wall")
	s.heroes[n].status="被俘"
	t.clean(s)
	assert(not t.appointments(s,side).has("丞相"))
	t.revoke(s,m)
	assert(not t.appointments(s,side).has("太尉"))
	g.begin("cao","190")
	var poor=s.cities[s.home()].pool[0]
	assert(not t.appoint(s,s.player,"太尉",poor))
	g.begin("shu","228")
	n=s.armies[0].names[0]
	s.heroes[n].lead=88
	s.heroes[n].war=98
	assert(t.appoint(s,"shu","太尉",n))
	var enemy=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var officer=enemy.pool.back()
	s.heroes[officer].lead=80
	s.heroes[officer].war=80
	assert(t.appoint(s,"wei","太尉",officer))
	var uid=s.spawn(enemy.p,[enemy.pool.pop_back()],160,"wei","普通步兵",200)
	s.contact(s.armies[0],enemy.p,uid)
	s.event.aids=[]
	await press("六角战场")
	await ui.draw(g)
	var b=g.rts.b
	assert(is_equal_approx(b.marshal(0),4.5) and is_equal_approx(b.marshal(1),4.))
	assert(b.morale(0,{})==Vector2(4.5,4.5))
	assert(b.morale(1,{})==Vector2(4.,4.))
	for step in 2000:
		if b.winner>=0:break
		b.brain.step(b)
	assert(b.winner>=0)
	g.rts.command("完成")
	assert(s.event.kind=="战报")
	print("PASS captures, low income, both sides in live hex and settlement")
	g.queue_free()
	await create_timer(.2).timeout
	quit()
