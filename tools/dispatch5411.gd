extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var s=g.sim
	var c=s.cities.values().filter(func(t):return t.side==s.player and t.pool and t.guard>=100).front()
	var n=c.pool.back()
	var kind=g.kinds[0]
	var before=c.guard
	assert(s.dispatch(c,[n],-1,kind)==-1 and s.dispatch(c,[],0,kind)==-1)
	for amount in [1,49,99,100]:
		var key=s.dispatch(c,[n],amount,kind)
		assert(key>=0 and c.guard==before-amount)
		var unit=s.armies[key]
		assert(unit.men==amount and unit.grain>0)
		assert(s.command(unit,c.p,false,"入城") and s.disband(key) and c.guard==before)
	print("PASS 1,49,99,100")
	g.open_city(c.p)
	g.action("出征")
	g.action("将/"+n)
	g.action("仅武将")
	assert(g.troops==0 and g.draft==[n])
	g.action("全军")
	assert(g.troops>0)
	g.slide_troops(189.)
	assert(g.troops==0)
	g.action("加兵")
	g.action("减兵")
	assert(g.troops==0)
	g.layout.begin(g,"分兵")
	g.layout.action(g,"清空")
	assert(not g.layout.issue(g))
	g.layout.action(g,"应用")
	c.guard=0
	s.corps.sync(c)
	var gold=s.economy.funds[c.side]
	var food=s.economy.grain[c.side]
	g.action("确认出征")
	var id=g.selected.front()
	var a=s.armies[id]
	assert(a.men==0 and a.names==[n] and not a.grain and n not in c.pool and not c.guard)
	assert(s.economy.funds[c.side]==gold and s.economy.grain[c.side]==food)
	assert(not s.supply_alarm(a) and s.grain_base(a)==0)
	for i in 5:s.feed_armies()
	assert(s.armies.has(id) and a.men==0)
	assert(s.save_game("user://dispatch5411.save") and s.load_game("user://dispatch5411.save"))
	a=s.armies[id]
	assert(not a.men and a.names==[n])
	var enemy=s.cities.values().filter(func(t):return s.hostile(t.p)).front()
	assert(not s.command(a,enemy.p,false,"攻城") and not s.event)
	var target=null
	var best=999
	for city in s.cities.values():
		if city.side!=s.player or city.p==a.p or city.pool.size()>=s.economy.limits(city).staff:continue
		var path=s.path(a.p,city.p)
		if path and path.size()<best and not path.any(func(p):return s.hostile(p)):
			target=city
			best=path.size()
	assert(target!=null)
	print("route ",s.cities[a.p].title," -> ",target.title)
	assert(s.command(a,target.p,false,"入城"))
	for tick in 1200:
		if s.stationed(a):break
		if s.points(a)==0:
			s.state.day+=1
			s.feed_armies()
		s.run(.125,"player")
	assert(s.stationed(a) and a.p==target.p and s.disband(id) and n in target.pool)
	g.begin("wu")
	s=g.sim
	c=s.cities[s.home()]
	var group=c.pool.slice(0,3)
	assert(group.size()==3)
	id=s.dispatch(c,group,0,g.kinds[0])
	assert(id>=0)
	a=s.armies[id]
	s.economy.rules.ai.active=false
	for i in 4:s.daily()
	assert(id in s.armies and a.men==0 and a.names==group)
	assert(s.command(a,c.p,false,"入城"))
	g.transfer.begin(g,id)
	g.transfer.soldiers=49
	g.transfer.food=10
	assert(g.transfer.commit(s,group) and a.men==49 and a.grain==10)
	g.transfer.soldiers=0
	g.transfer.food=0
	assert(g.transfer.commit(s,group) and a.men==0 and a.grain==0)
	g.transfer.leave(g)
	assert(s.disband(id))
	print("PASS dispatch5411")
	quit()
