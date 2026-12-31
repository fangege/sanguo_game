extends SceneTree
var checks=0
var failed=0
var s
var c
var a
var t
func check(ok,msg):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",msg)

func post(unit,stock):
	s.regent.stand(s,unit,c)
	unit.mix=[1000,0,0,0,0,0,0]
	unit.men=1000
	unit.grain=stock
	unit.empty_days=0

func settle():
	var books=s.economy.close_books(s)
	s.economy.collect(s,c,books[c.p])
	s.feed_armies(books)

func check_allocations():
	var rng=RandomNumberGenerator.new()
	rng.seed=5366
	for sample in 2048:
		var costs={}
		var stock={}
		var total=0
		var usable=0
		for id in rng.randi_range(1,8):
			costs[id]=rng.randi_range(0,2000)
			stock[id]=rng.randi_range(0,3000)
			total+=costs[id]
			usable+=mini(costs[id],stock[id])
		var gap=rng.randi_range(-1000,total+1000)
		var due=s.economy.posted_draw(costs,stock,gap)
		var allocated=0
		var paid=0
		var valid=true
		for id in costs:
			var amount=due.get(id,0)
			valid=valid and amount>=0 and amount<=costs[id]
			allocated+=amount
			paid+=mini(stock[id],amount)
		check(valid and allocated==clampi(gap,0,total) and paid==clampi(gap,0,usable),"split "+str(sample))

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	t=load("res://game/turns.gd").new()
	check_allocations()
	s.reset("wei","228")
	a=s.armies[0]
	c=s.cities.values().filter(func(x):return x.title=="江陵港").front()
	c.side=s.player
	s.economy.funds[s.player]=500000
	c.grain=0
	post(a,47550)
	a.men=14686
	a.mix=[3938,1926,1739,2748,1980,2152,203]
	a.empty_days=2
	# Match the reported +48 surplus before feeding the single stationed army.
	var row=s.economy.ledger(s,c)
	c.guard-=mini(c.guard,20*(-2019-row.food))
	s.corps.sync(c)
	row=s.economy.ledger(s,c)
	c.pop-=200*(-2019-row.food)
	row=s.economy.ledger(s,c)
	check(row.food==-2019 and c.pop>=0,"net draw after port income")
	var need=clampi(-row.food,0,row.posted_food)
	print("PORT ",row.posted_food," net ",row.food," expected carry ",47550-need)
	check(row.posted_food==2067 and s.stationed(a),"port mixed garrison")
	check(not s.supply_alarm(a) and not t.food_checks(s) and "携粮 47550" in s.supply_hint(a),"no false alert")
	settle()
	check(a.id in s.armies and a.men==14686 and a.empty_days==0 and a.grain==47550-need,"save the garrison")
	s.reset("wei","228")
	a=s.armies[0]
	c=s.cities.values().filter(func(x):return x.type=="gate").front()
	c.side=s.player
	s.economy.funds[s.player]=500000
	c.guard=0
	s.corps.sync(c)
	for test in [[300,300,200,300,0],[100,0,0,0,0],[39,100,0,39,0],[1,99,0,0,0],[0,100,0,0,0],[0,99,0,0,1],[0,0,0,0,1]]:
		post(a,test[1])
		c.grain=test[0]
		settle()
		check([c.grain,a.grain,a.empty_days]==test.slice(2),"balances "+str(test))
		check(a.men==(975 if test[4] else 1000),"loss "+str(test))
	for stock in [0,99,100,199,200,201,300]:
		c.grain=mini(stock,40)
		post(a,stock-c.grain)
		var rows=t.food_checks(s).filter(func(row):return row.id==a.id)
		check(s.supply_alarm(a)==(stock<=200) and (not rows.is_empty())==(stock<=200),"alert "+str(stock))
		if rows:check(rows[0].stock==stock and rows[0].cost==100,"combined "+str(stock))
	c.grain=100
	post(a,0)
	var b=s.armies[s.spawn(c.p,[s.cities[s.home()].pool.pop_back()],1000,s.player,"普通步兵",200)]
	post(b,200)
	settle()
	check(c.grain==0 and a.grain==0 and b.grain==100 and not a.empty_days and not b.empty_days,"one shared ledger")
	b.grain=500
	settle()
	check(a.empty_days==1 and b.grain==400 and not b.empty_days,"no automatic sharing")
	settle()
	settle()
	check(not s.armies.has(a.id) and b.grain==200 and b.men==1000,"third actual shortage")
	var tr=load("res://game/transfer.gd").new()
	var g={sim=s,panel="",page=0,draft=[]}
	var key="卸粮/"+str(b.id)
	c.grain=s.economy.food_room(c)-75
	var stock=c.grain
	s.state.convoys.append({id=101,dest=c.p,side=c.side,cargo=[0,0,0,0,25]})
	check(tr.unload_limit(s,b)==50,"reserve incoming")
	s.state.convoys.pop_back()
	tr.action(g,key)
	check(tr.unloading and tr.amount==75 and b.grain==200,"capacity")
	tr.action(g,"取消调配")
	check(c.grain==stock and b.grain==200 and not g.panel,"cancel")
	tr.action(g,key)
	tr.action(g,"卸量/-1")
	var before=b.duplicate(true)
	tr.action(g,"确认卸粮")
	before.grain-=74
	check(c.grain==stock+74 and b==before and not g.panel,"partial no side effects")
	tr.action(g,key)
	c.grain+=1
	check(not tr.unload(s) and b.grain==126,"revalidate full")
	c.grain=0
	b.erase("station")
	check(not tr.unload(s) and c.grain==0,"left town")
	tr.action(g,"取消调配")
	tr.action(g,key)
	check(not g.panel,"field rejected")
	print("RATIONS5366 ",checks," checks, ",failed," failed")
	quit(int(failed>0))
