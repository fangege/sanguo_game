extends SceneTree
var checks=0
var failures=0
var g
var tests
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func press(key):
	await tests.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			tests.click(g,row[0].get_center())
			return
	check(false,"missing "+key+" in "+g.panel)
func place(s,a,p):
	a.p=p
	a.pos=s.point(p)
	a.erase("station")
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	tests=load("res://game/controls_test.gd").new()
	var s=g.sim
	var e=s.economy
	var t=g.turns
	var court=e.court
	var side=s.player
	var h=s.home()
	var c=s.cities[h]
	var b=s.recruits.balance(s,side)
	var a=s.my_units()[0]
	var other=s.my_units()[1]
	var uid=a.id
	var n=a.names.front()
	var gov=c.pool[0]
	check(e.scale.salary==40 and court.pay(s,n,"",{})==40 and court.pay(s,gov,gov,{})==200,"base")
	check(not court.appointments(s,side),"vacancies")
	await press("中枢任免")
	check(g.panel=="中枢任免","open")
	await tests.draw(g)
	for row in g.hud.buttons:
		if row[1].begins_with("授职/"):
			tests.click(g,row[0].get_center())
			break
	check(court.appointments(s,side).has("丞相"),"click appoint")
	await press("卸任")
	check(not court.appointments(s,side),"dismiss")
	await press("太尉")
	check(g.hud.council.job=="太尉","toggle")
	await press("关闭")
	check(not g.panel,"exit")
	check(court.appoint(s,side,"丞相",gov),"minister promotion")
	check(not court.appoint(s,side,"太尉",gov),"dual ministry")
	check(not court.appoint(s,side,"太尉","不存在"),"invalid")
	check(court.appoint(s,side,"太尉",n),"commander")
	var after=s.recruits.balance(s,side)
	check(after.count==b.count and after.salary==b.salary+960+560,"salary")
	var rate=court.rate(s,side)
	var base=e.raw_ledger(s,c,court.rate(s,side,{}))
	var book=e.raw_ledger(s,c)
	check(book.coin>base.coin and book.crop>base.crop and book.training==base.training and rate.rations>0. and book.pay<=base.pay,"output")
	check(after.field<b.field,"wages")
	print("WEI before ",b.salary,"/",b.net," after ",after.salary,"/",after.net," ",rate)
	s.heroes[n].injury=1
	check(court.rate(s,side).military==0. and s.recruits.balance(s,side).salary==after.salary,"injury")
	s.heroes[n].injury=0
	check(s.save_game("user://court.sav") and s.load_game("user://court.sav"),"reload")
	check(court.appointments(s,side)==rate.posts,"roles survive")
	c=s.cities[h]
	a=s.armies[uid]
	other=s.armies[other.id]
	check(court.appoint(s,side,"丞相",other.names[0]) and s.recruits.balance(s,side).salary==b.salary+1520,"replace")
	check(court.appoint(s,side,"丞相","") and court.appoint(s,side,"太尉","") and s.recruits.balance(s,side).salary==b.salary,"vacate")
	e.funds[side]=50000
	c.grain=35000
	var id=s.freight.dispatch(s,side,h,-1,[0,0,0,0,1000])
	check(id>=0,"cart")
	await press("运输总览")
	await press("直达运队/"+str(id))
	check(not g.panel and g.focus==s.point(h) and g.carts.selected.id==id,"cart location")
	g.carts.selected=null
	await press("部队列表")
	await press("队/"+str(uid))
	check(not g.panel and g.selected==[uid] and g.focus==g.location(a),"army location")
	g.selected=[]
	var cost=e.ration(a,s)
	a.grain=2*cost+1
	other.grain=50000
	check(not t.food_checks(s),"over threshold")
	a.grain=2*cost
	check(t.food_checks(s).size()==1,"two turns")
	other.grain=0
	check(t.food_checks(s).size()==2 and t.food_checks(s)[0].id==other.id,"combined and sorted")
	for i in 2:
		t.start(g,true)
		t.remaining=0.
		t.finishing=false
		t.advance(g,.1)
		check(g.panel=="军粮告急" and not t.active and t.low_food.size()==2,"turn "+str(i))
		await press("查粮/"+str(uid))
		check(not g.panel and g.selected==[uid] and g.focus==g.location(a),"alert location")
		t.advance(g,.1)
		check(not g.panel,"once")
		s.state.day+=1
	s.state.food_alert_day=s.state.day
	g.panel="城池"
	check(not t.offer_food(g),"defer")
	g.panel=""
	check(t.offer_food(g),"resume")
	await press("粮车")
	check(g.panel=="物资运输","cart shortcut")
	g.action("关闭")
	place(s,other,h)
	# The two alert turns crossed from winter into spring.
	a.grain=2*e.ration(a,s)
	other.station=h
	check(s.stationed(other) and t.food_checks(s).size()==1,"city supply")
	c.grain=0
	check(not t.food_checks(s).any(func(r):return r.id==other.id) if e.ledger(s,c).food>=0 else t.food_checks(s).size()==2,"city income counts")
	c.guard=50000
	other.grain=0
	check(t.food_checks(s).size()==2,"exhausted garrison")
	other.grain=e.ration(other,s)*3
	check(t.food_checks(s).size()==1,"carried reserve")
	other.men=0
	check(t.food_checks(s).size()==1,"officers exempt")
	s.reset("shu","228")
	e.funds.wei=100000
	court.ai(s,"wei")
	check(court.appointments(s,"wei").size()==1,"one appointment per turn")
	s.state.day+=1
	e.funds.wei=0
	court.ai(s,"wei")
	check(not court.appointments(s,"wei") or court.estimate(s,"wei",{})<=e.governor_net(s,"wei",e.accounts(s,"wei")),"do not dismiss when tax loss exceeds salary")
	print("COURT checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
