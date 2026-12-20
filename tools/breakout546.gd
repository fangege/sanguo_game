extends SceneTree

func _initialize():
	call_deferred("run")

func has_key(h,key):
	return h.buttons.any(func(row):return row[1]==key)

func setup(g,ratio):
	g.begin("wei","228")
	var s=g.sim
	var c=s.cities[s.home()]
	s.armies[0].p=c.p
	s.armies[0].pos=s.point(c.p)
	s.armies[0].station=c.p
	var other=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var attacker=other.pool.pop_front()
	s.economy.appoint(s,other)
	var men=c.guard
	for team in s.my_units():
		if team.p==c.p:men+=team.men
	var id=s.spawn(other.p,[attacker],men*ratio,other.side,"普通步兵",2000)
	assert(s.regent.offer(s,s.armies[id],c.p))
	return c

func count(s):
	var n=0
	for c in s.cities.values():
		if c.side==s.player:n+=c.guard
	for a in s.my_units():n+=a.men
	return n

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var s=g.sim
	var rules=s.encounter.settlement
	for pair in [[500,100],[1000,100],[1500,88],[2000,75],[3000,50],[4000,25],[5000,0],[6000,0]]:
		assert(rules.escape_chance(1000,pair[0])==pair[1])
	for success in [true,false]:
		var c=setup(g,1 if success else 3)
		var total=count(s)
		var attack=s.event.id
		var team=s.armies[0]
		var before=c.pop
		g.hud.queue_redraw()
		await process_frame
		await process_frame
		assert(has_key(g.hud,"突围") and not has_key(g.hud,"撤退"))
		var state=s.rng.state
		g.action("突围")
		var plan=s.event.escape
		assert(plan.to>=0 and plan.odds==(100 if success else 50))
		assert(0 in plan.losses and plan.own>c.guard)
		g.hud.queue_redraw()
		await process_frame
		await process_frame
		assert(has_key(g.hud,"确认突围") and not has_key(g.hud,"自动战斗"))
		g.action("取消突围")
		assert(not s.event.has("escape") and s.rng.state==state and s.event.kind=="提示")
		g.action("突围")
		if not success:
			var probe=RandomNumberGenerator.new()
			for i in 100:
				probe.seed=i
				if probe.randi_range(1,100)>50:
					s.rng.seed=i
					break
		g.action("确认突围")
		assert(s.event.kind=="战报" and not s.event.win and c.side=="shu" and attack not in s.armies)
		assert(s.event.lost==(plan.lost if success else plan.own))
		assert(c.pop<before and s.event.kill==0 and s.event.escape_result in s.state.bulletins[0].body)
		assert(count(s)==total-s.event.lost-(plan.retired if success else 0))
		if success:
			assert(team.p==plan.to and s.stationed(team) and s.points(team)==0)
			for n in plan.names:assert(n in s.cities[plan.to].pool or s.my_units().any(func(a):return n in a.names))
		else:
			assert(0 not in s.armies)
			assert(s.heroes["曹操"].status!="阵亡")
		assert(not rules.escape(s))
		g.hud.queue_redraw()
		await process_frame
		await process_frame
		assert(has_key(g.hud,"返回地图") and not has_key(g.hud,"突围"))
		print(s.event.note)
		g.action("返回地图")
		var path="user://breakout546.test"
		assert(s.save_game(path) and s.load_game(path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Check both sides of the inclusive 75% threshold. Support stays out of the roll.
	for roll in [75,76]:
		var origin=setup(g,2)
		s.officer("测试援军")
		var helper=s.spawn(s.links[origin.p][0],["测试援军"],2000,"shu","普通步兵",2000)
		var old=s.armies[helper].duplicate(true)
		s.muster.scan(s,s.event)
		g.action("突围")
		assert(s.event.escape.odds==75 and s.event.escape.lost==2560)
		var probe=RandomNumberGenerator.new()
		for seed_value in 10000:
			probe.seed=seed_value
			if probe.randi_range(1,100)==roll:
				s.rng.seed=seed_value
				break
		g.action("确认突围")
		assert(s.event.escape_result.begins_with("突围成功")== (roll==75))
		assert(s.armies[helper]==old)
		var snapshot=s.event.duplicate(true)
		g.action("确认突围")
		assert(snapshot==s.event)
	var city=setup(g,2)
	assert(rules.escape_plan(s).odds==75)
	s.event.protect=false
	assert(not rules.escape_plan(s))
	s.event.protect=true
	for t in s.cities.values():
		if t.side==s.player and t.p!=city.p:t.side="wu"
	g.action("突围")
	assert(s.event.escape.to<0 and not rules.escape(s))
	print("PASS breakout546")
	quit()
