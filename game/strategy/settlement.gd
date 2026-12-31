extends RefCounted

const Prisoners=preload("res://game/strategy/prisoners.gd")

# Only settle a legitimate result once. Captured and successfully recruited
# are different figures when there is no room in the winning formation.
func absorb(s,e,army=null,town=null,ledger={}):
	if e.has("surrender"):return
	var result=e.get("manual",{})
	var row=ledger if ledger else result.get("prisoners",e.get("prisoners",{}))
	if not row:return
	var corps=s.corps
	var stock=row.mix.duplicate()
	var total=row.total
	# Reconciliation can remove the lead formation while its allies survive.
	var p=e.get("p",army.p if army!=null else -1)
	var owner=army.side if army!=null else s.state.fords.get(p,{}).get("side","")
	if army!=null and (army.men<=0 or army.id not in s.armies):army=null
	var names=army.names if army!=null else []
	
	var joined=corps.ZERO.duplicate()
	var reserve=corps.ZERO.duplicate()
	
	if army!=null and army.men<s.capacity(names):
		var original=corps.sync(army)
		var mix=corps.allocate(s,names,original,s.capacity(names),stock)
		joined=corps.add(mix,original,-1)
		army.mix=mix
		army.men=corps.total(mix)
		stock=corps.add(stock,joined,-1)
	if town!=null:
		var beds=s.economy.free_beds(town)
		for j in 7:
			reserve[j]=mini(stock[j],beds)
			beds-=reserve[j]
		corps.receive(town,reserve)
		corps.refresh(town)
	var added=corps.total(joined)
	var sent=0
	var destination=""
	var convoy_id=-1
	if town==null and total>added:
		if owner in s.economy.funds:
			var t=s.freight.repatriate(s,owner,p,stock)
			sent=t.cargo[3]
			reserve=corps.add(stock,t.troops,-1)
			if sent:
				convoy_id=t.id
				destination=s.cities[t.dest].title if t.dest in s.cities else t.status
	var stored=corps.total(reserve)
	e.surrender={total=total,joined=added,reserve=stored,dismissed=total-added-stored-sent,
		sent=sent,destination=destination,convoy_id=convoy_id,
		army_mix=joined,reserve_mix=reserve}
	e.surrender.merge(row,true)
	e.erase("prisoners")


func apply(s,manual):
	if s.event.get("kind")!="提示":return
	var e=s.event
	manual=s.muster.prepare(s,e,manual)
	var a=s.armies[e.id]
	if e.get("sortie",false):
		resolve_sortie(s,e,a,s.cities[e.p],manual)
		return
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
		var post=s.muster.defense(s,b)
		var result=s.economy.assault(s,post,a,e.plan,manual)
		s.muster.restore_defense(s,b,post,manual.survivors[-2],result.win)
		e.merge(result,true)
		e.bench=e.bench.filter(func(n):return n not in result.foes)
		e.right=result.foes
		a.morale=clampi(a.morale+(5 if e.win else -25),10,100)
		s.casualties(a.names,not e.win,a.men==0,s.player,b.side,e.p,e.fates)
		if e.win:
			var displaced=b.pool.duplicate()
			b.pool.clear()
			s.state.conquests+=1
			b.erase("steward")
			b.side=s.player
			e.rescued=s.free_compatriots(b)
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
		e.rtext="海港守军"
		b.men=maxi(1,b.men-e.kill)
		finish_battle(s,e,a,win)
		return
	s.casualties(b.names,win,win,b.side,s.player,e.p,e.fates)
	b.men-=e.kill
	s.scouting[e.f]={action="交战败退" if win else "交战得胜",p=e.p,men=b.men,place="野外交战"}
	if win:
		s.war.clear(s,b)
		s.armies.erase(e.f)
	else:s.growth.reconcile(s,b)
	finish_battle(s,e,a,win)
func resolve_sortie(s,e,a,c,manual):
	if e.get("voluntary",false):s.war.commit_sortie(s,a,c)
	var home=e.protect
	var relieved=manual.win==home
	e.manual=manual.duplicate(true)
	e.win=manual.win
	e.lost=manual.lost
	e.kill=manual.kill
	e.fates={}
	e.opponent=a.side if home else c.side
	c.guard-=e.lost if home else e.kill
	a.men-=e.kill if home else e.lost
	c.mix=manual.survivors[-1 if home else -2].duplicate()
	a.mix=manual.survivors[-2 if home else -1].duplicate()
	s.growth.battle(s,e.left,e.win)
	s.growth.battle(s,e.right,not e.win)
	for n in e.left+e.right:s.heroes[n].energy=maxi(0,s.heroes[n].energy-16)
	# Finish the prisoner transfer before checking the besieger's strength.
	if relieved:absorb(s,e,null,c)
	else:absorb(s,e,a)
	if a.men<=0:
		s.war.clear(s,a)
		s.regent.resettle(s,a.side,a.names,0,a.grain,a.p)
		s.armies.erase(a.id)
	else:s.war.after_sortie(s,a,c,relieved)
	if not s.war.current(s,c):
		e.impact="围城解除" if a.men<=0 else "围城解除，围军撤离"
	elif a.get("wall_phase",false):
		e.impact="守军已尽，城防 %d，围满后自动破墙"%c.wall
	elif c.guard==0:e.impact="城内仍有驻队，围城继续"
	else:e.impact="守军退城，围城继续"
	s.chronicle(e,s.player,e.opponent)
	s.msg(e.impact)
	s.outcomes()

func finish_battle(s,e,a,win):
	if e.get("hold_block",false) and (not win or (a.has("block") and a.men<s.war.minimum(s.cities[a.block]))):s.war.clear(s,a)
	if win and (s.stationed(a) or e.get("hold_block",false) or e.get("hold_bank",false)) and e.f>=0:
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
				a.mode="清理登陆点"
			else:s.river.land(s,a)
	if s.armies.has(a.id):
		s.growth.reconcile(s,a)
		if a.men==0:
			s.regent.resettle(s,a.side,a.names,0,a.grain,a.p)
			s.armies.erase(a.id)
	e.win=win
	if s.armies.has(a.id):
		s.corps.sync(a)
		s.trim_grain(a)
	if e.f>=0 and s.armies.has(e.f):
		s.corps.sync(s.armies[e.f])
		s.trim_grain(s.armies[e.f])

	if e.f==-1:s.corps.sync(s.cities[e.p])
	if win:
		absorb(s,e,a,s.cities[e.p] if e.f==-1 else null)
		# Only the surviving assault column enters a captured city. Nearby
		# reinforcements, field victories and ford battles keep their positions.
		if e.f==-1 and a.id in s.armies and a.men>0:
			var town=s.cities[e.p]
			if town.type=="city" and town.side==a.side and a.p==town.p and a.port<0:
				if s.room_for(town,a):
					s.regent.stand(s,a,town)
					e.impact=(e.get("impact","")+" · " if e.get("impact","") else "")+a.names[0]+"部已入驻"+town.title
				else:
					e.impact=(e.get("impact","")+" · " if e.get("impact","") else "")+"驻位已满，城外待命"
	elif e.f>=0 and e.f in s.armies:
		var besieger=s.armies[e.f]
		if e.get("hold_bank",false) and a.id in s.armies:s.river.separate(s,besieger,a)
		absorb(s,e,besieger)
		if besieger.has("block"):
			var city=s.cities[besieger.block]
			if besieger.men<s.war.minimum(city):
				e.impact="敌军余 %d 人，不足围城，已撤围"%besieger.men
				s.war.cancel(s,besieger)
			else:e.impact="敌军余 %d 人，继续围城"%besieger.men
	elif e.f==-1:absorb(s,e,null,s.cities[e.p])
	else:absorb(s,e)
	s.chronicle(e,s.player,e.opponent)
	s.msg(("攻克" if win else "失利于")+e.title)
	s.outcomes()

# The defensive report reverses left/right. The capture ledger stays winner-relative.
func siege(s,a,c,manual={}):
	if s.at_peace(a.side,c.side):return
	var atk=s.growth.best(s,a.names)
	var post=s.muster.defense(s,c)
	var def=s.economy.line(s,post).plan
	var source=s.side_name(a.side)+"军"+a.names[0]
	var notice=c.side==s.player
	var old=c.side
	var garrison=post.pool.duplicate()
	var fates={}
	var attackers=a.names.duplicate()
	var attack={}
	if manual:
		attack={win=not manual.win,lost=manual.kill,kill=manual.lost,rounds=manual.rounds,
			aids=manual.get("aids",[]),prisoners=manual.get("prisoners",{}),captured_total=manual.get("captured_total",0),wall_held=manual.get("wall_held",false)}
	if not notice and not manual:
		attack=s.muster.bots(s,a,post,c.p)
	var battle=s.economy.assault(s,post,a,atk,attack)
	var survivors=manual.survivors[-1] if manual.has("survivors") else attack.get("survivors",{}).get(-2,[])
	s.muster.restore_defense(s,c,post,survivors,battle.win)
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
	var rescued=[]
	if won:
		rescued=occupy(s,a,c,garrison,fates,source)
	else:
		if a.men>0:
			s.corps.sync(a)
			s.trim_grain(a)
			s.regent.withdraw(s,a)
		else:
			s.casualties(a.names,true,true,a.side,old,c.p,fates)
			s.armies.erase(a.id)
		if notice or s.sight.seen(c.p):s.msg(c.title+"守军击退"+source)
	s.scouting[a.id]={action="攻克" if won else "攻城败退",p=c.p,men=a.men,place=c.title,own=notice}
	var bench=garrison.filter(func(n):return n not in defenders)
	var report={rescued=rescued,impact=battle.impact,win=not won,own=own,other=other,left=defenders,left_bench=bench,right=attackers,lost=lost,kill=kill,title=source,defense=true,waves=battle.waves,detail=battle.detail,wall_loss=battle.wall_loss,p=c.p,plan=def,enemy_plan=atk,fates=fates}
	if attack.has("aids"):
		report.aids=attack.aids
		for r in report.aids:r.side=1-r.side
	if manual:
		report.manual=manual.duplicate()
	s.corps.sync(c)
	# Reinforce the occupying team first, then use free beds in the town.
	absorb(s,report,a if won else null,c,battle.get("prisoners",{}))
	if won and s.stationed(a):
		var entered="%s部 %d 人进驻%s"%[a.names[0],a.men,c.title]
		report.impact=entered if not report.impact else report.impact+" · "+entered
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
	var pre_attack=s.muster.troop(s,a)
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
		s.corps.sync(a)
		s.river.capture(s,p,a.side)
	if manual:
		report.manual=manual.duplicate()
		a.mix=manual.survivors[-2].duplicate()
	elif report.own and report.other:
		var pre_post=[report.own,0,0,0,0,0,0]
		report.prisoners=Prisoners.duel(pre_post,report.lost,report.kill) if won else Prisoners.duel(pre_attack,report.kill,report.lost)
		var healed=report.prisoners.get("recovered",0)
		if won:
			a.men+=healed
			a.mix=s.corps.portion(pre_attack,a.men)
			report.kill-=healed
		else:
			post.men+=healed
			report.lost-=healed
	absorb(s,report,a if won else null)
	s.trim_grain(a)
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
	var defeated=loser.men
	var row={}
	if auto:
		row=auto.get("prisoners",{})
		winner.mix=auto.survivors[-1 if wins else -2].duplicate()
		winner.men=s.corps.total(winner.mix)
	else:
		winner.men=maxi(1,before-ceili(defeated*.25*s.growth.loss(s.growth.best(s,winner.names))))
		row=Prisoners.duel(s.muster.troop(s,loser),defeated-int(defeated*.35),before-winner.men)
		winner.men+=row.get("recovered",0)
	var report={p=p,win=true,title="野战",left=winner.names.duplicate(),right=loser.names.duplicate(),own=before,other=defeated,lost=before-winner.men,kill=defeated}
	if auto:
		report.aids=auto.aids
		if not wins:
			for r in report.aids:r.side=1-r.side
	s.corps.sync(winner)
	loser.men=0
	s.corps.sync(loser)
	absorb(s,report,winner,null,row)
	s.trim_grain(winner)
	s.chronicle(report,winner.side,loser.side)
	s.scouting[loser.id]={action="交战败退",p=p,men=loser.men,place="败于"+winner.names[0]+"部"}
	s.scouting[winner.id]={action="击退"+loser.names[0],p=p,men=winner.men}
	if loser.has("block"):
		s.war.clear(s,loser)
		s.state.relief=s.state.get("relief",0)+1
	s.regent.resettle(s,loser.side,loser.names,0,loser.grain,loser.p)
	s.armies.erase(loser.id)
	if s.sight.seen(p):s.msg(winner.names[0]+"击退"+loser.names[0]+"部")

func occupy(s,a,c,garrison,fates,source):
	var old=c.side
	c.erase("focus")
	c.erase("trained")
	c.erase("steward")
	c.side=a.side
	c.erase("famine")
	s.corps.Drill.reset(c)
	c.pool=[]
	c.gov=""
	c.leaders=[]
	var rescued=s.free_compatriots(c)
	s.casualties(garrison.duplicate(),true,true,old,a.side,c.p,fates)
	c.guard=0
	c.mix=s.corps.ZERO.duplicate()
	s.corps.sync(a)
	s.trim_grain(a)
	if c.type=="city" and s.economy.modern:
		s.regent.stand(s,a,c)
		s.economy.appoint(s,c)
	else:
		# Gates, ports and legacy campaigns use a single combined garrison.
		s.regent.homecoming(s,a,c)
	s.revision+=1
	s.freight.capture_city(s,c,old)
	s.state.ai_captures+=1
	if old==s.player or s.sight.seen(c.p):s.msg(source+"攻克"+c.title)
	return rescued

# One draw for the whole column. Adjacent reinforcements stay outside the city.
func escape_chance(own,enemy):
	if own<=0:return 0
	return clampi(roundi(125.-25.*enemy/own),0,100)

func escape_plan(s):
	var e=s.event
	if e.get("sortie",false) or e.get("kind")!="提示" or not e.get("protect",false) or not s.encounter.pending.is_empty():return {}
	var c=s.cities.get(e.p)
	var a=s.armies.get(e.id)
	if not c or not a or c.side!=s.player or a.side==c.side or a.men<=0 or s.at_peace(a.side,c.side):return {}
	var troops=[]
	var own=c.guard
	var names=c.pool.duplicate()
	for team in s.my_units():
		if team.p==c.p and team.port<0 and not team.voyage and not team.retreat and team.pos.distance_to(s.point(c.p))<.1:
			troops.append(team.id)
			own+=team.men
			names.append_array(team.names)
	if own<=0:return {}
	var safe=[]
	var origin=s.point(c.p)
	for town in s.cities.values():
		if town.side!=c.side or town.p==c.p or s.war.current(s,town) or s.enemy(town.p)>=0:continue
		safe.append(town.p)
	safe.sort_custom(func(x,y):return origin.distance_squared_to(s.point(x))<origin.distance_squared_to(s.point(y)))
	var chance=escape_chance(own,a.men)
	var rate=clampf(.10*a.men/own,.10,.50)
	var lost=mini(maxi(0,c.guard-1),ceili(c.guard*rate))
	var left=c.guard-lost
	var beds=[]
	for p in safe:
		var take=mini(left,s.economy.free_beds(s.cities[p]))
		if take>0:beds.append([p,take])
		left-=take
		if left==0:break
	var losses={}
	for id in troops:
		var men=s.armies[id].men
		losses[id]=mini(maxi(0,men-1),ceili(men*rate))
		lost+=losses[id]
	return {p=c.p,id=a.id,own=own,enemy=a.men,odds=chance,names=names,losses=losses,
		lost=lost,beds=beds,retired=left,to=safe.front() if safe else -1}

func escape(s):
	var plan=escape_plan(s)
	if not plan or plan!=s.event.get("escape",{}) or plan.to<0 or not plan.odds:return false
	var c=s.cities[plan.p]
	var a=s.armies[plan.id]
	var refuge=s.cities[plan.to]
	var success=s.rng.randi_range(1,100)<=plan.odds
	var lost=plan.lost if success else plan.own
	var fates={}
	var source=s.side_name(a.side)+"军"+a.names[0]
	var old=c.side
	s.encounter.cancel()
	s.war.clear(s,a)
	for id in plan.losses:
		var team=s.armies[id]
		s.stop(team)
		if success:
			team.men-=plan.losses[id]
			team.mix=s.corps.portion(team.mix,team.men)
			s.trim_grain(team)
			team.p=refuge.p
			team.pos=s.point(team.p)
			team.erase("station")
			if s.settle_officer(team):continue
			if s.room_for(refuge,team):team.station=team.p
			s.stop(team)
		else:s.armies.erase(id)
	if success:
		refuge.pool.append_array(c.pool)
		s.economy.appoint(s,refuge)
		for n in plan.names:
			s.heroes[n].march_day=s.state.day
			s.heroes[n].mp=0
			fates[n]={status="突围",where=refuge.title}
		var stock=s.corps.sync(c).duplicate()
		for row in plan.beds:
			var town=s.cities[row[0]]
			var part=s.corps.portion(stock,row[1])
			s.corps.receive(town,part)
			s.corps.refresh(town)
			stock=s.corps.add(stock,part,-1)
		refuge.pop=mini(s.economy.limits(refuge).pop,refuge.pop+plan.retired)
	var impact=s.war.damage(s,c,a,true,lost) if s.economy.modern else ""
	c.spirit=70
	s.state.assaults=s.state.get("assaults",0)+1
	s.state.taken=s.state.get("taken",0)+1
	s.state.ai_battles+=1
	var rescued=occupy(s,a,c,[] if success else plan.names,fates,source)
	s.scouting[a.id]={action="攻克",p=c.p,men=a.men,place=c.title,own=true}
	var outcome="突围成功 · 撤至"+refuge.title if success else "突围失败 · 全军溃散"
	var report={p=c.p,win=false,defense=true,title=source,left=plan.names,right=a.names.duplicate(),
		own=plan.own,other=plan.enemy,lost=lost,kill=0,fates=fates,rescued=rescued,impact=impact,escape_result=outcome}
	s.chronicle(report,old,a.side)
	s.event=report
	s.outcomes()
	return true
