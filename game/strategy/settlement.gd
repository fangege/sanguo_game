extends RefCounted

func apply(s,manual):
	if s.event.get("kind")!="提示":return
	var e=s.event
	manual=s.muster.prepare(s,e,manual)
	var a=s.armies[e.id]
	if e.get("protect",false):
		if e.p in s.state.fords:secure(s,a,e.p,manual)
		else:siege(s,a,s.cities[e.p],manual)
		return
	var b=s.armies[e.f] if e.f>=0 else s.state.fords[e.p] if e.f==-2 else s.cities[e.p]
	e.fates={}
	e.opponent=b.side
	a.mix=manual.survivors[-1].duplicate()
	if e.f>=0:b.mix=manual.survivors[-2].duplicate()
	e.manual=manual.duplicate()
	if e.f==-1:
		var result=s.economy.assault(s,b,a,e.plan,manual)
		b.mix=manual.survivors[-2].duplicate()
		e.merge(result,true)
		e.bench=e.bench.filter(func(n):return n not in result.foes)
		e.right=result.foes
		a.morale=clampi(a.morale+(5 if e.win else -25),10,100)
		s.casualties(a.names,not e.win,a.men==0,s.player,b.side,e.p,e.fates)
		if e.win:
			var displaced=b.pool.duplicate()
			b.pool.clear()
			s.state.conquests+=1
			b.side=s.player
			s.casualties(displaced,true,true,e.opponent,s.player,e.p,e.fates)
			b.gov=""
			s.economy.appoint(s,b)
			s.revision+=1
		finish_battle(s,e,a,e.win)
		return
	var win=manual.win
	e.lost=manual.lost
	e.kill=manual.kill
	s.growth.battle(s,e.left,win)
	s.growth.battle(s,e.right,not win)
	a.men-=e.lost
	a.morale=clampi(a.morale+(5 if win else -25),10,100)
	for n in a.names:s.heroes[n].energy=maxi(mini(10,s.heroes[n].energy),s.heroes[n].energy-16)
	s.casualties(a.names,not win,a.men==0,s.player,b.side,e.p,e.fates)
	if e.f==-2:
		e.rtext="渡口守军"
		b.men=maxi(1,b.men-e.kill)
		finish_battle(s,e,a,win)
		return
	s.casualties(b.names,win,win,b.side,s.player,e.p,e.fates)
	b.men-=e.kill
	s.scouting[e.f]={action="交战败退" if win else "交战得胜",p=e.p,men=b.men,place="野外交战"}
	if win:s.armies.erase(e.f)
	else:s.growth.reconcile(s,b)
	finish_battle(s,e,a,win)
func finish_battle(s,e,a,win):
	if e.get("hold_block",false) and (not win or (a.has("block") and a.men<s.war.minimum(s.cities[a.block]))):s.war.clear(s,a)
	if win and (s.stationed(a) or e.get("hold_block",false)) and e.f>=0:
		# A defending formation holds its city instead of pursuing a defeated attacker.
		a.pos=s.point(a.p)
	elif win and not s.occupied(a,e.p):
		a.p=e.p
		a.pos=s.point(a.p)
		if e.p in s.state.fords and s.river.owner(s,e.p)!=s.player:s.river.capture(s,e.p,s.player)
	elif a.men==0:s.armies.erase(a.id)
	if e.get("landing",false):
		a.erase("local_ferry")
		if not win and a.men>0:
			var course=a.outbound.duplicate()
			course.reverse()
			course.pop_front()
			course.append(a.port)
			a.voyage=course
			a.mode="返航"
		elif win:
			if s.hostile(a.p):
				a.voyage=[a.p]
				a.mode="夺取渡口"
			else:s.river.land(s,a)
	if s.armies.has(a.id):
		s.growth.reconcile(s,a)
		if a.men==0:
			s.regent.resettle(s,a.side,a.names,0,a.grain,a.p)
			s.armies.erase(a.id)
	e.win=win
	if s.armies.has(a.id):s.corps.sync(a)
	if e.f>=0 and s.armies.has(e.f):
		var enemy_army=s.armies[e.f]
		s.corps.sync(enemy_army)
		if enemy_army.has("block") and enemy_army.men<s.war.minimum(s.cities[enemy_army.block]):s.war.cancel(s,enemy_army)
	if e.f==-1:s.corps.sync(s.cities[e.p])
	s.chronicle(e,s.player,e.opponent)
	s.msg(("攻克" if win else "失利于")+e.title)
	s.outcomes()

# Background field, siege and ford outcomes keep their original casualty rules.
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
		if a.men>0:s.regent.resettle(s,a.side,a.names,a.men,a.grain,a.p,s.corps.sync(a))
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

func field(s,a,b,p):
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
	s.regent.resettle(s,loser.side,loser.names,int(loser.men*.35),loser.grain,loser.p,s.corps.sync(loser))
	s.scouting[loser.id]={action="交战败退",p=p,men=int(loser.men*.35),place="败于"+winner.names[0]+"部"}
	s.scouting[winner.id]={action="击退"+loser.names[0],p=p,men=winner.men}
	if loser.has("block"):s.state.relief=s.state.get("relief",0)+1
	s.armies.erase(loser.id)
	s.msg(winner.names[0]+"击退"+loser.names[0]+"部")
