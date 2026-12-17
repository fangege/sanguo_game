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
		var budget=s.recruits.plan(s,side) if s.eras.year_of(s.state)!="legacy" else 99999
		if s.economy.modern:
			var totals=s.recruits.balance(s,side)
			var runway=s.economy.funds[side]/float(maxi(1,totals.salary+totals.field))
			if runway<3:budget=0
			elif runway<6:budget=int(budget*.5)
			elif runway>=12:budget+=mini(int(s.economy.funds[side]/20),900)
		s.state.ai_status[side]=launch(s,side,r,budget)
		if s.eras.year_of(s.state)!="legacy" and s.total(side)>=10 and s.state.ai_status[side]=="已出征":
			var b=s.recruits.balance(s,side)
			if b.net>0 and s.economy.funds[side]>=20*(b.field+b.salary):
				for front in mini(4,int(s.total(side)/7)):
					if launch(s,side,r,int(b.net)+600)!="已出征":break

func launch(s,side,r,budget=99999):
	if budget<30:return "保留军费，暂停扩军"
	var targets=[]
	for a in s.armies.values():
		if a.side==side and a.has("objective"):targets.append(a.objective)
	var limit=int(r.maxArmies) if s.eras.year_of(s.state)=="legacy" else maxi(2,ceili(s.total(side)*.65))
	if targets.size()>=limit:return "在外部队已达上限"
	var small=s.total(side)<=4
	var capital=s.by_id[s.cfg.starts[side].capital]
	var choices=[]
	var ready=0
	for c in s.cities.values():
		if c.side!=side or not c.pool or s.economy.grain[c.side]<700 or c.guard<r.reserve+950:continue
		var modern=s.eras.year_of(s.state)!="legacy"
		var men=mini(10000 if modern else int(r.forceLimit),mini(c.guard-int(r.reserve),int(c.guard*(.52 if small else .7))))
		if small and c.p==capital:
			# Keep a home guard rather than committing the last defenders.
			men=mini(men,c.guard-2800)
			if men<950:continue
		var threatened=s.armies.values().any(func(a):return a.side!=side and not s.at_peace(side,a.side) and (a.get("objective",-1)==c.p or a.p in s.links[c.p]))
		if threatened:continue
		var officers=c.pool.filter(func(n):return s.heroes[n].injury<=0)
		if not officers:continue
		if modern:
			officers.sort_custom(func(x,y):return s.heroes[x].command-(1600 if x==c.gov else 0)>s.heroes[y].command-(1600 if y==c.gov else 0))
			if officers.size()==1 and (c.guard<3000 or small):continue
		var group=[officers.front() if modern else officers.back()]
		var allowed=budget
		if modern and c.gov in group:allowed=maxi(0,budget-ceili(s.economy.limits(c).coin*s.heroes[c.gov].politics*.0011))
		if modern:men=mini(men,int(allowed*1000/s.economy.PAY.min()))
		else:men=mini(men,mini(int(allowed*1000/s.economy.scale.fieldPay),int(s.economy.grain[side]/8)*10))
		if modern:
			for n in officers:
				if n in group or n==c.gov or group.size()==3:continue
				if men-s.capacity(group)>=800:group.append(n)
		men=mini(men,s.capacity(group))
		if men<500:continue
		ready+=1
		for d in s.cities.values():
			var relief=s.war.current(s,d) if modern else null
			if relief:
				if d.side!=side and (not s.alliance.linked(s,side,d.side) or not s.peace.fighting(s,side,relief.side)):continue
				if relief.p in targets or relief.p==c.p:continue
				choices.append([18.+men/float(relief.men)-s.point(c.p).distance_to(relief.pos)*.03,c,d,men,group,relief.p])
				continue
			if d.side==side or s.at_peace(side,d.side) or d.p in targets:continue
			var steps=s.point(c.p).distance_to(s.point(d.p))/18.

			var ratio=men/float(maxi(d.guard,350))
			if modern and men<s.war.minimum(d):continue
			if small and ratio<1.05:continue
			if modern and not small and ratio<.65 and not s.peace.fighting(s,side,d.side):continue
			var merit=minf(ratio,3.)*2.0-steps*.65+(.35 if d.side==s.player else 0)
			if modern and s.peace.fighting(s,side,d.side):merit+=2.5
			if s.alliance.partner(s,side) and s.peace.fighting(s,side,d.side):merit+=1.5
			if modern:
				var risk=s.war.bonus(d)
				var turns=s.war.DAYS[s.war.tier(d)]
				var cost=men*(steps*.012+turns*.18)*s.economy.PAY.min()/60.
				if cost>s.economy.funds[side] or (small and ratio<1.+risk*.5):continue
				merit+=s.economy.limits(d).coin*.001-risk-turns*.18
				if small and s.state.get("fronts",{}) and not s.peace.fighting(s,side,d.side):merit-=1.5
			choices.append([merit,c,d,men,group,d.p])
	choices.sort_custom(func(x,y):return x[0]>y[0])
	for option in choices:
		var c=option[1]
		var d=option[2]
		var path=s.path(c.p,option[5],side)
		if not path:continue
		var group=option[4]
		var mix=s.corps.plan(s,c,null,group,option[3])
		if s.corps.total(mix)<500:continue
		if s.economy.modern:
			var relief=option[5]!=d.p
			var need=s.corps.total(mix)
			if not relief and need<s.war.minimum(d):continue
			var cost=s.war.equipment(mix)
			var rounds=0 if relief else s.war.days(d,mix,need)
			if not relief and s.armies.values().any(func(b):return b.side==d.side and s.point(b.p).distance_to(s.point(d.p))<40 and b.men>need and not b.has("block")):continue
			var travel=ceili(s.route_steps(c.p,path)/10.)
			var e=s.economy
			var allowed=budget
			if c.gov in group:allowed-=ceili(e.limits(c).coin*s.heroes[c.gov].politics*.0011)
			if e.wage(need,mix)>allowed:continue
			if e.funds[side]<cost+rounds*e.wage(need,mix,180)+travel*e.wage(need,mix,120):continue
			var supply=rounds*e.upkeep(need,mix,e.FOOD,180)+travel*e.upkeep(need,mix,e.FOOD,120)
			if mini(e.grain[side],e.provisions(need,mix))<supply:continue
			s.economy.funds[side]-=cost
		c.mix=s.corps.add(c.mix,mix,-1)
		for n in group:
			c.pool.erase(n)
			c.leaders.erase(n)
		s.economy.appoint(s,c)
		var men=s.corps.total(mix)
		c.guard-=men
		var supplies=mini(s.economy.grain[side],s.economy.provisions(men,mix))
		s.economy.grain[side]-=supplies
		var uid=s.spawn(c.p,group,men,side,"普通步兵",supplies)
		var a=s.armies[uid]
		a.mix=mix
		a.departure=s.state.day
		a.origin=c.p
		a.objective=option[5]
		if option[5]!=d.p:
			a.relief=true
			s.state.aid_orders=s.state.get("aid_orders",0)+1
		a.mode=("解围" if option[5]!=d.p else "进攻")+d.title
		a.path=path
		s.state.ai_orders+=1
		var message="%s军 %s 率 %d 人自%s出征，目标%s"%[s.side_name(side),group[0],men,c.title,d.title]
		s.msg(message)
		s.bulletin(c.p,"出征",message,uid)
		return "已出征"
	return "无可达目标" if ready else "休整中，暂无可调兵将或粮草"

func resettle(s,side,names,men,grain,p,mix=[]):
	var best=null
	var dist=INF
	for c in s.cities.values():
		if c.side!=side:continue
		var d=s.point(c.p).distance_to(s.point(p))
		if d<dist:dist=d;best=c
	if best!=null:
		var take=mini(men,s.economy.free_beds(best))
		if mix:best.mix=s.corps.add(s.corps.sync(best),s.corps.portion(mix,take))
		best.guard+=take
		s.corps.sync(best)
		var excess=men-take
		for c in s.cities.values():
			if not excess:break
			if c.side!=side or c==best:continue
			var number=mini(excess,s.economy.free_beds(c))
			if mix:c.mix=s.corps.add(s.corps.sync(c),s.corps.portion(mix,number))
			c.guard+=number
			excess-=number
		if excess:best.pop=mini(s.economy.limits(best).pop,best.pop+excess)
		s.economy.deposit(best,0,grain)
		best.pool.append_array(names)
		s.economy.appoint(s,best)
	else:
		for n in names:s.recruits.release(s,n)

func offer(s,a,p):
	var ferry=p in s.state.fords
	var c=s.state.fords[p] if ferry else s.cities[p]
	if s.at_peace(a.side,c.side) or c.side!=s.player:return false
	if (c.men if ferry else c.guard)<=0:
		s.notify_attack(a.side,p,a.id,true)
		return not s.event.is_empty()
	var d={"names":[],"men":c.men,"power":c.men,"plan":0} if ferry else s.economy.line(s,c)
	var count=c.men if ferry else c.guard
	var atk=s.growth.best(s,a.names)
	var enemy=s.economy.army_force(s,a,null if ferry else c)*s.growth.factor(atk)
	s.event={kind="提示",protect=true,id=a.id,f=a.id,p=p,left=d.names.duplicate(),right=a.names.duplicate(),title=a.names[0]+"军",own=count,other=a.men,force_left=d.power*count/maxf(1,d.men),force_right=enemy,enemy_plan=atk,rank=0}
	s.growth.forecast(s.event,d.plan)
	s.notify_attack(a.side,p,a.id)
	return true

func siege(s,a,c,manual={}):
	if s.at_peace(a.side,c.side):return
	var atk=s.growth.best(s,a.names)
	var def=s.economy.line(s,c).plan
	var source=s.side_name(a.side)+"军"+a.names[0]
	var notice=c.side==s.player
	var old=c.side
	var garrison=c.pool.duplicate()
	var fates={}
	var attackers=a.names.duplicate()
	var attack={}
	if manual:
		attack={win=not manual.win,lost=manual.kill,kill=manual.lost,rounds=manual.rounds,aids=manual.get("aids",[])}
	if not notice and not manual:
		attack=s.muster.bots(s,a,c,c.p)
	var battle=s.economy.assault(s,c,a,atk,attack)
	if manual:a.mix=manual.survivors[-2].duplicate()
	var won=battle.win
	if battle.other:
		s.state.assaults=s.state.get("assaults",0)+1
		if won:s.state.taken=s.state.get("taken",0)+1
	var own=battle.other
	var other=battle.own
	var defenders=battle.foes
	var lost=battle.kill
	var kill=battle.lost
	s.state.ai_battles+=1
	if won:
		c.side=a.side
		c.pool=a.names.duplicate()
		c.gov=c.pool[0]
		c.leaders=[]
		s.casualties(garrison.duplicate(),true,true,old,a.side,c.p,fates)
		c.guard=mini(s.economy.limits(c).guard,a.men)
		c.mix=s.corps.portion(s.corps.sync(a),c.guard)
		s.economy.appoint(s,c)
		s.economy.deposit(c,0,a.grain)
		s.revision+=1
		s.state.ai_captures+=1
		s.msg(source+"攻克"+c.title)
	else:
		if a.men>0:resettle(s,a.side,a.names,a.men,a.grain,a.p,s.corps.sync(a))
		else:s.casualties(a.names,true,true,a.side,old,c.p,fates)
		s.msg(c.title+"守军击退"+source)
	s.scouting[a.id]={action="攻克" if won else "攻城败退",p=c.p,men=a.men,place=c.title,own=notice}
	s.armies.erase(a.id)
	var bench=garrison.filter(func(n):return n not in defenders)
	var report={impact=battle.impact,win=not won,own=own,other=other,left=defenders,left_bench=bench,right=attackers,lost=lost,kill=kill,title=source,defense=true,waves=battle.waves,detail=battle.detail,wall_loss=battle.wall_loss,p=c.p,plan=def,enemy_plan=atk,fates=fates}
	if attack.has("aids"):
		report.aids=attack.aids
		for r in report.aids:r.side=1-r.side
	if manual:
		report.manual=manual.duplicate()
		if not won and manual.has("survivors"):c.mix=manual.survivors[-1].duplicate()
	s.corps.sync(c)
	s.chronicle(report,old,a.side)
	if notice:s.event=report
	s.outcomes()

func secure(s,a,p,manual={}):
	if s.borrowed(a.side,p):return true
	if s.protected_at(a.side,p):return false
	if s.river.owner(s,p)==a.side:return true
	if p not in s.state.fords:return false
	var post=s.state.fords[p]
	var side=post.side
	var won=not manual.win if manual else a.men>post.men
	var report={win=not won,p=p,title=post.title,left=[],right=a.names.duplicate(),own=post.men,other=a.men,fates={}}
	if not won:
		post.men=maxi(1,post.men-(manual.lost if manual else ceili(a.men*.25)))
		report.lost=report.own-post.men
		report.kill=a.men
		s.casualties(a.names,true,true,a.side,side,p,report.fates)
		s.armies.erase(a.id)
	else:
		report.lost=post.men
		report.kill=manual.kill if manual else ceili(post.men*.35)
		a.men-=report.kill
		s.river.capture(s,p,a.side)
	if manual:report.manual=manual.duplicate()
	s.chronicle(report,side,a.side)
	if side==s.player:s.event=report
	return won

func move(s,a,dt):
	if a.get("landed",-1)==s.state.day or a.has("block"):return
	if a.get("relief",false) and not s.armies.values().any(func(b):return b.has("block") and b.p==a.objective):
		s.peace.cancel(s,a)
		return
	if s.economy.modern and not a.grain:
		s.peace.cancel(s,a)
		return
	if not a.has("objective") or not a.path or a.get("rest",0.)>0:
		if a.has("rest"):a.rest-=dt
		return
	var p=a.path.front()
	if s.barred(a,p):s.peace.cancel(s,a);return
	var landed=false
	if s.occupied(a,p):
		if a.path.size()<2 or s.occupied(a,a.path[1]) or s.edge(a.p,p) in s.crossings or s.edge(p,a.path[1]) in s.crossings:
			a.pos=s.point(a.p)
			return
		if a.pos.distance_to(s.point(p))<.01:
			a.path.pop_front()
			p=a.path.front()
			if s.barred(a,p):s.peace.cancel(s,a);return
	if s.edge(a.p,p) in s.crossings:
		if a.port<0:
			if a.p in s.state.fords and offer(s,a,a.p):return
			if not secure(s,a,a.p):return
			a.bank=a.p
			a.port=a.p
			a.voyage=s.passage(a.p,p)
			return
		var waypoint=s.point(a.voyage.front())
		a.dir=(waypoint-a.pos).normalized()
		a.pos=a.pos.move_toward(waypoint,dt*s.sailing(a))
		if a.pos.distance_to(waypoint)>.01:return
		a.voyage.pop_front()
		if a.voyage:return
		s.river.land(s,a)
		a.p=p
		landed=true
	for b in s.armies.values():
		if b.side==a.side or s.at_peace(a.side,b.side) or b.port>=0:continue
		if b.p!=p and b.p!=a.p and b.p not in s.links[a.p]:continue
		if b.side==s.player:
			if b.p!=p and not s.peace.fighting(s,a.side,b.side) and s.river.owner(s,a.objective)!=b.side:continue
			if b.retreat or (a.p==b.p and not landed):continue
			a.rest=4.
			s.contact(b,a.p,a.id)
			return
		if b.p!=p:continue
		if a.get("relief",false) and b.has("block"):s.state.aid_fights=s.state.get("aid_fights",0)+1
		var auto=s.muster.bots(s,a,b,p)
		var wins=auto.win if auto else s.economy.army_force(s,a)*s.growth.factor(s.growth.best(s,a.names))>=s.economy.army_force(s,b)*s.growth.factor(s.growth.best(s,b.names))
		var winner=a if wins else b
		var loser=b if winner.id==a.id else a
		s.growth.battle(s,winner.names,true)
		s.growth.battle(s,loser.names,false)
		var before=winner.men
		winner.men=maxi(1,winner.men-ceili(loser.men*.25*s.growth.loss(s.growth.best(s,winner.names))))
		var report={p=p,win=true,title="野战",left=winner.names.duplicate(),right=loser.names.duplicate(),own=before,other=loser.men,lost=before-winner.men,kill=loser.men-int(loser.men*.35)}
		if auto:
			report.aids=auto.aids
			if not wins:
				for r in report.aids:r.side=1-r.side
		s.corps.sync(winner)
		s.chronicle(report,winner.side,loser.side)
		resettle(s,loser.side,loser.names,int(loser.men*.35),loser.grain,loser.p,s.corps.sync(loser))
		s.scouting[loser.id]={action="交战败退",p=p,men=int(loser.men*.35),place="败于"+winner.names[0]+"部"}
		s.scouting[winner.id]={action="击退"+loser.names[0],p=p,men=winner.men}
		if loser.has("block"):s.state.relief=s.state.get("relief",0)+1
		s.armies.erase(loser.id)
		s.msg(winner.names[0]+"击退"+loser.names[0]+"部")
		return
	if p in s.cities and s.cities[p].side!=a.side and not s.borrowed(a.side,p):
		if s.economy.modern and s.cities[p].guard>0:
			if landed:
				a.p=a.get("bank",a.p)
				a.pos=s.point(a.p)
			s.war.start(s,a,s.cities[p])
		elif not offer(s,a,p):siege(s,a,s.cities[p])
		return
	var q=s.point(p)
	if not landed:a.dir=(q-a.pos).normalized()
	a.pos=a.pos.move_toward(q,dt*s.speed(a)/s.cost(a.p,p))
	if a.pos.distance_to(q)>.01:return
	if s.occupied(a,p):return
	if p in s.state.fords and (offer(s,a,p) or not secure(s,a,p)):return
	a.p=p
	a.scout_steps=a.get("scout_steps",0)+1
	a.path.pop_front()
	if a.path.is_empty():
		s.scouting[a.id]={action="收兵",p=p,men=a.men,place=s.cities[p].title if p in s.cities else "抵达目的地"}
		resettle(s,a.side,a.names,a.men,a.grain,p)
		s.armies.erase(a.id)
