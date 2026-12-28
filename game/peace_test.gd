extends "res://game/controls_test.gd"

func check(g):
	var s=g.sim
	for year in s.eras.YEARS:
		for nation in s.eras.campaigns[year].starts:
			g.begin(nation,year)
			var before=s.economy.funds.duplicate()
			for other in g.diplomacy.rivals(s):
				assert(not s.peace.fighting(s,nation,other))
				for gold in [-100,0,5000]:s.peace.propose(s,other,gold)
				assert(not s.at_peace(nation,other) and before==s.economy.funds)
	g.begin("wei","228")
	await draw(g)
	hit_button(g,"栏目/外交");await draw(g);hit_button(g,"执行/外交")
	assert(g.panel=="外交")
	await draw(g)
	g.action("议和/shu")
	g.action("索要")
	assert(g.diplomacy.mode==0)
	var pos=s.by_id[s.cfg.starts.shu.capital]
	var lead=s.armies[0]
	lead.p=s.links[pos].filter(func(i):return s.legal(i) and i not in s.cities)[0]
	lead.pos=s.point(lead.p)
	s.command(lead,pos)
	assert(not s.peace.fighting(s,"wei","shu"))
	s.stop(lead)
	s.peace.record(s,"wei","shu",{win=true,kill=0,lost=0})
	assert(not s.peace.fighting(s,"wei","shu"))
	s.peace.record(s,"shu","wei",{win=true,kill=200,lost=0})
	assert(s.peace.fighting(s,"wei","shu") and s.peace.restriction(s,"shu",-100))
	var money=s.economy.funds
	money.wei=10000
	money.shu=10000
	for c in s.cities.values():
		if c.side=="shu":c.guard=90000
	assert(not s.peace.assess(s,"shu",0).accept)
	s.peace.propose(s,"shu",0)
	assert(not s.at_peace("shu","wei") and money.wei==10000)
	g.action("给钱")
	for i in 5:g.action("金额/1000")
	await draw(g)
	click(g,Vector2(870,542))
	assert(s.at_peace("shu","wei") and money.shu==15500 and money.wei==4500)
	await draw(g)
	g.action("关闭")
	s.peace.propose(s,"shu",100)
	assert(money.wei==4500)
	g.begin("wei","228")
	var p=s.by_id[s.cfg.starts.shu.capital]
	var a=s.armies[0]
	a.path=[p]
	var c=s.cities[p]
	var b=s.armies[s.spawn(p,[c.pool.pop_back()],2000,"shu","普通步兵",200)]
	b.objective=s.home()
	b.path=[b.objective]
	s.economy.funds.shu=10000
	var gold=s.economy.funds.wei
	for site in s.cities.values():
		if site.side=="shu":site.guard=100
	a.p=s.links[p].filter(func(i):return s.legal(i) and i not in s.cities)[0]
	a.pos=s.point(a.p)
	s.peace.record(s,"shu","wei",{win=false,lost=800,kill=100})
	assert(s.peace.restriction(s,"shu",-900))
	var origin=a.p
	for u in s.my_units():
		u.p=s.home()
		u.pos=s.point(u.p)
	assert(s.peace.restriction(s,"shu",-100))
	s.peace.propose(s,"shu",-100)
	assert(s.economy.funds.wei==gold and not s.at_peace("wei","shu"))
	a.p=origin
	a.pos=s.point(origin)
	for unit in s.my_units():s.armies[unit.id].retreat=true
	assert(s.peace.restriction(s,"shu",-100))
	for unit in s.my_units():s.armies[unit.id].retreat=false
	var tmp="user://front18.test"
	assert(s.save_game(tmp) and s.read_campaign(tmp).fronts==s.state.fronts)
	DirAccess.remove_absolute(tmp)
	assert(s.peace.assess(s,"shu",0).accept)
	s.peace.propose(s,"shu",-2100)
	assert(not s.at_peace("wei","shu"))
	s.peace.propose(s,"shu",-500)
	assert(not s.peace.fighting(s,"wei","shu"))
	assert(s.economy.funds.shu==9500 and s.economy.funds.wei==gold+500)
	assert(not a.path and b.id not in s.armies)
	assert(not s.command(a,p) and not s.hostile(p) and not s.path(p,s.home(),"shu"))
	assert(not s.at_peace("wu","shu") and s.hostile(s.by_id[s.cfg.starts.wu.capital]))
	s.contact(a,p)
	assert(not s.event and not s.regent.offer(s,b,s.home()))
	var post=s.state.fords.keys()[0]
	var owner=s.state.fords[post].side
	s.state.fords[post].side="shu"
	assert(not s.command(a,post) and not s.river.launch(s,a,post))
	s.river.capture(s,post,"wei")
	assert(s.state.fords[post].side=="shu")
	s.state.fords[post].side=owner
	var old=a.p
	a.p=s.links[p][0]
	a.men=50000
	assert(s.economy.siege(s,c)==0)
	a.p=old
	a.men=2000
	var file="user://peace17.test"
	assert(s.save_game(file))
	s.reset()
	assert(s.load_game(file) and s.peace.remaining(s,"shu","wei")==10)
	DirAccess.remove_absolute(file)
	var ai=s.economy.rules.ai
	var active=ai.active
	ai.active=false
	for i in 10:
		assert(s.peace.remaining(s,"wei","shu")==10-i and not s.hostile(p))
		if i<9:s.daily()
		else:
			var dest=s.home()
			for troop in s.my_units():
				troop.p=origin
				troop.pos=s.point(origin)
			s.cities[dest].guard=3000
			var approach=s.links[dest].filter(func(q):return s.war.land_edge(s,q,dest) and q not in s.cities)[0]
			var unit=s.armies[s.spawn(approach,[s.cities[p].pool[0]],10000,"shu","普通步兵",40000)]
			unit.path=[dest]
			unit.objective=dest
			s.state.clock=s.cfg.initial.daySeconds-.001
			s.run(.002,"ai")
			assert(not s.event and s.peace.restriction(s,"shu",-100))
			s.run(.002,"ai")
			assert(unit.get("block",-1)==dest and not s.event)
			unit.elapsed=unit.need
			s.war.launch(s,unit)
			assert(s.event.get("protect",false))
			s.event={}
	ai.active=active
	assert(s.hostile(p) and not s.at_peace("shu","wei"))
	g.begin("wei")
	s.peace.record(s,"wei","shu",{win=true,kill=300,lost=100})
	s.state.day+=5
	s.peace.expire(s)
	assert(s.peace.fighting(s,"wei","shu") and not s.new_conflict("shu"))
	assert(s.peace.restriction(s,"shu",-100) and not s.at_peace("wei","shu"))
	g.begin("wei")
	print("PASS fronts 29 neutral starts, no remote payments, verified victory, reach, save and reset")
	print("PASS peace UI, AI, treasury, orders, save, third parties and expiry")
