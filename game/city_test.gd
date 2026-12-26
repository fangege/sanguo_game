extends "res://game/controls_test.gd"
func check(g):
	g.begin("shu")
	var s=g.sim
	var ec=s.economy
	assert(ec.sites.size()==77)
	for c in s.cities.values():
		var p=ec.sites[c.id]
		var z=ec.limits(c)
		assert(c.title==p.name and z.pop>=c.pop and not c.has("food") and not c.has("policy"))
		var l=ec.ledger(s,c)
		assert(l.gold==l.coin-l.pay-l.salary-l.field-l.custody and l.food==l.crop-l.mouths-l.army)
		var d=s.corps.db.cities[c.id]
		for v in [d.iron,d.wood,d.horses]:assert(v>=0 and v<=5)
		assert(c.guard==s.corps.total(c.mix) and c.guard<=z.guard)
	for id in ["n20","n21"]:
		var site=s.cities[s.by_id[id]]
		var stock=s.corps.db.cities[id]
		assert(stock.horses==(4 if id=="n20" else 5) and stock.wood==5)
		assert(s.corps.output(site)[2]>0 and s.corps.stock(s,site)[6]==mini(site.guard,int(site.material[2]/3)))
	print("PASS timber northeast artillery reserves")
	var base=s.cities[s.home()]
	print("PASS economy 77 profiles, ledger and caps")
	g.open_city(base.p)
	await draw(g)
	click(g,Vector2(973,150))
	await draw(g)
	assert(g.panel=="全国城池" and g.hud.ranks.faction==s.player)
	g.open_city(base.p)
	g.action("预备兵")
	await draw(g)
	assert(g.layout.mode=="预备兵")
	key(g,KEY_ESCAPE)
	g.action("定位本城")
	assert(not g.panel and g.focus==s.point(base.p))
	print("PASS reserves_ui city overview and reserves")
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
	assert(ec.siege(s,foe)==0)
	s.peace.record(s,a.side,foe.side,{win=false,lost=100,kill=0})
	assert(ec.siege(s,foe)==1)
	a.men*=2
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
