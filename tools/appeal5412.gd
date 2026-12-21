extends SceneTree
const Controls=preload("res://game/controls_test.gd")
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var ui=Controls.new()
	var s=g.sim
	var towns=s.cities.values().filter(func(c):return c.side==s.player)
	var a=towns[0]
	var b=towns[1]
	var names=[]
	for c in s.cities.values():
		if c.side==s.player:continue
		for n in c.pool.duplicate():
			if names.size()>=12 or s.ruler(n):continue
			c.pool.erase(n)
			s.heroes[n].captured_from=c.side
			s.heroes[n].loyal=80
			names.append(n)
			if names.size()<=8:a.captives.append(n)
			else:b.captives.append(n)
	assert(names.size()==12)
	s.heroes[names[0]].appeal_day=s.state.day
	s.economy.funds.wei=599
	g.open_city(a.p)
	g.action("俘虏")
	g.pool_page=1
	await ui.draw(g)
	assert(g.pool_page==1)
	var plan=s.appeal_plan(names,a)
	assert(plan.count==2 and plan.cost==400 and plan.targets.size()==7)
	ui.click(g,Vector2(490,598))
	await ui.draw(g)
	assert(s.economy.funds.wei==199 and b.captives.size()==4)
	assert(s.heroes[names[0]].loyal==80 and names[0] in a.captives)
	assert(s.appeal_plan(names,a).targets.size()==5)
	assert(s.note.contains("未劝 5 人"))
	ui.click(g,Vector2(490,598))
	assert(s.economy.funds.wei==199)
	s.economy.funds.wei=3000
	g.panel="处置俘将"
	g.page=1
	g.execution=""
	await ui.draw(g)
	assert(g.page==1)
	ui.click(g,Vector2(1100,656))
	await ui.draw(g)
	assert(s.economy.funds.wei==1200 and s.note.contains("1800 金"))
	assert(not s.appeal_plan(names).count)
	var hosts=s.prisoners()
	for n in names:
		if n in hosts:
			assert(s.heroes[n].appeal_day==s.state.day)
			assert(s.heroes[n].loyal==(80 if n==names[0] else 72))
		else:assert(n in (a.pool if n in names.slice(0,8) else b.pool))
	g.action("全部招降")
	assert(s.economy.funds.wei==1200)
	s.state.day+=1
	assert(s.appeal_plan(names).targets.size()==hosts.size())
	for n in hosts:
		if n!=names[0]:s.manage(hosts[n],"释放",n)
	for k in 1000:
		s.rng.seed=k
		if s.rng.randi_range(0,99)<15:
			s.rng.seed=k
			break
	await ui.draw(g)
	ui.click(g,Vector2(1100,656))
	assert(not g.panel and not s.prisoners() and s.economy.funds.wei==1000)
	print("PASS appeal5412")
	quit()
