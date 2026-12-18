extends RefCounted

func order(g, pos,shift=false,merge=false):
	if g.selected.is_empty():
		g.sim.msg("请先左键选择我军")
		return
	var plan=intent(g,pos,merge)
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
		if b.port>=0:g.sim.msg("船队在水上，请改选渡口或河道");return {}
		p=b.p
		target=id
		mode="追击" if b.side!=g.sim.player else "合并" if merge else "跟随"
	elif p in g.sim.cities:mode="入城" if not g.sim.hostile(p) else "攻城"
	if p<0:return {}
	return {p=p,mode=mode,target=target,units=g.selected.duplicate()}

func commit(g,plan,shift=false):
	if plan.units!=g.selected or not g.selected:return
	if g.sim.travel(g.selected,plan.p,shift,plan.mode,plan.target):g.follow=true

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
				if a.p==town.p or g.sim.path(a.p,town.p):
					dest=town.p
					break
			if dest>=0:g.sim.command(a,dest,false,"入城")
			else:g.sim.msg("没有可达的己方城市")
		else:
			g.sim.stop(a)
			if key=="驻扎" and not g.sim.stationed(a):a.camp=true;a.mode="扎营"

func facility(g):
	var a=g.sim.armies.get(g.selected.front()) if g.selected else null
	if a==null or a.p!=g.selected_build:g.sim.msg("请先派队伍到此处");return
	var type=g.sim.state.buildings[a.p]
	if g.sim.state.get("used"+str(a.p),-1)==g.sim.state.day:g.sim.msg("今日已使用");return
	match type:
		"农田":a.grain+=300
		"市集","矿场":g.sim.economy.deposit(g.sim.economy.nearest(g.sim,a.p),240,0)
		"兵营":g.sim.msg("请入城调配兵力");return
		"营寨":a.morale=100
		"烽火台":
			for unit in g.sim.armies.values():
				if unit.side!=g.sim.player:g.sim.msg("%s部在 %d 列 %d 行，兵力 %d"%[unit.names[0],unit.p%g.sim.w+1,int(unit.p/g.sim.w)+1,unit.men])
			g.panel="军报"
			return
		_:return
	g.sim.state["used"+str(a.p)]=g.sim.state.day
	g.sim.msg(type+"已完成补给")
