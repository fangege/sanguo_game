extends "res://game/controls_test.gd"

func check(g):
	g.begin("shu")
	var s=g.sim
	var ec=s.economy
	var city=s.cities[s.home()]
	var front=s.cities[s.by_id.hz]
	var rival=ec.funds.wei
	var kind="普通步兵"
	var fee=ec.cost(front,kind)
	var food=city.food
	var pop=front.pop
	ec.funds.shu=ec.cost(city,kind)+fee-1
	assert(s.manage(city,"征兵",kind) and ec.treasury(s)[0]==fee-1)
	assert(not s.manage(front,"征兵",kind) and "国库" in ec.block(front,kind))
	assert(front.pop==pop and ec.funds.wei==rival)
	ec.deposit(city,1,0)
	front.food=299
	assert(not s.manage(front,"征兵",kind) and "本城" in ec.block(front,kind))
	assert(ec.funds.shu==fee and front.pop==pop)
	front.food=300
	g.open_city(front.p)
	g.action("征兵")
	await draw(g)
	click(g,Vector2(1100,651))
	assert(ec.funds.shu==0 and front.pop==pop-500 and front.food==0 and city.food==food-300)
	assert(s.save_game() and s.load_game())
	ec.deposit(s.cities[s.home()],1000,0)
	assert(s.state.funds.shu==1000 and ec.funds.wei==rival)
	print("PASS treasury shared recruitment, local food, exact shortfall, isolation and save")
	g.begin("wei")
	var expected=ec.funds.duplicate()
	for c in s.cities.values():
		c.policy=0
		expected[c.side]+=ec.ledger(s,c).gold
	s.daily()
	assert(ec.funds==expected)
	var before=ec.funds.duplicate()
	city=s.cities[s.home()]
	city.side="wu"
	assert(ec.funds==before)
	assert(ec.build(city,"农田") and ec.funds.wei==before.wei and ec.funds.wu<before.wu)
	print("PASS payroll all faction balances and city ownership")
	var famous=ec.rules.renowned
	assert(famous.size()==34)
	for n in famous:assert(s.heroes.has(n) and famous.count(n)==1)
	for n in ["关羽","祖茂"]:
		var dead=0
		var escaped=0
		var fallen_win=0
		for roll in 100:
			var outcome=s.fate(n,roll,true,true,true)
			dead+=int(outcome=="阵亡")
			escaped+=int(outcome=="逃脱")
			fallen_win+=int(s.fate(n,roll,false,false,true)=="阵亡")
		assert([dead,escaped,fallen_win]==([1,80,1] if n=="关羽" else [14,32,2]))
	print("PASS renown exact distribution of all 100 rolls for both groups")
	g.begin("wei")
