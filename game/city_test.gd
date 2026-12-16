extends "res://game/controls_test.gd"
func check(g):
	g.begin("shu")
	var s=g.sim
	var ec=s.economy
	assert(ec.sites.size()==74)
	for c in s.cities.values():
		var p=ec.sites[c.id]
		var z=ec.limits(c)
		assert(c.title==p.name and p.maxLevel>=c.level and z.pop>=c.pop and not c.has("gold") and z.store>=c.food and z.slots>=2)
		var l=ec.ledger(s,c)
		assert(l.gold==l.coin-l.pay-l.salary-l.field and l.food==l.crop-l.mouths-l.army)
		assert(l.crop<=z.crop and l.coin<=z.coin)
	gather(s)
	var base=s.cities[s.home()]
	var trial=base.duplicate(true)
	trial.pop-=500
	trial.order-=4
	trial.guard+=500
	var money=ec.ledger(s,trial)
	assert(money.field>0 and money.field==ec.ledger(s,base).field and money.gold<ec.ledger(s,base).gold)
	var river=s.cities[s.by_id.jl]
	var horse=s.cities[s.by_id.n0]
	assert(ec.extra(horse,"骑兵",1000)==300 and ec.extra(base,"骑兵",1000)==690)
	assert(ec.extra(s.cities[s.by_id.jy],"水军",1000)==260)
	for unit in s.armies.values():assert(is_equal_approx(s.sailing(unit),2.*s.speed(unit)))
	var x=base.duplicate(true)
	x.id="jl"
	assert(ec.limits(x).crop==6600 and ec.limits(base).crop==6400 and ec.limits(x).store==300000)
	x.id="n7"
	assert(ec.limits(x).coin==2880 and ec.limits(x).pop==195000)
	var initial=ec.funds[x.side]
	ec.deposit(x,999999,999999)
	assert(ec.funds[x.side]==initial+999999 and x.food==200000)
	x.food=0
	x.farm=0
	ec.funds[x.side]=0
	x.trade=0
	var population=x.pop
	var spirits=x.spirit
	ec.collect(s,x)
	assert(x.pop<population and x.spirit<spirits and x.food==0 and ec.funds[x.side]==0)
	x=base.duplicate(true)
	x.guard=61000
	assert(ec.ledger(s,x).excess==4 and ec.block(x,"普通步兵")!="")
	ec.collect(s,x)
	assert(x.guard<61000)
	ec.funds[base.side]=initial
	print("PASS economy city profiles 74, region, caps, storage, famine, arrears, overload")
	g.open_city(base.p)
	await draw(g)
	click(g,Vector2(501,150))
	await draw(g)
	assert(g.panel=="资质")
	g.mouse=Vector2(310,391)
	await draw(g)
	assert("平民" in g.hud.hint or "百姓" in g.hud.hint)
	click(g,Vector2(1130,650))
	await draw(g)
	click(g,Vector2(908,546))
	await draw(g)
	assert(g.panel=="训练")
	g.action("训练兵种")
	g.action("训练兵种")
	var old_pop=base.pop
	var old_guard=base.guard
	var old_gold=ec.funds[base.side]
	var expected=ec.ledger(s,base)
	var trial_balance=base.duplicate(true)
	trial_balance.policy=0
	ec.collect(s,trial_balance)
	assert(ec.funds[base.side]-old_gold==expected.gold and trial_balance.food-base.food==expected.food)
	ec.funds[base.side]=initial
	click(g,Vector2(1100,651))
	assert(base.drill.kind=="枪兵" and base.drill.left==2 and base.pop==old_pop-500 and base.guard==old_guard and ec.funds[base.side]==old_gold-ec.cost(base,"枪兵"))
	assert(not ec.train(base,"骑兵"))
	assert(s.save_game() and s.load_game())
	base=s.cities[s.home()]
	for i in 2:ec.advance_training(base)
	assert(base.guard==old_guard+500 and base.mix[2]>=500)
	assert(s.dispatch(base,["刘备"],500,"枪兵",[0,0,500,0,0,0,0])<0)
	var id=s.dispatch(base,["马谡"],500,"枪兵",[0,0,500,0,0,0,0])
	assert(id>=0 and s.armies[id].mix[2]==500 and ec.ration(s.armies[id])==12)
	assert(ec.discharge(base) and base.pop==old_pop-100)
	g.open_city(base.p)
	g.action("建设")
	await draw(g)
	click(g,Vector2(1130,342))
	assert(ec.lv(base,"兵营")==1 and base.guard==old_guard-500 and ec.duration(base,"骑兵")==2)
	assert(ec.build(base,"兵营") and ec.build(base,"兵营") and not ec.build(base,"兵营"))
	assert(not ec.build(base,"船坞"))
	var small=river.duplicate(true)
	small.level=1
	ec.funds[small.side]=10000
	for b in ["农田","市集","民居"]:assert(ec.build(small,b))
	assert(ec.build_issue(small,"书院")=="建筑槽已满")
	print("PASS training UI ledger, delayed muster save/load, equipment, discharge and construction")
	g.begin("wu")
	var foe=s.cities[s.by_id.n8]
	var a=s.armies[0]
	a.p=s.links[foe.p][0]
	a.men=100
	var guard=foe.guard
	var wall=foe.wall
	assert(ec.siege(s,foe)==0)
	var result=ec.assault(s,foe,a,0)
	assert(not result.win and foe.guard==guard and foe.wall==wall)
	a.men=maxi(1000,maxi(ceili(ec.limits(foe).guard*.25),ceili(foe.guard*.6)))
	assert(ec.siege(s,foe)==1)
	a.men=15500
	assert(ec.siege(s,foe)==2)
	foe.guard=18000
	var order=foe.pool.duplicate()
	var first=ec.line(s,foe)
	assert(first.names.size()==3 and first.men==s.capacity(first.names) and first.men<foe.guard)
	s.rng.seed=7
	a.men=2000000
	var report=ec.assault(s,foe,a,0)
	assert(report.waves>=2 and report.wall_loss>0 and report.kill+foe.guard==18000 and foe.pool==order)
	g.begin("shu")
	base=s.cities[s.home()]
	g.open_city(base.p)
	g.action("将/马谡")
	g.action("守将")
	assert(ec.defenders(s,base).front()=="马谡")
	s.heroes["马谡"].injury=1
	assert("马谡" not in ec.defenders(s,base))
	g.action("自动守城")
	assert(base.leaders.is_empty())
	print("PASS siege thresholds, no chip damage, reserves, walls, appointed guards and injury substitution")
