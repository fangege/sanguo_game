extends "res://game/controls_test.gd"
func verify(g):
	var s=g.sim
	var plan=g.hud.march
	for side in s.cfg.starts:
		g.begin(side)
		var a=s.armies[0]
		plan.refresh(s,a)
		assert(plan.points(s)==64 and plan.reach.size()>5)
		for cell in plan.reach:
			assert(s.legal(cell) and plan.reach[cell]<=64)
		var before=s.state.day
		var step=plan.reach.keys().filter(func(p):return not s.hostile(p) and s.links[a.p].has(p)).front()
		var eta=plan.forecast(s,a,[step])
		assert(s.command(a,step))
		var count=0
		while a.path and count<65:
			s.run(.125,"player")
			count+=1
		assert(s.points(a)==64-count and count==eta.ticks and s.state.day==before and a.p==step)
		assert(s.state.bulletins.front().category=="抵达")
		key(g,KEY_V)
		assert(not g.hud.show_range)
		key(g,KEY_V)
	print("PASS march points, reachable cells, actual arrival ticks and three factions")
	g.begin("wei")
	key(g,KEY_HOME)
	var c=s.cities[s.home()]
	var uid=s.armies[1].id
	key(g,KEY_B)
	g.action("全备战")
	assert(s.cities.values().all(func(t):return t.policy==(3 if t.side==s.player else 1)))
	g.action("目标兵力")
	assert(c.quota==6000)
	c.gov=""
	g.action("择优")
	assert(c.gov==s.economy.best_officer(s,c) and c.gov!="")
	c.guard=1000
	s.economy.funds[c.side]=25000
	c.food=2400
	var prev=c.pop
	var recruits=s.economy.outlook(s,c,s.economy.ledger(s,c)).men
	await draw(g)
	key(g,KEY_ESCAPE)
	key(g,KEY_ENTER)
	for i in 20:g.turns.advance(g,.2)
	assert(c.guard==1000+recruits and c.drill.left==s.economy.duration(c,c.drill.kind) and c.pop<prev and c.work=="征兵" and s.economy.funds[c.side]>=250 and c.food>=800)
	var original=c.guard
	s.economy.funds[c.side]=549
	s.economy.govern(s,c)
	assert(c.guard==original and c.work=="留金")
	s.economy.funds[c.side]=2000
	c.policy=2
	var farm=c.farm
	s.economy.govern(s,c)
	assert(c.farm>farm and c.guard==original)
	g.action("全手动")
	assert(c.policy==0)
	g.action("全委任")
	print("PASS governance quota, resource floors, farming, appointments and delegation")
	s.armies[uid].grain=0
	key(g,KEY_L)
	await draw(g)
	var row=g.turns.threats(s).size()
	assert(g.panel=="军务" and g.turns.agenda[row].category=="缺粮")
	click(g,Vector2(1040,280+53*row))
	assert(g.panel=="" and g.selected==[uid])
	key(g,KEY_L)
	g.action("自动定位")
	g.action("分类/2")
	await draw(g)
	assert(g.turns.agenda.size()>6)
	click(g,Vector2(475,610))
	assert(g.page==1)
	key(g,KEY_ESCAPE)
	key(g,KEY_F5)
	g.begin("shu")
	key(g,KEY_F9)
	assert(s.player=="wei" and s.cities[s.home()].quota==6000 and not g.turns.auto_focus)
	key(g,KEY_L)
	g.action("分类/2")
	assert(g.turns.agenda.size()>6)
	g.action("定位/0")
	assert(g.panel=="" and g.focus==s.point(g.turns.agenda.front().p))
	g.begin("wu")
	g.selected=[0,1]
	g.action("驻扎")
	s.economy.rules.ai.active=false
	s.armies[0].grain=0
	s.armies[0].camp=false
	s.armies[0].path=s.path(s.armies[0].p,s.by_id.n5)
	g.action("连行")
	for i in 40:g.turns.advance(g,.2)
	s.economy.rules.ai.active=true
	assert(s.state.day==1 and not g.turns.active and g.selected==[0])
	print("PASS agenda prioritization, pagination, jump, interruption and shared save")
