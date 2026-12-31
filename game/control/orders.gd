extends RefCounted

func order(g, pos,shift=false,merge=false):
	if g.carts.active(g):
		var uid=g.pick(pos)
		if uid in g.sim.armies and uid<10000:
			g.carts.send_food(g,uid)
		else:g.carts.order(g,g.carts.target(g,pos))
		return
	if g.selected.is_empty():
		g.sim.msg("请先左键选择我军")
		return
	var plan=intent(g,pos,merge)
	if plan and plan.mode=="合并" and g.selected.size()==1 and g.exchange.rules.nearby(g.sim,g.sim.armies.get(g.selected[0]),g.sim.armies.get(plan.target)):
		g.exchange.open(g,g.selected[0],plan.target)
		return
	if plan:commit(g,plan,shift)

func intent(g,pos,merge=false):
	var id=g.pick(pos)
	var p=g.hit(pos)
	var mode="行军"
	var target=-1
	if id>=30000:p=id-30000
	elif id>=20000:p=id-20000
	elif id>=10000:
		p=id-10000
		mode="入城" if not g.sim.hostile(p) else "攻城"
	elif id>=0:
		var b=g.sim.armies[id]
		if b.port>=0:g.sim.msg("船队在水上，请改选港口或河道");return {}
		p=b.p
		target=id
		mode="追击" if b.side!=g.sim.player else "合并" if merge else "跟随"
	elif p in g.sim.cities and g.sim.sight.seen(p):mode="入城" if not g.sim.hostile(p) else "攻城"
	if p<0:return {}
	return {p=p,mode=mode,target=target,units=g.selected.duplicate()}

func commit(g,plan,shift=false):
	if plan.units!=g.selected or not g.selected:return
	travel(g,plan.p,shift,plan.mode,plan.target)

func station(g,key):
	for k in g.selected.duplicate():
		if not k in g.sim.armies:continue
		var a=g.sim.armies[k]
		if a.retreat or a.port>=0:continue
		if key=="入城":
			var dest=-1
			var towns=g.sim.cities.values().filter(func(town):return town.side==g.sim.player)
			towns.sort_custom(func(x,y):return g.sim.point(x.p).distance_to(a.pos)<g.sim.point(y.p).distance_to(a.pos))
			for town in towns:
				if a.p==town.p or g.sim.path(a.p,town.p,a.side,g.sim.march_mix(a)):
					dest=town.p
					break
			if dest>=0:g.sim.command(a,dest,false,"入城")
			else:g.sim.msg("没有可达的己方城市")
		else:
			g.sim.stop(a)
			if key=="驻扎" and not g.sim.stationed(a):a.camp=true;a.mode="扎营"
	g.selected=g.selected.filter(func(uid):return uid in g.sim.armies)

func facility(g):
	var a=g.sim.armies.get(g.selected.front()) if g.selected else null
	if a==null or a.p!=g.selected_build:g.sim.msg("请先派队伍到此处");return
	var type=g.sim.state.buildings[a.p]
	if g.sim.state.get("used"+str(a.p),-1)==g.sim.state.day:g.sim.msg("今日已使用");return
	match type:
		"农田":
			var amount=mini(300,g.sim.grain_room(a))
			if not amount:g.sim.msg("携粮已满");return
			a.grain+=amount
		"市集","矿场":g.sim.economy.deposit(g.sim.economy.nearest(g.sim,a.p),240,0)
		"兵营":g.sim.msg("请入城调配兵力");return
		"营寨":a.morale=100
		"烽火台":
			for unit in g.sim.armies.values():
				if unit.side!=g.sim.player and g.sim.sight.army(g.sim,unit):g.sim.msg("%s部在 %d 列 %d 行，兵力 %d"%[unit.names[0],g.sim.sight.tile(g.sim,unit)%g.sim.w+1,int(g.sim.sight.tile(g.sim,unit)/g.sim.w)+1,unit.men])
			g.panel="军报"
			return
		_:return
	g.sim.state["used"+str(a.p)]=g.sim.state.day
	g.sim.msg(type+"已完成补给")

func travel(g,p,shift=false,mode="行军",target=-1,origin=-1):
	if g.carts.order(g,p):return
	var s=g.sim
	if p in s.barriers:
		s.msg(s.barrier_notice(p))
		return
	if p in s.frontier:
		s.msg(s.Frontier.NOTICE)
		return
	if origin>=0:
		if not s.port_action(s.cities[origin],"启航",g.selected,p):return
		g.panel=""
	elif not s.travel(g.selected,p,shift,mode,target,[]):return
	if g.before_map:g.leave_map()
	g.selected=g.selected.filter(func(uid):return uid in s.armies)
	g.wash.muted=g.selected.duplicate()
	g.follow=not g.selected.is_empty()
