extends "res://game/controls_test.gd"
const Auto=preload("res://game/battle/automatic.gd")
func check(g):
	g.begin("shu")
	var s=g.sim
	var ec=s.economy
	var c=s.cities[s.home()]
	c.guard=0
	c.pop=100000
	c.gov=""
	var d=s.corps.db.cities[c.id]
	var original=d.duplicate()
	d.horses=5
	d.iron=4
	d.wood=3
	var first=ec.forecast(s,c)
	assert(first.additions==[200,0,0,0,0,0,0] and first.growth>0)
	assert(s.corps.limits(c)==[8500,0,0,0,0,0,0])
	var horse=s.corps.output(c)[0]
	d.horses=1
	assert(ec.forecast(s,c).additions==first.additions and s.corps.output(c)[0]<horse)
	assert(ec.govern(s,c,c.pool[0]))
	assert(ec.forecast(s,c).rate>first.rate)
	var expected=ec.forecast(s,c)
	var books=ec.close_books(s)
	ec.collect(s,c,books[c.p])
	assert(c.guard==expected.men and s.corps.total(c.mix)==c.guard and c.pop==100000+expected.growth-expected.men)
	print("PASS development natural growth, governor and resource-independent replenishment")
	c.material=[0,0,0]
	c.guard=100
	assert(s.corps.refresh(c)==[100,0,0,0,0,0,0])
	var l=ec.ledger(s,c)
	l.stage=1
	assert(not ec.outlook(s,c,l).men)
	l.stage=0
	l.shortage=true
	assert(not ec.outlook(s,c,l).men)
	s.corps.db.cities[c.id]=original
	print("PASS reserves population, single pool, siege and shortage")
	var rng=RandomNumberGenerator.new()
	rng.seed=1234
	var spec={ticket=1,seconds=240,practice=false,siege=false,defending=false,groups=[],odds={chance=79,own=1000,other=1000,ford=false,left_loss=1.,right_loss=1.,lines=[]}}
	for i in 2:
		spec.groups.append({side=i,slot=-1-i,mix=[1000,0,0,0,0,0,0]})
		spec.odds.lines.append({men=500,attack=1.,defense=9000.,loss=1.,resist=1.})
	var wins=0
	for i in 200:wins+=int(Auto.simulate(spec,rng).win)
	assert(wins>0 and wins<200)
	for mode in 5:
		spec.odds.ford=mode==1
		spec.siege=mode in [2,3]
		spec.defending=mode==3
		if mode==4:spec.groups.append({side=0,slot=0,mix=[100,0,0,0,0,0,0]})
		for chance in [80,81,99,100]:
			spec.odds.chance=chance
			for i in 100:
				var result=Auto.simulate(spec,rng)
				assert(result.win and Auto.Protocol.valid(spec,result))
	g.begin("shu")
	var foe=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	foe.pool=[]
	foe.guard=7000
	s.corps.sync(foe)
	s.contact(s.armies[0],foe.p)
	s.event.chance=80
	s.event.aids=[]
	s.resolve()
	assert(s.event.win and foe.side==s.player)
	print("PASS guarantee 79 random, 80-100, field, ford, siege, defense, support and 14 waves")
