extends RefCounted

func order(g, pos,shift=false,merge=false):
	if g.carts.active(g):
		g.carts.order(g,g.carts.target(g,pos))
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
		if b.port>=0:g.sim.msg("船队在水上，请改选渡口或河道");return {}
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
		"农田":a.grain+=300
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

var pending={}

func travel(g,p,shift=false,mode="行军",target=-1,origin=-1):
	if g.carts.order(g,p):return
	var s=g.sim
	if p in s.barriers:
		s.msg(s.barrier_notice(p))
		return
	if p in s.frontier:
		s.msg(s.Frontier.NOTICE)
		return
	var plan={p=p,shift=shift,mode=mode,target=target,origin=origin,units=g.selected.duplicate(),panel=g.panel,missing={},need=0}
	for uid in plan.units:
		var a=s.armies.get(uid)
		if not a or uid==target or a.side!=s.player or a.retreat or a.port>=0 or a.voyage:continue
		if a.p==p or a.p not in s.cities or s.cities[a.p].side!=s.player or a.pos.distance_to(s.point(a.p))>=.1:continue
		if origin>=0 and (a.p!=origin or s.points(a)<=0):continue
		var gap=s.grain_base(a)-a.grain
		if gap>0:
			plan.missing[uid]=gap
			plan.need+=gap
		if origin>=0:break
	if plan.need:
		pending=plan
		g.panel="出城粮草"
		g.hud.buttons=[]
		return
	send_order(g,plan,false)

func warning_panel(h):
	h.window("出城 · 随军粮不足")
	h.center(720,218,"%d 支队伍携粮低于出征标准"%pending.missing.size(),24,h.gold)
	var i=0
	for uid in pending.missing:
		var a=h.s.armies[uid]
		h.center(720,280+i*42,"%s队      携粮 %d / %d      缺 %d 粮"%[a.names[0],a.grain,h.s.grain_base(a),pending.missing[uid]],19,h.white)
		i+=1
		if i==4:break
	if pending.missing.size()>4:h.center(720,446,"另有 %d 支队伍携粮不足"%(pending.missing.size()-4),16,h.muted)
	var grain=available(h.s,pending)
	var gap=maxi(0,pending.need-grain)
	h.center(720,480,"驻地可补 %d    补齐需 %d 粮"%[grain,pending.need]+("    还缺 %d 粮"%gap if gap else ""),20,h.gold)
	h.center(720,523,"离城后消耗随军粮，缺粮可能逃兵，连续断粮三回合将解散。",17,h.mist)
	h.button(330,584,225,"返回","关闭")
	h.button(608,584,225,"仍然出发","仍然出发",h.pale)
	h.button(886,584,225,"补足后出发","补足后出发",h.jade,gap==0)

func available(s,plan):
	var used={}
	var total=0
	for uid in plan.missing:
		var a=s.armies.get(uid)
		if not a or a.p not in s.cities:continue
		var c=s.cities[a.p]
		if c.side!=a.side or s.war.current(s,c):continue
		var amount=mini(plan.missing[uid],c.grain-used.get(a.p,0))
		used[a.p]=used.get(a.p,0)+amount
		total+=amount
	return total

func answer(g,key):
	if key not in ["关闭","仍然出发","补足后出发"]:return
	var plan=pending
	if key=="补足后出发" and plan.need>available(g.sim,plan):return
	pending={}
	g.panel=plan.panel
	g.hud.buttons=[]
	if key!="关闭" and plan.units==g.selected:send_order(g,plan,key=="补足后出发")

func send_order(g,plan,fill):
	var s=g.sim
	var sent=[]
	if plan.origin>=0:
		if not s.port_action(s.cities[plan.origin],"启航",g.selected,plan.p):return
		sent.append(g.selected.front())
		g.panel=""
	elif not s.travel(g.selected,plan.p,plan.shift,plan.mode,plan.target,sent):return
	if fill:
		for uid in sent:
			if uid not in s.armies:continue
			var a=s.armies[uid]
			if uid not in plan.missing or not (a.path or a.voyage or a.port>=0):continue
			var food=mini(plan.missing[uid],maxi(0,s.grain_base(a)-a.grain))
			s.cities[a.p].grain-=food
			a.grain+=food
		s.revision+=1
	if g.before_map:g.leave_map()
	g.selected=g.selected.filter(func(uid):return uid in s.armies)
	g.follow=not g.selected.is_empty()
