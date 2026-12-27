extends "res://game/controls_test.gd"

func check(g):
	g.begin("shu")
	var s=g.sim
	var ec=s.economy
	var city=s.cities[s.home()]
	var front=s.cities[s.by_id.hz]
	var rival=ec.funds.wei
	var food=city.grain
	var there=front.grain
	ec.deposit(city,0,20)
	assert(front.grain==there and not s.pay(front,0,there+1))
	assert(s.pay(city,0,food+20) and not s.pay(city,0,1))
	assert(city.grain==0 and ec.funds.wei==rival)
	s.state.erase("supply_version")
	s.state.grain={"shu":550}
	front.drill={kind="枪兵",left=1}
	var stock=front.guard
	assert(s.save_game() and s.load_game())
	assert(ec.total_food(s,"shu")==550 and s.cities[s.by_id.hz].guard==stock+500)
	assert(s.save_game() and s.load_game() and ec.total_food(s,"shu")==550 and s.cities[s.by_id.hz].guard==stock+500)
	print("PASS local grain, isolation, migration and save")
	g.begin("wei")
	var expected=ec.funds.duplicate()
	for c in s.cities.values():
		expected[c.side]+=ec.ledger(s,c).gold
	s.daily()
	assert(ec.funds==expected)
	var before=ec.funds.duplicate()
	city=s.cities[s.home()]
	city.side="wu"
	assert(ec.funds==before)
	ec.deposit(city,-1,0)
	assert(ec.funds.wei==before.wei and ec.funds.wu<before.wu)
	print("PASS payroll all faction balances and city ownership")
	var famous=ec.rules.renowned
	assert("司马懿" in famous and "关羽" in famous)
	var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/gallery5230.json"))
	for n in famous:assert(catalog.has(n) and famous.count(n)==1)
	for n in ["关羽","祖茂"]:
		var dead=0
		var escaped=0
		var fallen_win=0
		for roll in 100:
			var outcome=s.fate(n,roll,true,true,true)
			dead+=int(outcome=="阵亡")
			escaped+=int(outcome=="逃脱")
			fallen_win+=int(s.fate(n,roll,false,false,true)=="阵亡")
		assert([dead,escaped,fallen_win]==([0,80,0] if n=="关羽" else [14,32,2]))
	print("PASS renown exact distribution of all 100 rolls for both groups")
	g.begin("wei")
