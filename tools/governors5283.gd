extends SceneTree
# old_governors5283.gd creates the M5.28.2 fixture in isolated test data.
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	var ui=load("res://game/controls_test.gd").new()
	var s=g.sim
	var e=s.economy
	g.begin("wei","228")
	assert(s.load_game("user://governors5283.dat"))
	var c=s.cities[s.home()]
	assert(c.gov==s.state.governor_fixture and not s.cities[s.state.vacant_fixture].gov)
	print("PASS previous save retains valid post and vacancy")
	var count=0
	var poor=0
	for year in s.eras.YEARS:
		for side in s.eras.campaigns[year].starts:
			g.begin(side,year)
			for town in s.cities.values():
				assert(not town.gov and s.cfg.captains[town.id] in town.pool)
			assert(s.recruits.balance(s,side).salary==s.recruits.balance(s,side).count*40)
			c=s.cities[s.home()]
			var net=e.governor_net(s,side)
			var n=c.pool[0]
			var ok=e.govern(s,c,n)
			assert(ok==(net>=160))
			if ok:assert(e.govern(s,c,n) and not c.gov)
			else:poor+=1
			count+=1
	assert(count==29 and poor>0 and poor<count)
	print("PASS openings ",count," below premium ",poor)
	g.begin("cao","190")
	c=s.cities[s.home()]
	g.open_city(c.p)
	g.action("驻将")
	g.chosen=c.pool[0]
	await ui.draw(g)
	assert(e.governor_net(s,s.player)<160 and not g.hud.buttons.any(func(b):return b[1]=="任命"))
	g.action("任命")
	g.action("全境择优")
	assert(not c.gov)
	g.begin("shu","228")
	c=s.cities[s.home()]
	g.open_city(c.p)
	g.action("驻将")
	var n=c.pool[0]
	g.chosen=n
	# Freight still due is an expense. Vary it by one gold at the threshold.
	var fee=e.governor_net(s,s.player)-160-10
	var odd=fee%2
	var convoy={side=s.player,auto_store=false,node=0,path=[],cargo=[100*odd,0,0,0,1000*int((fee-3*odd)/2)]}
	s.state.convoys.append(convoy)
	assert(e.governor_net(s,s.player)==160)
	convoy.cargo[0]+=100
	convoy.cargo[4]-=1000
	assert(e.governor_net(s,s.player)==159 and not e.govern(s,c,n))
	convoy.cargo[0]-=100
	convoy.cargo[4]+=1000
	assert(e.govern(s,c,n) and c.gov==n)
	convoy.cargo[4]+=10000000
	assert(e.governor_net(s,s.player)<0 and e.govern(s,c,n) and not c.gov)
	s.state.convoys.clear()
	print("PASS 159 denied, 160 allowed, deficit removal allowed")
	var gold=e.funds[s.player]
	var old=e.ledger(s,c).salary
	await ui.draw(g)
	ui.hit_button(g,"任命")
	assert(c.gov==n and e.ledger(s,c).salary==old+160 and e.funds[s.player]==gold)
	assert(s.muster.defense(s,c).roster.has(n))
	await ui.draw(g)
	ui.hit_button(g,"任命")
	assert(not c.gov and n in c.pool and e.ledger(s,c).salary==old)
	assert(s.save_game("user://vacant5283.dat") and s.load_game("user://vacant5283.dat"))
	c=s.cities[s.home()]
	assert(not c.gov)
	assert(e.court.appoint(s,s.player,"丞相",n))
	var central=e.ledger(s,c).salary
	assert(e.govern(s,c,n) and e.ledger(s,c).salary==central)
	assert(e.govern(s,c,c.pool[1]) and c.gov==c.pool[1] and e.ledger(s,c).salary==central+160)
	s.heroes[c.gov].injury=1
	e.appoint(s,c)
	assert(not c.gov)
	assert(e.govern(s,c,n))
	var id=s.dispatch(c,[n],0,"普通步兵")
	assert(id>=0 and not c.gov)
	assert(s.settle_officer(s.armies[id]) and not c.gov and n in c.pool)
	g.panel=""
	s.daily()
	assert(not c.gov)
	print("PASS UI gating, appointment, removal, replacement, save, cabinet, injury, departure and return")
	g.begin("wei","228")
	c=s.cities[s.home()]
	var enemy=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	assert(not e.govern(s,enemy,enemy.pool[0]))
	var first=s.armies[0]
	s.encounter.settlement.occupy(s,first,enemy,[],{},"测试")
	assert(enemy.side==s.player and not enemy.gov)
	g.begin("wu","228")
	var ai="wei"
	var towns=s.cities.values().filter(func(t):return t.side==ai)
	e.funds[ai]=0
	e.plan_governors(s,ai)
	assert(not towns.any(func(t):return t.gov!=""))
	e.funds[ai]=20000
	assert(e.governor_net(s,ai)>160)
	e.plan_governors(s,ai)
	assert(towns.filter(func(t):return t.gov!="").size()==1)
	var incumbent=towns.filter(func(t):return t.gov!="")[0]
	assert(incumbent.type=="city")
	for t in towns:
		t.gov=""
		s.economy.sites[t.id].trade=0
		t.pop=10
	var bad=towns.filter(func(t):return t.pool and t.type=="gate")
	if not bad:bad=towns.filter(func(t):return t.pool)
	var over=bad[0]
	over.gov=over.pool[0]
	s.state.payroll={wei={days=1}}
	e.plan_governors(s,ai)
	assert(not over.gov)
	print("PASS conquest, AI reserve, funded appointment and arrears dismissal")
	g.begin("shu","228")
	c=s.cities[s.home()]
	c.steward=true
	s.Works.automate(s,e.accounts(s))
	assert(not c.has("project"))
	assert(e.govern(s,c,c.pool[0]))
	s.Works.automate(s,e.accounts(s))
	assert(c.has("project"))
	var days=c.project.left
	assert(e.govern(s,c,c.gov))
	s.Works.tick(s)
	assert(not c.has("project") or c.project.left==days-1)
	print("PASS delegated construction waits, resumes and continues after removal")
	g.queue_free()
	await create_timer(.2).timeout
	quit()
