extends "res://game/controls_test.gd"

func check(g):
	g.begin("wei")
	var s=g.sim
	var ec=s.economy
	ec.rules.fates.renowned.deathLoss=99
	ec.rules.fates.renowned.deathWin=99
	for name in ec.rules.renowned:
		for roll in 100:
			assert(s.fate(name,roll,true,true,true)!="阵亡")
			assert(s.fate(name,roll,false,false,true)!="阵亡")
	ec.rules.fates.renowned.deathLoss=0
	ec.rules.fates.renowned.deathWin=0
	var c=s.cities[s.home()]
	var enemy=s.cities.values().filter(func(t):return t.side=="shu" and t.pool.filter(func(n):return not s.ruler(n)).size()>=3).front()
	var ns=enemy.pool.filter(func(n):return not s.ruler(n)).slice(0,3)
	assert(ns.size()==3)
	for n in ns:
		enemy.pool.erase(n)
		s.heroes[n].loyal=99
		for k in 1000:
			s.rng.seed=k
			if s.rng.randi_range(0,99) in range(14,20):
				s.rng.seed=k
				break
		s.casualties([n],true,true,"shu","wei",c.p,{})
		assert(n in c.captives)
	g.turns.start(g,true)
	g.turns.remaining=0.
	g.turns.advance(g,.1)
	await draw(g)
	assert(g.panel=="处置俘将" and not g.turns.active)
	var n=g.chosen
	var home=s.refuge("shu",c.p)
	click(g,Vector2(215,550))
	await draw(g)
	assert(n in home.pool and n not in c.captives)
	n=g.chosen
	click(g,Vector2(215,600))
	await draw(g)
	assert(n in c.captives and g.execution==n)
	click(g,Vector2(215,645))
	await draw(g)
	assert(n in s.state.fallen and n not in c.captives)
	n=g.chosen
	ec.funds.wei=199
	assert(not s.manage(c,"劝降",n))
	ec.funds.wei=400
	for k in 1000:
		s.rng.seed=k
		if s.rng.randi_range(0,99)>=90:
			s.rng.seed=k
			break
	await draw(g)
	click(g,Vector2(215,500))
	assert(s.heroes[n].loyal==91 and not s.manage(c,"劝降",n) and ec.funds.wei==200)
	s.state.day+=1
	for k in 1000:
		s.rng.seed=k
		if s.rng.randi_range(0,99)<15:
			s.rng.seed=k
			break
	await draw(g)
	click(g,Vector2(215,500))
	assert(n in c.pool and not g.panel and ec.funds.wei==0)
	print("PASS prisoners cap, turn pause, release, execution, refusal and persuasion")
