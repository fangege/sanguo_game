extends "res://game/controls_test.gd"

func check(g):
	g.begin("wei","228")
	var s=g.sim
	var w=s.war
	var e=s.economy
	var c=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var a=s.armies[0]
	var p=c.p
	assert(not s.stationed(a) and e.rate(s,a)==90)
	a.station=a.p
	assert(e.rate(s,a)==60)
	a.erase("station")
	var city=c.duplicate(true)
	for test in [[30000,2],[50000,3],[60000,3],[70000,4],[100000,5],[99999,4],[69999,3],[49999,2],[29999,1]]:
		city.pop=test[0]
		w.update(city)
		assert(city.level==test[1])
	city.pop=250000
	w.update(city)
	for j in 4:
		var machines=[0,500,1000,2000][j]
		assert(w.days(city,[10000-machines,0,0,0,0,0,machines],10000)==5-j)
	assert(w.equipment([0,0,1000,0,0,0,0])==200)
	assert(w.equipment([0,0,1000,0,0,0,0],[0,0,1000,0,0,0,0])==0)
	for factor in [1,5,8]:
		city.pop=250000
		w.damage(s,city,{"rush":2 if factor==8 else 0},factor>1,5000)
		assert(city.pop==250000-5000*factor)
	w.damage(s,city,{},true,999999)
	assert(city.pop==city.population_floor)
	c.guard=1500
	s.corps.sync(c)
	a.p=s.links[p].filter(func(q):return s.legal(q) and q not in s.cities)[0]
	a.pos=s.point(a.p)
	a.grain=50000
	a.men=900
	s.contact(a,p)
	assert(not s.event and not a.has("block"))
	a.men=4100
	a.mix=[4100,0,0,0,0,0,0]
	s.contact(a,p)
	assert(not s.event and a.block==p and a.need==5 and w.current(s,c)==a)
	assert(s.peace.fighting(s,a.side,c.side) and e.rate(s,a)==180 and e.ration(a,s)==1230)
	var row=e.ledger(s,c)
	assert(row.coin==0 and row.crop==0 and e.outlook(s,c,row).growth==0 and not e.outlook(s,c,row).men)
	assert(s.recruits.reason(s,c,"")=="围城期间无法入驻")
	var pop=c.pop
	var wall=c.wall
	w.tick(s)
	assert(a.elapsed==0 and c.wall==wall and not s.event)
	w.tick(s)
	assert(a.elapsed==1 and c.wall==wall-2 and c.pop==pop)
	var path="user://war4610.test"
	assert(s.save_game(path) and s.load_game(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	c=s.cities[p]
	a=s.armies[0]
	assert(a.elapsed==1 and w.current(s,c)==a)
	for skin in g.styles.themes:
		g.styles.apply(skin,false)
		await draw(g)
		for k in ["继续围城","解围撤军"]:
			assert(g.hud.buttons.any(func(b):return b[1]==k))
	w.launch(s,a)
	assert(not s.event and w.remaining(a)==4)
	for i in 5:w.tick(s)
	assert(not s.event and a.elapsed==6)
	await draw(g)
	hit_button(g,"强攻")
	assert(s.event.kind=="提示" and a.rush==0 and not w.current(s,c))
	var ticket=s.encounter.build(s)
	assert(ticket.siege and not ticket.defending)
	var answer=preload("res://game/battle/automatic.gd").simulate(ticket,s.rng)
	assert(s.encounter.accept(s,answer))
	var loss=s.event.lost+s.event.kill
	for aid in s.event.get("aids",[]):loss+=aid.get("loss",0)
	assert(c.pop==pop-loss*(5 if s.event.win else 1))
	assert(not s.encounter.accept(s,answer))
	await draw(g)
	s.event={}
	g.begin("wei","228")
	a=s.armies[0]
	c=s.cities[p]
	a.p=s.links[p].filter(func(q):return w.land_edge(s,q,p) and q not in s.cities)[0]
	a.pos=s.point(a.p)
	c.guard=500
	s.corps.sync(c)
	a.men=3000
	s.contact(a,p)
	assert(a.has("block"))
	assert(s.state.fronts.erase(s.peace.key(a.side,c.side)))
	s.state.truces={s.peace.key(a.side,c.side):s.state.day+10}
	assert(s.peace.conflicts(s,a))
	s.peace.cancel(s,a)
	assert(not w.current(s,c) and not a.has("block"))
	s.state.truces.clear()
	s.contact(a,p)
	var count=a.need
	for i in count+1:w.tick(s)
	assert(not s.event and not w.remaining(a))
	w.launch(s,a)
	assert(s.event.kind=="提示" and a.rush==0)
	assert(s.resolve() and s.event.kind=="战报")
	g.begin("wei","228")
	c=s.cities[s.home()]
	var invader=s.cities[p]
	var outside=s.links[c.p].filter(func(q):return s.legal(q) and q not in s.cities)[0]
	var army=s.armies[s.spawn(outside,[invader.pool.pop_back()],4000,invader.side,"普通步兵",9000)]
	c.guard=4000
	s.corps.sync(c)
	w.start(s,army,c)
	assert(w.current(s,c)==army)
	g.hud.menu.city=c.p
	await draw(g)
	var population=c.pop
	hit_button(g,"出城迎敌")
	assert(c.pop==population and c.get("sortie_day",-1)!=s.state.day and s.event.sortie)
	assert(w.can_cancel_sortie(s))
	assert(s.resolve() and c.pop==population and c.sortie_day==s.state.day)
	var soldiers=c.guard
	w.sortie(s,c)
	assert(c.guard==soldiers and c.pop==population)
	g.begin("wei","228")
	a=s.armies[0]
	c=s.cities[p]
	a.p=s.links[p].filter(func(q):return w.land_edge(s,q,p) and q not in s.cities)[0]
	a.pos=s.point(a.p)
	c.guard=500
	s.contact(a,p)
	assert(a.need>1)
	a.grain=0
	w.tick(s)
	assert(not a.has("block") and not w.current(s,c) and not s.event)
	assert(a.mode=="待命" and not c.has("siege_food") and not w.notices(s))
	a.grain=50000
	s.contact(a,p)
	assert(a.elapsed==0)
	a.elapsed=a.need-1
	a.grain=0
	w.tick(s)
	assert(not a.has("block") and not w.current(s,c) and s.event.forced_assault)
	g.begin("wei")
	print("PASS blockade population, siege timing, artillery, five skins, attrition, peace, save, rush and settlement")
