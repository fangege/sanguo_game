extends "res://game/controls_test.gd"
func check(g):
	g.panel="选国"
	key(g,KEY_F7)
	assert(g.rts.model.units.size()==98 and g.rts.selection.size()==38)
	for i in 120:g.rts.model.step(1./30.)
	assert(g.rts.model.present==[49,49] and g.rts.model.own().size()==38)
	key(g,KEY_ESCAPE)
	key(g,KEY_ENTER)
	assert(not g.rts and g.panel=="选国")
	print("PASS demonstration F7 two AI detachments and 38 selectable actors")
	g.begin("shu")
	var s=g.sim
	var lib=s.corps
	for c in s.cities.values():
		assert(c.guard==lib.total(c.mix) and c.guard<=10000)
		if not lib.db.cities[c.id].horses:
			assert(not c.mix[4] and not c.mix[5])
		if not lib.db.cities[c.id].iron:
			assert(not c.mix[1] and not c.mix[5])
	var h=s.heroes["赵云"]
	var old=lib.rating(s,"赵云")
	s.growth.award(s,"赵云",99999)
	assert(s.growth.troop_limit(h)<=10000 and lib.rating(s,"赵云")[4]>old[4] and lib.rating(s,"赵云")[6]==s.growth.troop_limit(h))
	assert(lib.rating(s,"诸葛亮")[6]>0)
	var stock=[0,0,0,0,8000,6000,0]
	var n=lib.allocate(s,["赵云","刘备"],stock,14000)
	assert(lib.total(n)==mini(14000,s.capacity(["赵云","刘备"])) and not lib.issue(s,["赵云","刘备"],n,stock))
	print("PASS cadres 81 caps, iron, horses, specialty growth and no double counting")
	g.begin("shu")
	var base=s.cities[s.home()]
	base.mix[0]-=100
	base.mix[3]+=100
	g.open_city(base.p)
	await draw(g)
	click(g,Vector2(1110,148))
	await draw(g)
	assert(g.layout.mode=="预备兵")
	key(g,KEY_ESCAPE)
	g.action("出征")
	g.draft=["马谡"]
	g.action("分兵")
	g.layout.action(g,"清空")
	await draw(g)
	click(g,Vector2(974,264))
	assert(g.layout.mix[0]>0)
	var picked=g.layout.mix.duplicate()
	var before=base.mix.duplicate()
	g.layout.action(g,"应用")
	g.action("确认出征")
	var a=s.armies[g.selected[0]]
	assert(a.mix==picked and lib.add(a.mix,base.mix)==before)
	a.mode="入城"
	s.arrive(a)
	g.transfer.begin(g,a.id)
	g.action("分兵")
	g.layout.action(g,"清空")
	g.layout.action(g,"分/3/100")
	g.layout.action(g,"应用")
	assert(g.transfer.commit(s,g.draft))
	assert(a.mix[3]==100 and lib.add(a.mix,base.mix)==before)
	g.transfer.leave(g)
	print("PASS branches city inventory, mixed draft, slider and swap")
	g.begin("shu")
	var p=s.armies[0].p
	var adjacent=s.links[p].filter(func(q):return s.legal(q) and q not in s.cities and q not in s.state.fords)
	s.armies[1].p=p
	s.armies[1].pos=s.point(p)
	assert(s.travel([0,1],adjacent[0]))
	assert(s.armies[0].path.back()!=s.armies[1].path.back())
	for i in 55:
		s.run(.125,"player")
		assert(s.armies[0].p!=s.armies[1].p or s.armies[0].p in s.cities)
	print("PASS occupancy destination reservations and movement")
	g.begin("shu")
	a=s.armies[0]
	var ally=s.armies[1]
	ally.p=adjacent[0]
	ally.pos=s.point(ally.p)
	var enemy=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var uid=s.spawn(adjacent[1],[enemy.pool.pop_back()],2000,"wei","普通步兵",500)
	s.contact(a,adjacent[1],uid)
	s.muster.scan(s,s.event)
	var idx=s.event.aids.find_custom(func(r):return not r.town and r.key==1)
	assert(idx>=0 and not s.event.aids[idx].on)
	g.action("集结")
	await draw(g)
	g.layout.action(g,"援/%d/0"%idx)
	g.layout.action(g,"返回")
	g.action("手动战斗")
	var c=g.rts
	var m=c.model
	var primary=m.units.filter(func(u):return u.source==-1 and not u.hero)
	var soldiers=0
	for u in primary:
		assert(u.count<=100)
		soldiers+=u.count
	assert(soldiers==a.men and not m.own().any(func(u):return u.allied))
	for i in 120:m.step(1./30.)
	c.field.distance=23
	c.advance(0)
	await g.get_tree().process_frame
	var friend=m.units.filter(func(u):return u.allied and u.active and not u.hero).front()
	assert(friend.source==idx and friend.mode!="guard")
	key(g,KEY_TAB)
	assert(friend not in c.selection)
	var prev=friend.mode
	m.command([friend],"hold")
	assert(friend.mode==prev)
	var trigger=m.units.filter(func(u):return u.allied and u.hero).front()
	c.action("将/"+str(trigger.id))
	assert(trigger not in c.selection)
	var remaining=ally.men
	var standing=ally.p
	m.hurt(friend,friend.cap)
	m.finish(false,true)
	c.state="done"
	c.close()
	assert(ally.men<remaining and ally.p==standing and ally.aided==s.state.day)
	assert(ally.men==lib.total(ally.mix) and s.event.aids[idx].loss==remaining-ally.men)
	g.action("集结")
	await draw(g)
	key(g,KEY_ESCAPE)
	assert(not g.layout.mode)
	print("PASS auxiliaries local UI, entry, ownership, casualties, return, report")
	g.begin("shu")
	a=s.armies[0]
	a.men=30000
	a.mix=[30000,0,0,0,0,0,0]
	s.contact(a,s.by_id[s.cfg.starts.wei.capital])
	s.event.aids=[]
	m=preload("res://game/battle/skirmish.gd").new()
	m.setup(s.encounter.build(s,false))
	assert(m.totals[0]==303 and m.present[0]==100 and m.reserves[0].size()==203)
	m.hurt(m.own().back(),9999)
	m.deploy()
	assert(m.present[0]==100 and m.reserves[0].size()==202)
	print("PASS cohorts 30000 soldiers, 300 companies, 3 generals and waves")
	g.begin("shu")
