extends "res://game/controls_test.gd"

func check(g):
	g.begin("shu")
	var s=g.sim
	var ec=s.economy
	var c=s.cities[s.by_id.zt]
	c.level=1
	c.guard=500
	c.pop=10000
	s.economy.funds[c.side]=1000
	c.food=2500
	c.order=90
	c.farm=130
	c.trade=130
	c.erase("progress")
	ec.setup(c)
	assert(c.policy==0 and c.progress==0 and ec.upgrade_cost(c)==650)
	for i in 6:
		var l=ec.ledger(s,c)
		var forecast=ec.outlook(s,c,l)
		var pop=c.pop
		var guard=c.guard
		var money=s.economy.funds[c.side]
		var grain=c.food
		assert(forecast.points==3 and forecast.men==10)
		ec.settle(s,c)
		assert(c.pop>pop and c.guard==guard+10 and c.pop+c.guard==pop+guard+forecast.growth)
		assert(s.economy.funds[c.side]==money+l.gold and c.food==grain+l.food)
		if i==2:
			assert(c.progress==9 and ec.upgrade_cost(c)==325)
			assert(s.save_game() and s.load_game())
			c=s.cities[s.by_id.zt]
			assert(c.progress==9)
	assert(c.level==2 and c.progress==0 and s.state.bulletins.front().p==c.p)
	c.progress=18
	s.economy.funds[c.side]=649
	assert(not s.manage(c,"升级") and c.progress==18)
	s.economy.funds[c.side]=650
	var food=c.food
	g.open_city(c.p)
	await draw(g)
	click(g,Vector2(1140,546))
	assert(c.level==3 and s.economy.funds[c.side]==0 and c.food==food and c.progress==0)
	assert(not s.manage(c,"升级"))
	print("PASS development free growth, resource accounting, paid completion, save and cap")
	s.economy.funds[c.side]=2500
	c.guard=ec.limits(c).guard-503
	c.pop=ec.limits(c).pop
	assert(ec.train(c,"普通步兵"))
	assert(ec.free_beds(c)==3)
	ec.settle(s,c)
	assert(c.guard==ec.limits(c).guard and not c.drill and c.progress==0)
	ec.settle(s,c)
	assert(c.guard==ec.limits(c).guard)
	c.level=2
	c.guard=100
	c.pop=10000
	var l=ec.ledger(s,c)
	l.stage=1
	var blocked=ec.outlook(s,c,l)
	assert(blocked.points==0 and blocked.men==0)
	c.food=0
	c.farm=0
	ec.settle(s,c)
	assert(c.pop<10000 and c.guard<=100 and c.progress==0)
	print("PASS reserves training slots, siege, shortage and full garrison")
	g.begin("wei")
