extends RefCounted

func plan(s):
	var r=s.economy.rules.ai
	if not r.active or s.state.day<int(r.firstDay):return
	if s.state.get("ai_planned",-1)==s.state.day:return
	if (s.state.day-int(r.firstDay))%maxi(1,int(r.interval))!=0:return
	s.state.ai_planned=s.state.day
	s.state.ai_status={}
	for side in s.cfg.starts:
		if side==s.player or side in s.state.defeated:continue
		s.state.ai_status[side]=launch(s,side,r)

func launch(s,side,r):
	var targets=[]
	for a in s.armies.values():
		if a.side==side and a.has("objective"):targets.append(a.objective)
	if targets.size()>=int(r.maxArmies):return "在外部队已达上限"
	var choices=[]
	var ready=0
	for c in s.cities.values():
		if c.side!=side or not c.pool or c.food<700 or c.guard<r.reserve+950:continue
		var men=mini(int(r.forceLimit),mini(c.guard-int(r.reserve),int(c.guard*.7)))
		var threatened=s.armies.values().any(func(a):return a.side!=side and (a.get("objective",-1)==c.p or a.p in s.links[c.p]))
		if threatened:continue
		var officers=c.pool.filter(func(n):return s.heroes[n].injury<=0)
		if not officers:continue
		men=mini(men,s.heroes[officers.back()].command)
		ready+=1
		for d in s.cities.values():
			if d.side==side or d.p in targets:continue
			var steps=s.point(c.p).distance_to(s.point(d.p))/18.

			var ratio=men/float(maxi(d.guard,350))
			var merit=minf(ratio,3.)*2.0-steps*.65+(.35 if d.side==s.player else 0)
			choices.append([merit,c,d,men,officers.back()])
	choices.sort_custom(func(x,y):return x[0]>y[0])
	for option in choices:
		var c=option[1]
		var d=option[2]
		var path=s.path(c.p,d.p,side)
		if not path:continue
		var n=option[4]
		c.pool.erase(n)
		if c.gov==n:c.gov=c.pool.front() if c.pool else ""
		var men=option[3]
		c.guard-=men
		c.food-=600
		var uid=s.spawn(c.p,[n],men,side,"普通步兵",600)
		var a=s.armies[uid]
		a.departure=s.state.day
		a.origin=c.p
		a.objective=d.p
		a.mode="进攻"+d.title
		a.path=path
		s.state.ai_orders+=1
		var message="%s军 %s 率 %d 人自%s出征，目标%s"%[s.cfg.factions[side],n,men,c.title,d.title]
		s.msg(message)
		s.bulletin(c.p,"出征",message,uid)
		return "已出征"
	return "无可达目标" if ready else "休整中，暂无可调兵将或粮草"

func resettle(s,side,names,men,grain,p):
	var best=null
	var dist=INF
	for c in s.cities.values():
		if c.side!=side:continue
		var d=s.point(c.p).distance_to(s.point(p))
		if d<dist:dist=d;best=c
	if best!=null:
		best.guard+=men
		best.food+=grain
		best.pool.append_array(names)
		if not best.gov and best.pool:best.gov=best.pool.front()
	else:
		for n in names:s.heroes[n].status="流亡"

func siege(s,a,c):
	var attack=s.power(a.names,a.men,a.morale)
	var defense=s.power(c.pool,c.guard,90)*(1+c.wall*.005)
	var atk=s.growth.best(s,a.names)
	var def=s.growth.best(s,c.pool)
	attack*=s.growth.factor(atk)
	defense*=s.growth.factor(def)
	var won=c.guard<=0 or s.rng.randf()<clampf(attack/(attack+defense),.08,.93)
	var source=s.cfg.factions[a.side]+ "军"+a.names[0]
	var notice=c.side==s.player
	var own=c.guard
	var other=a.men
	var defenders=c.pool.duplicate()
	var attackers=a.names.duplicate()
	var lost=own if won else mini(maxi(0,own-1),ceili(other*.26))
	var kill=mini(other-1,ceili(own*.31)) if won else ceili(other*.63)
	kill=ceili(kill*s.growth.loss(atk))
	if not won:lost=ceili(lost*s.growth.loss(def))
	s.growth.battle(s,attackers,won)
	s.growth.battle(s,defenders,not won)
	s.state.ai_battles+=1
	if won:
		var old=c.side
		c.side=a.side
		resettle(s,old,c.pool,0,0,c.p)
		c.pool=a.names.duplicate()
		c.gov=c.pool[0]
		c.guard=a.men-kill
		c.order=46
		c.tax=1
		c.policy=1
		c.food+=a.grain
		s.revision+=1
		s.state.ai_captures+=1
		s.msg(source+"攻克"+c.title+"，守将撤离")
	else:
		c.guard-=lost
		resettle(s,a.side,a.names,a.men-kill,a.grain,a.p)
		s.msg(c.title+"守军击退"+source)
	s.scouting[a.id]={action="攻克" if won else "攻城败退",p=c.p,men=a.men-kill,place=c.title,own=notice}
	s.armies.erase(a.id)
	if not notice:s.bulletin(c.p,"战况",source+("攻克" if won else "未能攻克")+c.title)
	if notice:
		s.event={kind="战报",win=not won,own=own,other=other,left=defenders,right=attackers,lost=lost,kill=kill,title=source,ltext=c.title+("失守，守将撤离" if won else "守城成功"),rtext="进驻城池" if won else "残部撤回",defense=true,p=c.p,plan=def,enemy_plan=atk}
	s.outcomes()

func move(s,a,dt):
	if not a.has("objective") or not a.path or a.get("rest",0.)>0:
		if a.has("rest"):a.rest-=dt
		return
	var p=a.path.front()
	for b in s.armies.values():
		if b.side==a.side or b.port>=0:continue
		if b.p!=p and b.p!=a.p and b.p not in s.links[a.p]:continue
		if b.side==s.player:
			if b.retreat or a.p==b.p:continue
			a.rest=4.
			s.contact(b,a.p,a.id)
			return
		if b.p!=p:continue
		var winner=a if s.power(a.names,a.men,a.morale)*s.growth.factor(s.growth.best(s,a.names))>=s.power(b.names,b.men,b.morale)*s.growth.factor(s.growth.best(s,b.names)) else b
		var loser=b if winner.id==a.id else a
		s.growth.battle(s,winner.names,true)
		s.growth.battle(s,loser.names,false)
		winner.men=maxi(1,winner.men-ceili(loser.men*.25*s.growth.loss(s.growth.best(s,winner.names))))
		resettle(s,loser.side,loser.names,int(loser.men*.35),loser.grain,loser.p)
		s.scouting[loser.id]={action="交战败退",p=p,men=int(loser.men*.35),place="败于"+winner.names[0]+"部"}
		s.scouting[winner.id]={action="击退"+loser.names[0],p=p,men=winner.men}
		s.armies.erase(loser.id)
		s.msg(winner.names[0]+"击退"+loser.names[0]+"部")
		return
	if p in s.cities and s.cities[p].side!=a.side:
		siege(s,a,s.cities[p])
		return
	var q=s.point(p)
	a.dir=(q-a.pos).normalized()
	a.pos=a.pos.move_toward(q,dt*s.speed(a)/s.cost(a.p,p))
	if a.pos.distance_to(q)>.01:return
	a.p=p
	a.scout_steps=a.get("scout_steps",0)+1
	a.path.pop_front()
	if a.path.is_empty():
		s.scouting[a.id]={action="收兵",p=p,men=a.men,place=s.cities[p].title if p in s.cities else "抵达目的地"}
		resettle(s,a.side,a.names,a.men,a.grain,p)
		s.armies.erase(a.id)
