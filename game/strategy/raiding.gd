extends RefCounted

# A raid is attached to one land hex, its district seat and the current owner.
func seat(s,a):
	if not s.economy.modern or a.men<=0 or a.port>=0 or a.voyage or a.retreat or a.get("returning",false):return -1
	if a.path or a.queue or a.target>=0 or a.p in s.cities or a.p in s.state.fords:return -1
	if a.pos.distance_to(s.point(a.p))>.1 or not s.legal(a.p) or s.river.water.has_point(a.p):return -1
	var p=s.land.owner.get(a.p,-1)
	if p<0 or a.get("block",p)!=p:return -1
	var c=s.cities[p]
	return p if c.type=="city" and s.peace.fighting(s,a.side,c.side) else -1

func active(s,a):
	return a.has("raid") and a.raid in s.cities and a.get("raid_hex",-1)==a.p and a.get("raid_enemy","")==s.cities[a.raid].side and seat(s,a)==a.raid

func cancel(a):
	if not a.erase("raid"):return
	a.erase("raid_hex")
	a.erase("raid_enemy")
	if a.mode=="劫掠":a.mode="待命"

func clean(s):
	for a in s.armies.values():
		if a.has("raid") and not active(s,a):cancel(a)

func start(s,a):
	var p=seat(s,a)
	if p<0 or s.points(a)<=0 or s.event or s.state.ends:return false
	a.raid=p
	a.raid_hex=a.p
	a.raid_enemy=s.cities[p].side
	if not a.has("block"):
		a.camp=false
		a.mode="劫掠"
	for n in a.names:
		s.heroes[n].march_day=s.state.day
		s.heroes[n].mp=0
	s.revision+=1
	return true

func toggle(s,a):
	if not a or a.side!=s.player or s.event:return
	if active(s,a):
		cancel(a)
		s.revision+=1
		s.msg("已停止劫掠，本轮已用行动力不返还")
	elif start(s,a):
		s.msg(summary(s,a))
	else:s.msg("须有行动力，并停在交战城市的辖区陆地上")

func summary(s,a):
	if not active(s,a):return ""
	var c=s.cities[a.raid]
	var l=s.economy.ledger(s,c)
	return "劫掠%s · 预计得粮 %d · 防御 −20%%"%[c.title if s.sight.seen(c.p) else "敌境",l.get("loot",{}).get(a.id,0)]

# Preview and settlement use the same integer shares. Only settle changes stock.
func split(crop,limit,units):
	var men=0
	for a in units:men+=a.men
	var loss=int(crop*mini(men,limit)/maxi(1,limit))
	var pool=int(loss/2)
	var shares={}
	var weight=0
	var paid=0
	for a in units:
		weight+=a.men
		var share=int(pool*weight/men)-paid
		shares[a.id]=share
		paid+=share
	return {loss=loss,shares=shares}

func account(s,books,groups):
	var targets={}
	for a in s.armies.values():
		if not a.has("raid") or a.raid not in books or not active(s,a):continue
		if not targets.has(a.raid):targets[a.raid]=[]
		targets[a.raid].append(a)
	for p in targets:
		var c=s.cities[p]
		var l=books[p]
		var crop=l.crop
		if l.stage:
			# Restore this harvest only in a scratch national ledger, to apply
			# the normal progressive deduction without taxing the besieged side.
			var copy={}
			var plots=groups[c.side]
			for q in plots:
				copy[q]={crop=books[q].harvest if q==p or not books[q].stage else 0,food=0}
			s.economy.deduct(copy,plots,"crop","food","crop_loss",s.economy.FOOD_BANDS)
			crop=copy[p].crop
		var units=targets[p]
		units.sort_custom(func(a,b):return a.id<b.id)
		var cut=split(crop,maxi(1,l.z.guard),units)
		l.loot=cut.shares
		for a in units:l.loot[a.id]=mini(l.loot[a.id],s.grain_room(a))
		l.raided=cut.loss
		if not l.stage:
			l.crop-=cut.loss
			l.food-=cut.loss

func settle(s,books):
	for p in books:
		var l=books[p]
		if not l.has("loot"):continue
		var c=s.cities[p]
		if c.get("raid_day",-1)==s.state.day:continue
		c.raid_day=s.state.day
		if c.side==s.player and l.raided:
			var taken=0
			for n in l.loot.values():taken+=n
			var line="围城停产，敌军就地取粮 %d"%taken if l.stage else "本轮减产 %d，敌军取粮 %d"%[l.raided,taken]
			s.bulletin(p,"劫掠",c.title+"遭劫掠 · "+line)
		for id in l.loot:
			var a=s.armies[id]
			a.grain+=l.loot[id]
			if a.side==s.player:
				s.bulletin(a.p,"劫掠","%s部劫掠%s，补充 %d 粮"%[a.names[0],c.title,l.loot[id]],id)
			else:
				s.strategy.count(s,"plunder",l.loot[id])

func danger(s,a):
	return s.armies.values().any(func(b):return b.side!=a.side and b.port<0 and b.p in s.links[a.p] and b.men*2>=a.men and not s.at_peace(a.side,b.side) and s.strategy.visible(s,a.side,b.p))

# Besiegers and supporting columns can forage without abandoning their posts.
func plan(s):
	clean(s)
	for a in s.armies.values():
		if a.side==s.player:continue
		if a.has("raid_goal"):
			var d=s.cities.get(a.raid_goal)
			if not d or d.side!=a.raid_owner or not s.peace.fighting(s,a.side,d.side) or s.state.day>a.raid_until or a.grain<=s.economy.ration(a,s) or danger(s,a):
				s.regent.withdraw(s,a)
				continue
		elif not a.has("block") and not a.has("op32"):continue
		if seat(s,a)<0:continue
		if not s.strategy.visible(s,a.side,s.land.owner[a.p]):continue
		if danger(s,a) or a.get("ready",false) or a.get("counter",false):
			cancel(a)
			continue
		if not active(s,a) and start(s,a):
			s.strategy.count(s,"plunder_orders")
			if a.has("raid_goal"):s.strategy.count(s,"plunder_arrivals")

# A failed offensive may instead send a short, fully provisioned land raid.
func dispatch(s,x,q,d,budget):
	if d.type!="city" or not s.peace.fighting(s,x,d.side) or not s.strategy.visible(s,x,d.p):return false
	if s.armies.values().any(func(a):return a.side==x and a.has("raid_goal")):return false
	var ops=s.strategy.operations
	for p in q.bases:
		var c=s.cities[p]
		if c.side!=x or s.war.current(s,c) or s.strategy.pressure.get(p,0)>0:continue
		var n=mini(4000,mini(int(c.guard*.35),c.guard-s.strategy.keep(s,c)))
		if n<750:continue
		var r=ops.march(s,c,d,"ride",n,false)
		if not r:continue
		var path=[]
		var prev=p
		for h in r.path:
			if h==d.p or not s.war.land_edge(s,prev,h) or not s.regent.safe_step(s,{side=x},h):break
			path.append(h)
			prev=h
			if s.land.owner.get(h,-1)==d.p and h not in s.cities and h not in s.state.fords:break
		if not path or prev in s.cities or prev in s.state.fords or s.land.owner.get(prev,-1)!=d.p:continue
		var days=s.travel_days(p,path,r.mix)
		if days>4:continue
		var food=mini(r.daily*(days*2+4),s.economy.provisions(r.n,r.mix,s.economy.court.rate(s,x).rations))
		if food>c.grain-2000 or r.money>budget.cash:continue
		s.corps.equip(c,r.mix)
		c.guard-=r.n
		c.grain-=food
		for name in r.names:
			c.pool.erase(name)
			c.leaders.erase(name)
		s.economy.appoint(s,c)
		s.corps.refresh(c)
		var a=s.armies[s.spawn(p,r.names,r.n,x,"普通步兵",food)]
		a.mix=r.mix
		a.path=path
		a.objective=prev
		a.raid_goal=d.p
		a.raid_owner=d.side
		a.raid_until=s.state.day+days+2
		a.mode="前往劫掠"
		a.departure=s.state.day
		a.origin=p
		s.state.ai_orders+=1
		s.strategy.count(s,"plunder_sorties")
		s.revision+=1
		return true
	return false

# A pursuit is a regular field column. Never follow a moving or hidden target.
func pursuing(s,a):
	var b=s.armies.get(a.chase_raid)
	if not b or not active(s,b) or b.raid_enemy!=a.side or b.p!=a.get("objective",-1):return false
	if not s.strategy.visible(s,a.side,b.p) or s.state.day>a.chase_until or not a.grain or not a.path:return false
	return a.path[0]==b.p or s.regent.safe_step(s,a,a.path[0])

func response(s,c,b,unit=null):
	var side=c.side
	var n=unit.men if unit else mini(c.guard-s.strategy.keep(s,c),maxi(1000,ceili(b.men*1.25)))
	if n<maxi(500,b.men):return {}
	var names=unit.names if unit else s.strategy.operations.roster(s,c,"ride",mini(ceili(n/3000.),mini(3,c.pool.size()-1)))
	if not names:return {}
	if not unit:n=mini(n,s.capacity(names))
	if n<b.men:return {}
	var mix=s.corps.sync(unit) if unit else s.corps.plan(s,c,null,names,n,"ride")
	if not unit and s.corps.issue(s,names,mix,s.corps.stock(s,c)):return {}
	var path=s.path(c.p,b.p,side,mix)
	if not path:return {}
	var prev=c.p
	for p in path:
		if not s.war.land_edge(s,prev,p) or (p!=b.p and not s.regent.safe_step(s,{side=side},p)):return {}
		prev=p
	var days=s.travel_days(c.p,path,mix)
	if days>5:return {}
	var cabinet=s.economy.court.rate(s,side)
	var food=s.economy.field_food(n,mix,120,cabinet.rations)*(days*2+2)
	var load_amount=maxi(0,mini(food,s.economy.provisions(n,mix,cabinet.rations))-(unit.grain if unit else 0))
	if c.p!=b.raid and load_amount>s.freight.supply.surplus(s,c)[1]:return {}
	if load_amount>c.grain or s.economy.wage(n,mix,120,cabinet.military)*(days*2+2)>s.economy.funds[side]:return {}
	return {p=c.p,unit=unit,n=n,mix=mix,names=names,food=load_amount,path=path,days=days,score=days*10+(0 if unit else 3)+(0 if c.p==b.raid else 2)}

func respond(s):
	if not s.economy.rules.ai.active or s.state.ends or s.event:return
	var busy={}
	var targets=[]
	for a in s.armies.values():
		if a.has("chase_raid"):
			if pursuing(s,a):busy[s.armies[a.chase_raid].raid]=true
			else:s.regent.withdraw(s,a)
		if active(s,a) and a.raid_enemy!=s.player and s.strategy.visible(s,a.raid_enemy,a.p):targets.append(a)
	targets.sort_custom(func(a,b):return a.men<b.men if a.men!=b.men else a.id<b.id)
	for b in targets:
		var side=b.raid_enemy
		if b.raid in busy or s.war.current(s,s.cities[b.raid]) or s.economy.payroll(s,side).days:continue
		var best={}
		for c in s.cities.values():
			if c.side!=side or c.type!="city" or s.war.current(s,c):continue
			if c.p!=b.raid and (c.has("famine") or s.strategy.pressure.get(c.p,0)>0 or s.freight.supply.threatened(s,c)):continue
			var candidates=s.muster.teams(s,c)
			if c.pool.size()>=2 and c.grain>0:candidates.append(null)
			for unit in candidates:
				if unit and (unit.has("op32") or unit.side!=side or unit.retreat):continue
				var r=response(s,c,b,unit)
				if r and (not best or r.score<best.score):best=r
		if not best:continue
		var base=s.cities[best.p]
		var a=best.unit
		base.grain-=best.food
		if a:
			s.stop(a)
			a.erase("station")
			a.camp=false
			a.grain+=best.food
		else:
			s.corps.equip(base,best.mix)
			base.guard-=best.n
			for name in best.names:
				base.pool.erase(name)
				base.leaders.erase(name)
			s.economy.appoint(s,base)
			s.corps.refresh(base)
			a=s.armies[s.spawn(base.p,best.names,best.n,side,"普通步兵",best.food)]
			a.mix=best.mix
		a.path=best.path
		a.objective=b.p
		a.chase_raid=b.id
		a.chase_until=s.state.day+best.days+2
		a.mode="驱逐劫掠"
		a.departure=s.state.day
		a.origin=base.p
		busy[b.raid]=true
		s.state.ai_orders+=1
		s.strategy.count(s,"raid_response")
		s.revision+=1
