extends "res://game/controls_test.gd"

func check(g):
	g.begin("shu")
	var s=g.sim
	var c=s.cities[s.by_id.zt]
	var ec=s.economy
	var governor=c.pool[0]
	c.gov=governor
	c.pool.erase(governor)
	ec.appoint(s,c)
	assert(c.gov!=governor)
	c.pool.append(governor)
	c.gov=""
	var natural=ec.forecast(s,c)
	ec.appoint(s,c)
	assert(not c.gov)
	c.gov=governor
	assert(c.gov and natural.growth>0 and ec.forecast(s,c).growth>=natural.growth)
	print("PASS governor vacancy and natural growth")

	var enemy=s.cities.values().filter(func(t):return t.side=="wei" and t.pool.filter(func(n):return not s.ruler(n)).size()>=3).front()
	var group=enemy.pool.filter(func(n):return not s.ruler(n)).slice(0,3)
	for n in group:enemy.pool.erase(n)
	var a=s.armies[0]
	var uid=s.spawn(a.p,group.duplicate(),100,"wei","普通步兵",100)
	s.contact(a,a.p,uid)
	s.event.chance=100
	# Force one death and two capture rolls, then let loyalty distinguish their outcomes.
	for seed_value in 200000:
		s.rng.seed=seed_value
		s.rng.randi_range(1,100)
		s.rng.randf_range(.1,.26)
		for n in a.names:s.rng.randi_range(0,99)
		if s.rng.randi_range(0,99)<1 and s.rng.randi_range(0,99) in range(14,20) and s.rng.randi_range(0,99) in range(14,20):
			s.rng.seed=seed_value
			break
	s.heroes[group[1]].loyal=90
	s.heroes[group[2]].loyal=25
	var host=s.cities[a.p]
	s.resolve()
	var r=s.event
	assert(r.kill==100 and r.totals[1]["被俘"]==1 and r.totals[1]["阵亡"]==1 and r.totals[1]["投降"]==1)
	assert(group[0] in s.state.fallen and group[1] in host.captives and group[2] in host.pool)
	await draw(g)
	g.action("返回地图")
	var count=s.state.bulletins.size()
	s.heroes[group[2]].status="在役"
	g.action("保存")
	g.action("读取")
	key(g,KEY_J)
	await draw(g)
	assert(s.event.replay and s.event.roster[group[2]].status=="投降")
	key(g,KEY_ESCAPE)
	assert(not s.event and s.state.bulletins.size()==count and g.turns.reports.size()==1)
	g.turns.open_agenda(g,1)
	await draw(g)
	click(g,Vector2(1070,275))
	await draw(g)
	assert(s.event.replay and s.event.kill==100)
	g.action("返回地图")
	assert(s.state.bulletins.size()==count)
	print("PASS chronicle death, imprisonment, surrender, J, agenda, save, immutable replay")

	g.begin("wu")
	var target=s.cities[s.home()]
	target.guard=0
	enemy=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var lead=enemy.pool.pop_back()
	uid=s.spawn(enemy.p,[lead],1000,"wei","普通步兵",300)
	s.regent.siege(s,s.armies[uid],target)
	assert(s.event.kind=="战报" and not s.event.win and s.event.sides==["吴军","魏军"])
	assert(s.event.roster.size()==s.event.left.size()+s.event.left_bench.size()+1 and not target.gov and lead in target.pool)
	await draw(g)
	g.action("返回地图")
	var post=s.state.fords.keys()[0]
	s.state.fords[post].side="shu"
	lead=enemy.pool.pop_back()
	uid=s.spawn(enemy.p,[lead],900,"wei","普通步兵",300)
	assert(s.regent.secure(s,s.armies[uid],post))
	assert(not s.event and s.state.bulletins[0].report.sides==["蜀军","魏军"])
	print("PASS chronicles defense and foreign ferry")
	g.begin("wei")
