extends "res://game/controls_test.gd"

func check(g):
	var s=g.sim
	var r=s.recruits
	var e=s.economy
	var path="user://recruit-market.test"
	g.begin("liao","228")
	for i in 7:
		var mix=s.corps.ZERO.duplicate()
		mix[i]=1000
		var wage=[40,60,60,70,100,150,120][i]
		var food=[100,120,120,120,180,240,150][i]
		for rate in [60,90,120,180]:
			assert(e.wage(1000,mix,rate)==wage*rate/60)
			assert(e.upkeep(1000,mix,e.FOOD,rate)==food*mini(rate,120)/60)
		assert(e.provisions(1000,mix)==food*15)
	assert(e.wage(7,[1,1,1,1,1,1,1])==1)
	assert(e.wage(1000,[500,0,0,0,0,500,0])==95)
	var check_budget={gross=1000,net=1000,crop=2000,food=2000,men=0,mix=[]}
	assert(r.support(e,check_budget)==8)
	check_budget.men=1000
	check_budget.mix=[0,0,0,0,0,1000,0]
	assert(r.support(e,check_budget)==4)
	check_budget.food=599
	assert(r.support(e,check_budget)==0)
	assert("可再养" not in r.describe(s))
	var c=s.cities[s.home()]
	var other=r.available(s,"wei").keys()[0]
	var offers=s.state.offers.duplicate(true)
	assert(not s.manage(c,"招募",other))
	assert(s.save_game(path) and s.load_game(path) and offers==s.state.offers)
	c=s.cities[s.home()]
	var n=r.available(s,s.player).keys()[0]
	var fee=r.price(s,n)
	var gold=e.funds[s.player]
	e.funds[s.player]=fee-1
	assert(not s.manage(c,"招募",n) and e.funds[s.player]==fee-1)
	e.funds[s.player]=gold
	await draw(g)
	hit_button(g,"栏目/内政")
	await draw(g)
	hit_button(g,"执行/招募")
	await draw(g)
	assert(g.panel=="征召武将")
	hit_button(g,"求贤/"+n)
	await draw(g)
	var predicted=r.preview(s,c,[],[n])-40
	hit_button(g,"确认征召")
	await draw(g)
	assert(g.panel=="城池" and not g.team_tab and g.chosen==n and n in c.pool)
	assert(e.funds[s.player]==gold-fee and n not in s.state.ready and not s.manage(c,"招募",n))
	assert(r.balance(s,s.player).net==predicted)
	hit_button(g,"遣散")
	await draw(g)
	key(g,KEY_ESCAPE)
	assert(n in c.pool)
	await draw(g)
	hit_button(g,"遣散")
	await draw(g)
	hit_button(g,"确认遣散")
	await draw(g)
	assert(n in s.state.ready and n not in c.pool)
	hit_button(g,"招募")
	await draw(g)
	hit_button(g,"下城")
	assert(g.hud.hiring.city!=c.p)
	key(g,KEY_ESCAPE)
	assert(g.panel=="城池")
	for year in s.eras.YEARS:
		g.begin(s.eras.campaigns[year].starts.keys()[0],year)
		assert(s.state.ready.size()>=7 and s.state.pending_debuts.size()>=35)
		var first=s.state.offers.duplicate(true)
		s.rng.seed=17
		for turn in range(1,11):
			s.state.day=turn
			r.refresh(s)
			assert(r.valid(s.state,s.cfg.starts))
			if turn==4:
				for side in first:
					for name in first[side]:assert(name not in s.state.offers[side])
		s.state.erase("offers")
		s.state.erase("recruited")
		assert(s.save_game(path) and s.load_game(path) and r.valid(s.state,s.cfg.starts))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.begin("liao","228")
	c=s.cities[s.home()]
	var lord=r.lord(s,s.player)
	assert(lord=="公孙渊")
	var ordinary=s.cities.values().filter(func(t):return t.type=="city" and s.corps.db.cities[t.id].commerce==5)
	var army=s.armies[0]
	s.armies.erase(1)
	for t in s.cities.values():
		if t.side==s.player:t.side="wei"
	army.men=10000
	army.mix=[0,0,10000,0,0,0,0]
	army.names=[lord,"卑衍","杨祚"]
	army.p=ordinary[0].p
	army.station=army.p
	army.pos=s.point(army.p)
	var names=s.state.ready.slice(0,7)
	for i in 2:
		var town=ordinary[i]
		town.side=s.player
		town.pool=names.slice(0,3) if i==0 else names.slice(3)
		town.gov=""
		town.pop=62500
		s.war.update(town)
	var b=r.balance(s,s.player)
	assert(b.gross==1000 and b.salary==400 and b.field==600 and b.net==0 and e.ration(army)==1000)
	ordinary[0].side="wei"
	assert(r.balance(s,s.player).net<0)
	g.begin("wei","228")
	var town=s.cities[s.by_id[s.cfg.starts.liao.capital]]
	var ai="liao"
	var candidate=r.available(s,ai).keys()[0]
	var before=e.funds[ai]
	assert(r.hire(s,town,candidate) and e.funds[ai]==before-r.price(s,candidate))
	for t in s.cities.values():
		if t.side==ai:
			t.pop=1000
			e.sites[t.id].trade=0
	e.funds[ai]=0
	var staff=r.balance(s,ai).count
	assert(r.plan(s,ai)==0 and r.balance(s,ai).count<staff)
	assert(not r.dismiss(s,town,"公孙渊"))
	e.sites=JSON.parse_string(FileAccess.get_file_as_string("res://data/cities.json"))
	g.begin("wei")
	print("PASS recruitment unique offers, expiry, choice, fee, dismissal, migration, fiscal baseline and AI shortfall")
