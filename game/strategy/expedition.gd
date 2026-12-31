extends RefCounted

func columns(s,x,q):
	return s.armies.values().filter(func(a):return a.side==x and a.get("op32",-1)==q.target and not a.get("returning",false) and not a.retreat and not s.stationed(a))

func recall(s,units):
	for a in units:
		if a.id not in s.armies:continue
		s.war.clear(s,a)
		s.regent.withdraw(s,a)

func score(s,c,n,slot,style):
	var u=s.heroes[n]
	var v=[u.lead*3.1,u.war*1.6+u.lead*.5,u.wit*2.5][slot]
	var grades=s.corps.mastery(s,n)
	v+=grades[6 if style=="siege" else 4 if style=="ride" else 2]*6
	return v-(46 if n==c.gov else 0)

func roster(s,c,style,allowed=3):
	var candidates=c.pool.filter(func(n):return s.heroes[n].injury<=0 and s.heroes[n].status not in ["流亡","被俘","阵亡"])
	if candidates.size()>=3 and c.gov in candidates and (candidates.size()>3 or s.strategy.role(s,c) in ["发展","都城"]):candidates.erase(c.gov)
	var result=[]
	for i in mini(allowed,candidates.size()):
		candidates.sort_custom(func(a,b):return score(s,c,a,i,style)>score(s,c,b,i,style))
		result.append(candidates.pop_front())
	return result

# Use an actual zero-troop courier, one named officer, with a safe friendly path.
func transfer(s,x,q):
	if s.state.day-q.since>4:return
	var traveling=s.armies.values().filter(func(a):return a.side==x and a.has("move32"))
	if traveling.size()>=2:return
	for p in q.bases:
		var to=s.cities[p]
		if to.pool.size()+traveling.filter(func(a):return a.move32==p).size()>= (2 if q.bases.any(func(h):return s.cities[h].pool.size()<2) else 3):continue
		var best={}
		for c in s.strategy.cities(s,x):
			if c.p==p or (c.p in q.bases and c.pool.size()<=3) or c.pool.size()<2 or s.strategy.role(s,c) in ["急防","前线"] or s.war.current(s,c):continue
			var path=s.path(c.p,p,x,s.corps.ZERO)
			if not path or path.size()>24 or path.any(func(h):return not s.regent.safe_step(s,{side=x},h)):continue
			for n in c.pool:
				var u=s.heroes[n]
				if c.gov==n or u.injury or n in c.leaders:continue
				var merit=(u.wit if to.pool.size()>=2 else u.lead*1.5)-path.size()*1.8
				if not best or merit>best.score:best={score=merit,c=c,n=n,path=path}
		if not best:continue
		best.c.pool.erase(best.n)
		var a=s.armies[s.spawn(best.c.p,[best.n],0,x,"普通步兵",0)]
		a.mix=s.corps.ZERO.duplicate()
		a.move32=p
		a.objective=p
		a.departure=s.state.day
		a.path=best.path
		a.mode="调将至"+to.title
		s.strategy.count(s,"transfers")
		s.revision+=1
		return

func supply(s,x,q):
	if s.economy.payroll(s,x).days:return
	var f=s.freight
	var used=0
	var budget=s.economy.funds[x]-500
	for t in s.state.convoys:
		if t.side==x:
			used+=1
			budget-=f.estimate(t.node,t.path,t.cargo).cost if t.path else f.price(t)
	if used>=f.supply.frontlines.limits32(s,x)[1]:return
	for a in columns(s,x,q):
		var daily=s.economy.ration(a,s)
		if a.grain>daily*5 or s.state.convoys.any(func(t):return t.get("recipient",-1)==a.id):continue
		var node=f.supply_node(s,a)
		if node<0:continue
		var best={}
		for c in s.strategy.cities(s,x):
			if not f.open(s,c,x):continue
			var n=mini(ceili((daily*10-a.grain)/1000.),int(f.supply.surplus(s,c)[1]/1000))
			if n<=0:continue
			var path=f.route(s,x,c.p,node,false,true)
			if not path and c.p!=node:continue
			var v=[0,0,0,0,n*1000]
			var trip=f.estimate(c.p,path,v)
			if trip.cost>budget:continue
			if not best or trip.days<best.days:best={p=c.p,v=v,days=trip.days}
		if best and f.dispatch(s,x,best.p,node,best.v,true,a.id)>0:
			s.strategy.count(s,"field_food")
			return

func march(s,c,d,style,allow,lead):
	var names=roster(s,c,style)
	if names.size()<2:return {}
	var troops=mini(s.capacity(names),allow)
	if troops<750:return {}
	var mix=s.corps.plan(s,c,null,names,troops,style)
	if s.corps.issue(s,names,mix,s.corps.stock(s,c)):return {}
	var path=s.path(c.p,d.p,c.side,mix)
	if not path:return {}
	var days=s.travel_days(c.p,path,mix)
	if days>10:return {}
	var cabinet=s.economy.court.rate(s,c.side)
	var e=s.economy
	var wait=s.war.supply_rounds(s,d,mix,troops) if lead else s.war.DAYS[s.war.tier(d)]+1
	var daily=e.field_food(troops,mix,120,cabinet.rations)
	var food=daily*(days+2)+wait*e.field_food(troops,mix,180 if lead else 120,cabinet.rations)
	var money=e.wage(troops,mix,120,cabinet.military)*(days+2)+e.wage(troops,mix,180 if lead else 120,cabinet.military)*wait
	return {c=c,names=names,mix=mix,n=troops,path=path,days=days,daily=daily,food=food,money=money,style=style}

func posted(s,c,d,a):
	if a.names.size()<2 or a.men<750 or a.names.any(func(n):return s.heroes[n].injury>0):return {}
	if c.guard<s.strategy.keep(s,c):return {}
	var path=s.path(c.p,d.p,c.side,a.mix)
	if not path:return {}
	var days=s.travel_days(c.p,path,a.mix)
	if days>10:return {}
	var cabinet=s.economy.court.rate(s,c.side)
	var daily=s.economy.field_food(a.men,a.mix,120,cabinet.rations)
	var rounds=s.war.supply_rounds(s,d,a.mix,a.men)
	var food=daily*(days+2)+rounds*s.economy.field_food(a.men,a.mix,180,cabinet.rations)
	if food>c.grain+a.grain-500:return {}
	var money=s.economy.wage(a.men,a.mix,120,cabinet.military)*(days+2+rounds*1.5)
	return {uid=a.id,c=c,names=a.names,mix=a.mix,n=a.men,path=path,days=days,daily=daily,food=maxi(0,food-a.grain),money=ceili(money),style="siege",score=a.men-days*160}

func choices(s,x,q,d,fraction=1.):
	var options=[]
	var floor_men=s.war.minimum(d) if s.strategy.visible(s,x,d.p) else maxi(1000,int(q.strength*.5))
	for c in s.strategy.cities(s,x):
		if s.war.current(s,c) or s.strategy.pressure.get(c.p,0)>=c.guard:continue
		var ready={}
		for a in s.muster.teams(s,c):
			var unit=posted(s,c,d,a)
			if unit and (not ready or ready.n<unit.n):ready=unit
		if ready:
			ready.lead=ready.n>=floor_men
			options.append(ready)
			if ready.lead:continue
		if c.pool.size()<2:continue
		if c.p not in q.bases and s.strategy.role(s,c)=="前线":continue
		var available=c.guard-s.strategy.keep(s,c)
		if available<750:continue
		var rate=.88 if c.p in q.bases else .75 if q.quota>=6000 else .60
		if q.loss:rate-=.10
		var n=mini(available,maxi(floor_men,roundi(c.guard*rate)))
		n=mini(n,maxi(800,int(n*fraction)))
		var style="siege" if d.wall>0 and n>=floor_men else "ride"
		for k in 4:
			var row=march(s,c,d,style,n,n>=floor_men)
			if not row:break
			if row.food<=c.grain-500 and row.food<=24*s.economy.field_food(row.n,row.mix,90):
				row.lead=row.n>=floor_men
				if ready:
					if row.n<=ready.n:break
					options.erase(ready)
				row.score=row.n+3*row.mix[6]-row.days*220+row.names.size()*150
				options.append(row)
				break
			n=mini(n-150,int(n*(c.grain-500)/float(maxi(1,row.food))*.95))
	options.sort_custom(func(a,b):return a.score>b.score)
	return options

# Allocate a separate land position for every supporting column. Crossing edges
# cannot contribute to a battle. The outer ring screens the immediate reserves.
func positions(s,x,d,lead,others,limit):
	var anchor=lead.path[-2] if lead.path.size()>1 else lead.c.p
	var result=[lead]
	lead.post=anchor
	lead.task="主攻"
	var free=[]
	for p in s.links[anchor]:
		if p==d.p or not s.war.land_edge(s,p,anchor) or not s.regent.safe_step(s,{side=x},p):continue
		if p in s.cities and s.cities[p].side!=x:continue
		free.append(p)
	var close=free.duplicate()
	for p in close:
		for h in s.links[p]:
			if h==d.p or h==anchor or h in free or h in s.cities or not s.war.land_edge(s,h,p):continue
			if s.regent.safe_step(s,{side=x},h):free.append(h)
	for r in others:
		if result.size()>=limit:break
		if r.c.p==lead.c.p:continue
		var best={}
		for p in free:
			if p==r.c.p or s.armies.values().any(func(a):return a.p==p and a.port<0):continue
			var path=s.path(r.c.p,p,x,r.mix)
			if not path or d.p in path or anchor in path:continue
			var days=s.travel_days(r.c.p,path,r.mix)
			if days>r.days+1 or days>lead.days+4:continue
			var weight=days+(0 if p in close else 20)+path.size()*.03
			if not best or weight<best.weight:best={p=p,path=path,days=days,weight=weight}
		if not best:continue
		r.post=best.p
		r.path=best.path
		r.task=("协攻" if result.size()<3 else "侧翼") if r.post in close else ("截援" if result.size()%2 else "预备")
		r.food+=maxi(0,best.days-r.days)*r.daily
		r.days=best.days
		free.erase(best.p)
		result.append(r)
	return result

# Share a single budget snapshot across all probes for the same operation.
func resources(s,x):
	var books=s.recruits.balance(s,x)
	var cash=s.economy.funds[x]-maxi(700,books.salary+books.custody+maxi(0,-books.net)*4)
	for t in s.state.convoys:
		if t.side==x:cash-=s.freight.estimate(t.node,t.path,t.cargo).cost if t.path else s.freight.price(t)
	return {cash=cash,income=maxi(0,books.net)}

func commit(s,x,q,d,batch,budget=null):
	var rendezvous=0
	for r in batch:rendezvous=maxi(rendezvous,r.days)
	var team=[]
	if budget==null:budget=resources(s,x)
	var cash=budget.cash
	# Credit half the recurring surplus for at most four turns, capped at
	# 60% of the available treasury. This changes no actual gold balances.
	if cash>0:cash+=mini(int(cash*.6),int(budget.income*mini(4,rendezvous+1)/2))
	var total=0
	var power=0.
	var close=0
	for r in batch:
		var wait=rendezvous-r.days
		var extra=wait*r.daily
		var cost=r.money+wait*s.economy.wage(r.n,r.mix,120)
		# The home payroll already includes any posted unit.
		var paid=0
		if r.has("uid"):paid=s.economy.wage(r.n,r.mix,60,s.economy.court.rate(s,x).military)
		else:paid=floori(r.n*s.economy.scale.guardPay*.001)
		cost-=mini(int(cost*.35),paid*(r.days+wait+1))
		if cost>cash or r.food+extra>r.c.grain-400:
			if r.task=="主攻":return false
			continue
		cash-=cost
		total+=r.n
		r.load_food=r.food+extra
		team.append(r)
		if r.task in ["主攻","协攻","侧翼"]:
			close+=1
			power+=s.economy.army_force(s,{men=r.n,names=r.names,mix=r.mix,morale=88,side=x,kind="普通步兵"},d)*s.growth.factor(s.growth.best(s,r.names))
	if not team:return false
	var age=s.state.day-q.since
	var defended=q.strength>500
	# Reserves outside the battle ring never make a weak lead viable.
	if close==0:return false
	var opposition=q.strength*1.3
	if s.strategy.visible(s,x,d.p):
		var post=s.muster.defense(s,d)
		var line=s.economy.line(s,post)
		opposition=line.power*s.growth.factor(line.plan)*maxi(post.guard,q.strength)/maxi(1,line.men)
	var threshold=[1.22,1.10,1.04,1.0][s.ai.level(s)]
	if age>=4:threshold-=.07
	if defended and close==1:threshold+=.08
	if power<opposition*threshold:return false
	q.ready=s.state.day+rendezvous
	q.until=q.ready+12
	q.phase="进攻"
	q.strength=total
	q.size=team.size()
	q.launched=s.state.day
	s.strategy.count(s,"waves")
	s.strategy.count(s,"teams",team.size())
	if team.size()>=3:s.strategy.count(s,"large")
	for r in team:
		var c=r.c
		var a
		c.grain-=r.load_food
		if r.has("uid"):
			a=s.armies[r.uid]
			a.erase("station")
			a.erase("joined32")
			a.erase("last32")
			a.camp=false
			a.grain+=r.load_food
			s.strategy.count(s,"redeploy")
		else:
			s.corps.equip(c,r.mix)
			c.guard-=r.n
			for n in r.names:
				c.pool.erase(n)
				c.leaders.erase(n)
			s.economy.appoint(s,c)
			a=s.armies[s.spawn(c.p,r.names,r.n,x,"普通步兵",r.load_food)]
			a.mix=r.mix
		a.wave32=s.state.day
		a.origin=c.p
		a.objective=d.p
		a.path=r.path
		a.op32=d.p
		a.post32=r.post
		a.role32=r.task
		a.departure=q.ready-r.days
		a.mode=r.task+d.title
		a.started32=r.n
		s.state.ai_orders+=1
		if s.sight.seen(c.p):
			var label=s.side_name(x)+"军 "+"、".join(r.names)+" 率 %d 人自%s集结"%[r.n,c.title]
			if s.sight.seen(d.p):label+=" · "+a.mode
			s.bulletin(c.p,"出征",label,a.id)
	s.revision+=1
	return true

func order(s,x,q):
	if q.phase!="战争准备" or s.event or s.economy.payroll(s,x).days:return
	var age=s.state.day-q.since
	if age<5:transfer(s,x,q)
	if age<(3 if s.ai.profile(s,x)=="guard" else 2):return
	var d=s.cities[q.target]
	if d.side!=q.enemy or s.at_peace(x,d.side):return
	var room=maxi(2,ceili(s.total(x)*.65))-s.armies.values().filter(func(a):return a.side==x and a.has("objective") and not a.has("move32")).size()
	var limit=mini(room,[2,4,6,12][s.ai.level(s)])
	if limit<1:return
	var budget=resources(s,x)
	if budget.cash<=0:return
	if not s.war.current(s,d) and attempt(s,x,q,d,limit,age,budget):return
	# A failed probe spends no troops or stores. Try a different legal
	# objective with the assembled army before the planning window expires.
	if age not in [4,7]:return
	var alt=s.strategy.select(s,x,s.strategy.cities(s,x),q,d.p)
	if alt.target>=0:
		alt.since=q.since
		alt.jobs=q.jobs
		if attempt(s,x,alt,s.cities[alt.target],limit,age,budget):
			q.merge(alt,true)
			s.strategy.count(s,"redirects")
			return
	if age==7:s.raid.dispatch(s,x,q,d,budget)

func attempt(s,x,q,d,limit,age,budget):
	for fraction in [1.,.72] if age>=4 else [1.]:
		var rows=choices(s,x,q,d,fraction)
		var groups=[]
		for r in rows.filter(func(unit):return unit.lead).slice(0,3):
			var batch=positions(s,x,d,r,rows.map(func(row):return row.duplicate()),limit)
			groups.append(batch)
		groups.sort_custom(func(a,b):return a.size()>b.size() if a.size()!=b.size() else a[0].score>b[0].score)
		for batch in groups:
			if commit(s,x,q,d,batch,budget):return true
		# Do not veto an affordable main force just because distant allies
		# add too much waiting time or cannot reach supporting positions.
		if age>=3:
			for batch in groups:
				if batch.size()>2 and commit(s,x,q,d,batch.slice(0,2),budget):return true
				if batch.size()>1 and commit(s,x,q,d,[batch[0]],budget):return true
	return false

func nearby(s,a,b):
	return a.port<0 and b.port<0 and not a.retreat and (a.p==b.p or s.war.land_edge(s,a.p,b.p))

func hold(s,a):
	if a.has("move32"):
		if a.port>=0:return false
		if s.state.day-a.departure>10:
			s.regent.withdraw(s,a)
			return true
		var city=s.cities.get(a.move32)
		if not city or city.side!=a.side or s.war.current(s,city) or (a.path and not s.regent.safe_step(s,a,a.path[0])):
			s.regent.withdraw(s,a)
			return true
		return false
	if not a.has("op32") or a.port>=0:return false
	if a.grain<=0:
		s.regent.withdraw(s,a)
		return true
	var q=s.strategy.plan(s,a.side)
	if q.get("target",-1)!=a.op32 or s.cities[a.op32].side!=q.enemy or s.at_peace(a.side,q.enemy):
		s.regent.withdraw(s,a)
		return true
	if a.role32!="主攻":
		if a.path and a.path[0] in s.cities and s.cities[a.path[0]].side!=a.side and not s.borrowed(a.side,a.path[0]):
			s.regent.withdraw(s,a)
			return true
		return not a.path
	if a.path.size()!=1 or a.path[0]!=q.target:return false
	var allies=columns(s,a.side,q)
	if allies.size()<=1:
		if q.size>=2 and s.war.estimate(s,a,s.cities[q.target],true)<50:
			s.regent.withdraw(s,a)
			return true
		return false
	if allies.any(func(b):return b.id!=a.id and nearby(s,a,b)):return false
	if s.state.day<=q.ready+1 and a.grain>2*s.economy.ration(a,s):return true
	if s.war.estimate(s,a,s.cities[q.target],true)<50:
		s.regent.withdraw(s,a)
		return true
	return false

func review(s,x,q):
	var units=columns(s,x,q)
	var d=s.cities[q.target]
	var leader=null
	var total=0
	for a in units:
		if a.role32=="主攻":leader=a
		total+=a.men
		if a.get("last32",-1)!=a.p:a.last32=a.p;a.progress32=s.state.day
		if a.path and a.departure<=s.state.day and s.state.day-maxi(a.departure,a.progress32)>3 and a.port<0:
			var dest=d.p if a.role32=="主攻" else a.post32
			var path=s.path(a.p,dest,x,a.mix)
			if path and s.state.day-a.progress32<6:a.path=path
			else:s.regent.withdraw(s,a)
	if total<q.strength*.45 or (s.war.current(s,d) and s.war.current(s,d).side!=x):
		recall(s,columns(s,x,q))
		return
	if leader and (leader.id not in s.armies or not leader.has("op32")):leader=null
	if not leader or leader.men<leader.started32*.5 or (leader.has("block") and leader.grain<=s.economy.ration(leader,s) and s.war.remaining(leader)>0):
		for b in units:
			if b.id not in s.armies or not b.has("op32") or b==leader or b.men<s.war.minimum(d) or b.port>=0:continue
			if not s.war.positioned(s,b,d.p) or b.grain<3*s.economy.ration(b,s):continue
			if leader:recall(s,[leader])
			b.role32="主攻"
			b.mode="接替围城"
			b.path=[d.p]
			leader=b
			s.strategy.count(s,"replacement")
			break
	if not leader:
		recall(s,columns(s,x,q))
		return
	for a in columns(s,x,q):
		if a==leader or a.port>=0 or a.path:continue
		if a.grain<=s.economy.ration(a,s) or a.men<a.started32*.4:
			s.regent.withdraw(s,a)
			continue
		if nearby(s,a,leader):
			if not a.has("joined32"):a.joined32=s.state.day;s.strategy.count(s,"joined")
			continue
		if s.ai.level(s)>=2 and a.role32 in ["预备","截援"]:
			var raid=raid_path(s,x,a,q.enemy)
			if raid:
				a.path=raid
				a.camp=false
				a.mode="截粮"
				s.strategy.count(s,"raids")
				continue
		if s.ai.level(s)>0 and a.role32=="截援":
			for b in s.armies.values():
				if b.side==q.enemy and b.men>0 and not b.retreat and b.port<0 and b.p in s.links[a.p] and b.p not in s.cities and a.men>=b.men and s.strategy.visible(s,x,b.p):
					a.path=[b.p]
					break
			if a.path:continue
		if not leader.has("block"):continue
		for p in s.links[leader.p]:
			if p==d.p or p in s.cities or not s.war.land_edge(s,p,leader.p) or s.occupied(a,p):continue
			if not s.regent.safe_step(s,a,p):continue
			var path=s.path(a.p,p,x,a.mix)
			if path and path.size()<=3 and d.p not in path and leader.p not in path:
				a.path=path
				a.camp=false
				a.post32=p
				a.mode="增援"
				break
	supply(s,x,q)

func raid_path(s,x,a,enemy):
	if not s.peace.fighting(s,x,enemy):return []
	for t in s.state.convoys:
		if t.side!=enemy or t.p in s.cities or t.p!=t.node or not s.strategy.visible(s,x,t.p):continue
		if t.p==a.p or s.point(t.p).distance_to(s.point(a.p))>3*s.STEP:continue
		if s.armies.values().any(func(b):return b.side==enemy and b.p==t.p and b.men>0):continue
		var path=s.path(a.p,t.p,x,a.mix)
		if path and path.size()<=s.ai.level(s) and path.all(func(h):return s.regent.safe_step(s,a,h)):return path
	return []
