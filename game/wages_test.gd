extends RefCounted
func check(g):
	g.begin("wu")
	var s=g.sim
	var ec=s.economy
	var a=s.armies[0]
	var b=s.armies[1]
	assert(s.command(a,a.p,false,"入城"))
	var c=s.cities[a.p]
	var rival=s.cities.values().filter(func(t):return t.side=="wei" and t.pool).front()
	var id=s.spawn(rival.p,[rival.pool.pop_back()],1000,"wei","普通步兵",1000)
	var ai=s.armies[id]
	for t in s.cities.values():
		ec.sites[t.id].trade=0
		ec.grain[t.side]=50000
		t.guard=1000
		ec.corps.sync(t)
	for unit in [a,b,ai]:
		unit.men=1000
		unit.morale=90
		unit.grain=1000
		ec.corps.sync(unit)
	c.spirit=90
	ec.sites[c.id].trade=100
	c.pop=10000
	assert(ec.ledger(s,c).gold>0)
	var neutral=s.cities.values().filter(func(t):return t.side=="shu").front()
	ec.funds.shu=1000000
	ec.rules.ai.active=false
	for i in 4:
		ec.funds.wu=0
		ec.funds.wei=0
		s.daily()
		var w=ec.payroll(s,"wu")
		var count=[980,931,837,753][i]
		assert(w.days==i+1 and w.rate==[2,5,10,10][i] and w.field==w.posted)
		assert(w.reserve==w.field*s.total("wu") and w.gap>0)
		assert(c.guard==count and neutral.guard>=1000 and rival.guard==count)
		assert(c.spirit==[80,65,45,25][i])
		for unit in [a,b,ai]:
			assert(unit.men==count and unit.morale==c.spirit and ec.corps.total(unit.mix)==count)
		assert(s.corps.total(c.mix)==count and g.turns.tasks(s)[0].category=="欠饷")
	print("PASS arrears all tiers, city surplus, AI, posted, field, reserves and mixed counts")
	for gap in [0,1]:
		var due=0
		for t in s.cities.values():
			if t.side=="wu":due-=ec.ledger(s,t).gold
		assert(due>1)
		ec.funds.wu=due-gap
		if gap:b.grain=0
		s.daily()
		var w=ec.payroll(s,"wu")
		assert(w.days==gap and w.gap==gap and ec.funds.wu==0)
		if gap==0:assert(a.men==753 and b.men==753)
		else:assert(a.men==737 and b.men==718 and b.empty_days==1 and w.field==16)
	ec.sites=JSON.parse_string(FileAccess.get_file_as_string("res://data/cities.json"))
	ec.rules.ai.active=true
	g.begin("wei")
	assert(ec.payroll(s,"wei").days==0)
	print("PASS wages exact balance, one gold short, reset and independent food loss")
