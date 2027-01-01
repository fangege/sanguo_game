extends RefCounted

var difficulty=preload("res://game/strategy/difficulty.gd").new()
var policy=preload("res://game/strategy/strategy_policy.gd").new()

func plan(s):
	var r=s.economy.rules.ai
	if not r.active or s.state.day<int(r.firstDay):return
	if s.state.get("ai_planned",-1)==s.state.day:return
	if (s.state.day-int(r.firstDay))%maxi(1,int(r.interval))!=0:return
	s.state.ai_planned=s.state.day
	s.state.ai_status={}
	for side in s.cfg.starts:
		if side==s.player or side in s.state.defeated:continue
		s.economy.court.ai(s,side)
		s.economy.plan_governors(s,side)
		var budget=s.recruits.plan(s,side) if s.eras.year_of(s.state)!="legacy" else 99999
		if s.economy.modern:
			var totals=s.recruits.balance(s,side)
			budget=s.ai.economists[s.ai.profile(s,side)].budget(s.economy.funds[side],totals,budget)
		var grand=s.strategy.plan(s,side)
		if grand and s.ai.profile(s,side) not in s.ai.planners:
			var emergency=s.cities.values().any(func(t):return t.side==side and (s.war.current(s,t) or s.strategy.pressure.get(t.p,0)>t.guard))
			if emergency or s.alliance.partners(s,side).any(func(y):return s.cities.values().any(func(t):return t.side==y and s.war.current(s,t))):
				var proposal=s.ai.propose(s,side,r,budget,policy)
				var opts=difficulty.rank(s,side,proposal.choices,r,budget).filter(func(v):return v.get("reinforce",false) or v.goal!=v.target)
				if execute(s,side,r,budget,opts,"待命")=="已出征":
					s.state.ai_status[side]="驰援"
					continue
			if grand.target<0 or s.armies.values().any(func(a):return a.side==side and a.has("ford_watch")):ford_watch(s,side,r,budget)
			if grand.target>=0:s.strategy.operations.order(s,side,grand)
			s.state.ai_status[side]=grand.phase
			continue
		if s.economy.modern and ford_watch(s,side,r,budget):
			s.state.ai_status[side]="增援渡口"
			continue
		s.state.ai_status[side]=launch(s,side,r,budget)
		if s.ai.level(s)>0 and s.eras.year_of(s.state)!="legacy" and s.total(side)>=10 and s.state.ai_status[side]=="已出征":
			var b=s.recruits.balance(s,side)
			if b.net>0 and s.economy.funds[side]>=20*(b.field+b.salary+b.custody):
				for front in mini(4,int(s.total(side)/7)):
					if launch(s,side,r,int(b.net)+600)!="已出征":break

# Defend the near bank of a threatened crossing, never a permanent
# garrison. The ordinary expedition code pays for men, equipment and food.
func pressure(s,side,p,enemies):
	var far=s.river.opposite[p]
	var best=0
	for b in enemies:
		var pos=s.point(b.p)
		var dist=pos.distance_to(s.point(far))/s.STEP
		if dist>6.:continue
		if pos.distance_to(s.point(p))<=dist*s.STEP:continue
		var incoming=far in b.path and p in b.path and b.path.find(far)<b.path.find(p)
		if not incoming and dist>3.5:continue
		best=maxi(best,roundi(100.-dist*12.)+mini(40,int(b.men/100))+(90 if incoming else 0))
	return best

func ford_watch(s,side,r,budget):
	var active=0
	var watch=null
	var enemies=[]
	for a in s.armies.values():
		if a.side==side:
			if a.has("objective"):active+=1
			if a.has("ford_watch"):watch=a
		elif a.men>=500 and s.strategy.visible(s,side,a.p) and not a.retreat and not a.get("returning",false) and not a.has("block") and s.peace.fighting(s,side,a.side):
			enemies.append(a)
	if watch:
		var p=watch.ford_watch
		var home=s.cities.get(watch.origin)
		if pressure(s,side,p,enemies)>0:watch.last_threat=s.state.day
		var ration=s.economy.field_food(watch.men,s.corps.sync(watch),120,s.economy.court.rate(s,side).rations)
		var days=s.travel_days(home.p,s.path(home.p,p,side),watch.mix) if home else 1
		if not home or home.side!=side or s.war.current(s,home) or watch.grain<=ration*(days+1) or watch.men<400 or s.state.day-watch.last_threat>=2 or (not watch.path and watch.p!=p):
			withdraw(s,watch)
		return false
	if not enemies or budget<30 or active>=maxi(2,ceili(s.total(side)*.65)):return false
	if s.state.day<s.state.get("next_watch",{}).get(side,0):return false
	var towns=[]
	for c in s.cities.values():
		if c.side!=side or c.type!="city" or c.guard<maxi(2400,int(r.reserve)+800) or c.pool.size()<2 or s.war.current(s,c):continue
		if enemies.any(func(b):return b.p in s.links[c.p]):continue
		var officers=c.pool.filter(func(n):return n!=c.gov and s.heroes[n].injury<=0)
		if not officers:continue
		officers.sort_custom(func(x,y):return s.heroes[x].lead>s.heroes[y].lead)
		var group=[officers[0]]
		var men=mini(1800,mini(s.capacity(group),int(c.guard/300)*100))
		if men>=800:towns.append([c,group,men])
	if not towns:return false
	var choices=[]
	for p in s.river.opposite:
		if not s.river.public_bank(s,p):continue
		var threat=pressure(s,side,p,enemies)
		if threat<=0 or s.armies.values().any(func(b):return b.p==p or b.get("objective",-1)==p):continue
		for row in towns:
			var c=row[0]
			var dist=s.point(c.p).distance_to(s.point(p))
			if dist>6*s.STEP or dist>=s.point(c.p).distance_to(s.point(s.river.opposite[p])):continue
			choices.append({score=threat-dist/s.STEP*9,origin=c.p,target=c.p,goal=p,names=row[1],men=row[2]})
	choices.sort_custom(func(a,b):return a.score>b.score)
	return execute(s,side,r,budget,choices,"",false,true)=="已出征"

func launch(s,side,r,budget=99999):
	if budget<30:return "保留军费，暂停扩军"
	var proposal=s.ai.propose(s,side,r,budget,policy)
	if not proposal is Dictionary or not proposal.get("choices") is Array or not proposal.get("status") is String:return "休整中"
	var choices=proposal.choices
	if policy.get_script()==preload("res://game/strategy/strategy_policy.gd") and s.ai.profile(s,side) not in s.ai.planners:
		choices=difficulty.rank(s,side,choices,r,budget)
	return execute(s,side,r,budget,choices,proposal.status)

func execute(s,side,r,budget,choices,status,paired=false,watch=false):
	var level=s.ai.level(s)
	var cabinet=s.economy.court.rate(s,side)
	for option in choices:
		if not option is Dictionary or not option.has_all(["origin","target","goal","names","men"]):continue
		if not option.names is Array or not option.men is int:continue
		if option.origin not in s.cities or option.target not in s.cities:continue
		var c=s.cities[option.origin]
		var d=s.cities[option.target]
		if c.side!=side or option.names.size()>3 or not option.names or option.men<500 or option.men>c.guard:continue
		if option.names.any(func(n):return option.names.count(n)!=1):continue
		if option.names.any(func(n):return n not in c.pool or s.heroes[n].injury>0):continue
		if option.men>s.capacity(option.names):continue
		var reinforcing=option.get("reinforce",false)
		if watch:
			if c.p!=d.p or not s.river.public_bank(s,option.goal) or c.gov in option.names:continue
		elif reinforcing:
			if (level<2 and not s.strategy.plan(s,side)) or d.side!=side or option.goal!=d.p or s.war.current(s,d):continue
		elif option.goal==d.p:
			if d.side==side or s.at_peace(side,d.side):continue
		else:
			var threat=s.war.current(s,d)
			if d.side!=side and (not s.alliance.linked(s,side,d.side) or not threat or not s.peace.fighting(s,side,threat.side)):continue
			if not threat or threat.p!=option.goal or s.at_peace(side,threat.side):continue
		var group=option.names
		var relief=reinforcing or option.goal!=d.p
		var path=[]
		var style="ride" if s.ai.entries[s.ai.profile(s,side)].style=="ride" else ""
		if s.economy.modern:
			if not relief and d.wall>0 and s.war.required(s,d):
				style="siege"
			else:
				path=s.path(c.p,option.goal,side)
				if not path:continue
				var land=[s.terrain_at(c.p),s.terrain_at(option.goal)]
				for p in path:land.append(s.terrain_at(p))
				if (land.count(2)+land.count(3))*3>=land.size():style="rough"
				elif land.count(0)*2>=land.size():style="ride"
		var mix=s.corps.plan(s,c,null,group,option.men,style)
		if s.economy.modern:
			var budget_left=budget
			if c.gov in group:budget_left-=ceili(s.economy.limits(c).coin*s.heroes[c.gov].politics*.0011)
			if s.economy.wage(option.men,mix,60,cabinet.military)>budget_left or s.war.equipment(mix)*2>s.economy.funds[side]:
				mix=s.corps.plan(s,c,null,group,option.men,"thrifty")
			if s.corps.issue(s,group,mix,s.corps.stock(s,c)):continue
		if s.corps.total(mix)<500 or s.corps.conflict(c,mix):continue
		var mission_food=0
		if not s.economy.modern:
			path=s.path(c.p,option.goal,side,mix)
			if not path:continue
		else:
			if s.corps.conflict(c,mix):continue
			var need=s.corps.total(mix)
			if not relief and need<s.war.minimum(d):continue
			var cost=s.war.equipment(mix)
			var rounds=0 if relief else s.war.supply_rounds(s,d,mix,need)
			if not relief and s.armies.values().any(func(b):return b.side==d.side and s.point(b.p).distance_to(s.point(d.p))<40 and b.men>need and not b.has("block")):continue
			var defended=not relief and d.type=="city" and s.muster.strength_at(s,d)>0
			if defended:
				# Check the actual equipped force before debiting any stock.
				var column={names=group,men=need,mix=mix,morale=88,side=side,kind="普通步兵"}
				var odds=s.war.estimate(s,column,d,true)
				var floor_odds=[46,41,40,40][level]
				if paired:floor_odds=30
				if odds<floor_odds:continue
			path=s.path(c.p,option.goal,side,mix)
			if not path:continue
			# Evaluate the actual route after siege equipment changes its cost.
			# Skip this candidate before spending anything, then try the next.
			if not relief and difficulty.exposed_route(s,side,d,path,need):continue
			if watch:
				if path.size()>7 or need<800:continue
				var prev=c.p
				var safe=true
				for hex in path:
					if s.edge(prev,hex) in s.crossings or not safe_step(s,{side=side},hex):
						safe=false
						break
					prev=hex
				if not safe:continue
			var travel=s.travel_days(c.p,path,mix)
			var e=s.economy
			var allowed=budget
			if c.gov in group:allowed-=ceili(e.limits(c).coin*s.heroes[c.gov].politics*.0011)
			if e.wage(need,mix,60,cabinet.military)>allowed:continue
			var reserve=0
			if level>=2 and not relief:
				reserve=e.wage(need,mix,120,cabinet.military)*(1 if level==2 else 2)
			if not relief and s.total(side)<=6:
				reserve+=4*e.wage(need,mix,180,cabinet.military)+6*(e.raw_ledger(s,c).salary+e.captive_cost()*c.captives.size())
			if e.funds[side]<reserve+cost+rounds*e.wage(need,mix,180,cabinet.military)+travel*e.wage(need,mix,120,cabinet.military):continue
			mission_food=rounds*e.field_food(need,mix,180,cabinet.rations)+travel*e.field_food(need,mix,120,cabinet.rations)
			# Long missions rely on freight after the initial load.
			var ceiling=e.provisions(need,mix,cabinet.rations)
			if watch:
				if c.grain<ceiling*2 or e.funds[side]<cost+10*e.wage(need,mix,120,cabinet.military):continue
			if c.grain<mini(mission_food,ceiling):continue
			s.economy.funds[side]-=cost
		s.corps.equip(c,mix)
		for n in group:
			c.pool.erase(n)
			c.leaders.erase(n)
		s.economy.appoint(s,c)
		var men=s.corps.total(mix)
		c.guard-=men
		s.corps.refresh(c)
		var supplies=mini(c.grain,s.economy.provisions(men,mix,cabinet.rations))
		c.grain-=supplies
		var uid=s.spawn(c.p,group,men,side,"普通步兵",supplies)
		var a=s.armies[uid]
		a.mix=mix
		a.departure=s.state.day
		a.origin=c.p
		a.objective=option.goal
		if watch:
			a.ford_watch=option.goal
			a.last_threat=s.state.day
			if not s.state.has("next_watch"):s.state.next_watch={}
			s.state.next_watch[side]=s.state.day+5
			s.state.ford_orders=s.state.get("ford_orders",0)+1
		elif reinforcing:
			a.reinforce=true
			s.state.reinforcements=s.state.get("reinforcements",0)+1
		elif option.goal!=d.p:
			a.relief=true
			s.state.aid_orders=s.state.get("aid_orders",0)+1
		a.mode=("支援" if reinforcing else "解围" if option.goal!=d.p else "进攻")+d.title
		if watch:a.mode="驰援"+s.river.docks[option.goal]
		a.path=path
		s.state.ai_orders+=1
		if s.sight.enabled:s.sight.refresh(s)
		var message="%s军 %s 率 %d 人自%s出征，目标%s"%[s.side_name(side),group[0],men,c.title,s.river.docks[option.goal] if watch else d.title]
		if s.sight.seen(c.p):
			if not s.sight.seen(option.goal if watch else d.p):message="%s军 %s 率 %d 人自%s出征"%[s.side_name(side),group[0],men,c.title]
			s.msg(message)
			s.bulletin(c.p,"出征",message,uid)
		if paired:
			s.state.joint_orders=s.state.get("joint_orders",0)+1
		elif level>=2 and not reinforcing and option.goal==d.p and d.guard>men*(.85 if level==2 else .6) and s.economy.modern:
			# A second paid march from another origin. Both routes must be feasible.
			var left=budget-s.economy.wage(men,mix,60,cabinet.military)
			var partners=choices.filter(func(v):return v is Dictionary and v.has("origin") and v.origin!=c.p and v.get("goal")==d.p and v.get("target")==d.p)
			if left>=30 and partners and s.ai.profile(s,side) not in s.ai.planners:
				execute(s,side,r,left,partners,status,true)
		return "已出征"
	return status

func resettle(s,side,names,men,grain,p,mix=[]):
	var best=null
	var dist=INF
	for c in s.cities.values():
		if c.side!=side or s.war.current(s,c):continue
		var d=s.point(c.p).distance_to(s.point(p))
		if d<dist:dist=d;best=c
	if best!=null:
		var take=mini(men,s.economy.free_beds(best))
		var remaining=s.corps.portion(mix if mix else s.corps.ZERO,men)
		var part=s.corps.portion(remaining,take)
		s.corps.receive(best,part)
		remaining=s.corps.add(remaining,part,-1)
		s.corps.sync(best)
		var excess=men-take
		for c in s.cities.values():
			if not excess:break
			if c.side!=side or c==best or s.war.current(s,c):continue
			var number=mini(excess,s.economy.free_beds(c))
			
			part=s.corps.portion(remaining,number)
			s.corps.receive(c,part)
			remaining=s.corps.add(remaining,part,-1)
			s.corps.refresh(c)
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
	if not ferry:c=s.muster.defense(s,c)
	if (c.men if ferry else c.guard)<=0:
		s.notify_attack(a.side,p,a.id,true)
		return not s.event.is_empty()
	var d={"names":[],"men":c.men,"power":c.men,"plan":0} if ferry else s.economy.line(s,c)
	var count=c.men if ferry else c.guard
	var atk=s.growth.best(s,a.names)
	var enemy=s.economy.army_force(s,a,null if ferry else c)*s.growth.factor(atk)
	s.event={kind="提示",protect=true,id=a.id,f=a.id,p=p,left=d.names.duplicate(),right=a.names.duplicate(),title=a.names[0]+"军",own=count,other=a.men,force_left=d.power*count/maxf(1,d.men),force_right=enemy,enemy_plan=atk,rank=0}
	if not ferry and c.has("roster"):s.event.rank=s.growth.rank(s,d.names)
	s.growth.forecast(s.event,d.plan)
	s.notify_attack(a.side,p,a.id)
	return true

func siege(s,a,c,manual={}):
	s.encounter.settlement.siege(s,a,c,manual)

func secure(s,a,p,manual={}):
	return s.encounter.settlement.secure(s,a,p,manual)

# Canceled expeditions remain campaign units until they physically arrive.
# Do not use the player's retreat flag: a returning AI is still a legal target.
func stand(s,a,c):
	s.stop(a)
	for k in ["chase_raid","chase_until","op32","move32","role32","post32","ford_watch","last_threat","objective","relief","reinforce","returning","retry_day","origin","rest","departure","bank","rush"]:
		a.erase(k)
	a.p=c.p
	a.pos=s.point(c.p)
	a.port=-1
	a.voyage=[]
	a.station=c.p
	a.camp=true
	a.mode="驻城"
	s.revision+=1

func homecoming(s,a,c):
	# A column that cannot fit in the reserves stays in a free team slot.
	if c.type=="city" and s.economy.modern and s.room_for(c,a) and a.men>s.economy.free_beds(c):
		stand(s,a,c)
		return
	var plan=s.disband_plan(c,a)
	s.corps.receive(c,s.corps.portion(s.corps.sync(a),plan.kept))
	s.corps.refresh(c)
	c.pop+=plan.gain
	if c.type=="city" and s.economy.modern:s.war.update(c)
	c.pool.append_array(a.names)
	s.economy.appoint(s,c)
	s.economy.deposit(c,0,a.grain)
	s.armies.erase(a.id)
	s.revision+=1

func safe_step(s,a,p):
	if s.sealed(a.side,p):return false
	if s.protected_at(a.side,p) and not s.borrowed(a.side,p):return false
	if p in s.cities or p in s.state.fords:
		var owner=s.river.owner(s,p)
		if owner and owner!=a.side and not s.borrowed(a.side,p):return false
	for b in s.armies.values():
		if b.p==p and b.port<0 and b.side!=a.side and not s.at_peace(a.side,b.side):return false
	return true

func withdraw(s,a):
	if a.id not in s.armies:return
	for key in ["raid_goal","raid_owner","raid_until","chase_raid","chase_until","cart_order","cart_until","cart_guard"]:a.erase(key)
	s.stop(a)
	for k in ["op32","move32","role32","post32","ford_watch","last_threat","relief","reinforce","objective","station","rest","rush","departure"]:
		a.erase(k)
	a.returning=true
	a.camp=false
	a.mode="撤军"
	s.revision+=1
	# Finish returning to the embarkation bank before planning over land.
	if a.port>=0:
		a.voyage=[a.p]
		return
	if a.p in s.cities and s.cities[a.p].side==a.side and not s.war.current(s,s.cities[a.p]):
		if a.pos.distance_to(s.point(a.p))<.1:homecoming(s,a,s.cities[a.p])
		else:
			a.path=[a.p]
			a.objective=a.p
		return
	var towns=s.cities.values().filter(func(c):return c.side==a.side and not s.war.current(s,c))
	var here=s.point(a.p)
	towns.sort_custom(func(x,y):return here.distance_squared_to(s.point(x.p))<here.distance_squared_to(s.point(y.p)))
	for town in towns:
		var path=s.path(a.p,town.p,a.side,s.corps.sync(a),true)
		if not path or path.any(func(p):return not safe_step(s,a,p)):continue
		a.objective=town.p
		a.path=path
		a.erase("retry_day")
		return
	# Surrounded: retry next turn rather than repeatedly running A* each frame.
	a.retry_day=s.state.day

func move(s,a,dt,after_tick=false):
	if a.get("landed",-1)==s.state.day or a.has("block") or s.stationed(a):return
	if a.has("cart_order"):
		if not convoy_active(s,a):
			withdraw(s,a)
			return
		if not a.path:return
	if a.has("chase_raid") and not s.raid.pursuing(s,a):
		withdraw(s,a)
		return
	var returning=a.get("returning",false)
	if returning:
		if a.port>=0 and not a.path:
			a.pos=a.pos.move_toward(s.point(a.p),dt*s.sailing(a))
			if a.pos.distance_to(s.point(a.p))<.01:
				a.voyage=[]
				s.river.land(s,a)
			return
		if not a.path:
			if a.get("retry_day",-1)!=s.state.day:withdraw(s,a)
			return
		var town=s.cities.get(a.get("objective",-1))
		if not town or town.side!=a.side or s.war.current(s,town) or not safe_step(s,a,a.path[0]):
			withdraw(s,a)
			return
	if not returning and s.strategy.operations.hold(s,a):return
	if a.get("reinforce",false) and s.cities[a.objective].side!=a.side:
		s.peace.cancel(s,a)
		return
	if a.get("relief",false) and not s.armies.values().any(func(b):return b.has("block") and b.p==a.objective):
		s.peace.cancel(s,a)
		return
	if s.economy.modern and a.men>0 and not a.grain and not returning:
		s.peace.cancel(s,a)
		return
	if not a.has("objective") or not a.path or a.get("rest",0.)>0:
		if a.has("rest"):a.rest-=dt
		return
	var p=a.path.front()
	if a.has("ford_watch") and (s.occupied(a,a.ford_watch) or s.edge(a.p,p) in s.crossings):
		withdraw(s,a)
		return
	if s.sealed(a.side,p):withdraw(s,a);return
	if s.barred(a,p):s.peace.cancel(s,a);return
	var landed=false
	if s.occupied(a,p):
		if returning and a.path.size()>1 and not safe_step(s,a,a.path[1]):
			withdraw(s,a)
			return
		if a.path.size()<2 or s.occupied(a,a.path[1]) or s.edge(a.p,p) in s.crossings or s.edge(p,a.path[1]) in s.crossings:
			a.pos=s.point(a.p)
			return
		if a.pos.distance_to(s.point(p))<.01:
			a.path.pop_front()
			p=a.path.front()
			if s.sealed(a.side,p):withdraw(s,a);return
			if s.barred(a,p):s.peace.cancel(s,a);return
	if s.edge(a.p,p) in s.crossings:
		if a.port<0:
			if returning and not safe_step(s,a,a.p):
				withdraw(s,a)
				return
			if a.p in s.state.fords and offer(s,a,a.p):return
			if not s.river.public_bank(s,a.p) and not secure(s,a,a.p):return
			a.bank=a.p
			a.port=a.p
			a.voyage=s.passage(a.p,p)
			return
		if s.war.beach(s,a,p,dt,after_tick):return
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
		if returning or a.has("move32"):break
		if b.side==a.side or s.at_peace(a.side,b.side) or b.port>=0:continue
		if b.p!=p and b.p!=a.p and b.p not in s.links[a.p]:continue
		if s.muster.posted(s,b):continue
		if b.side==s.player:
			if b.p!=p and not s.peace.fighting(s,a.side,b.side) and s.river.owner(s,a.objective)!=b.side:continue
			if b.retreat or (a.p==b.p and not landed):continue
			if b.men==0:
				if b.p!=p or b.p in s.cities:continue
				resettle(s,b.side,b.names,0,b.grain,b.p)
				s.armies.erase(b.id)
				s.revision+=1
				if b.side==s.player or s.sight.seen(b.p):s.bulletin(b.p,"撤回",b.names[0]+"一行遭遇敌军，已撤回己方城池")
				continue
			a.rest=4.
			s.contact(b,a.p,a.id)
			return
		if b.p!=p:continue
		s.encounter.settlement.field(s,a,b,p)
		return
	if p in s.cities and s.cities[p].side!=a.side and not s.borrowed(a.side,p):
		if s.war.required(s,s.cities[p]):
			var lead=s.war.current(s,s.cities[p])
			if lead and lead.side==a.side and s.ai.level(s)>=2 and not landed and a.port<0:
				# Stay on the approach and join via the usual adjacent reinforcement checks.
				a.mode="支援"
				a.pos=s.point(a.p)
				return
			s.war.start(s,a,s.cities[p],false,after_tick)
		elif not offer(s,a,p):siege(s,a,s.cities[p])
		return
	var q=s.point(p)
	if not landed:a.dir=(q-a.pos).normalized()
	a.pos=a.pos.move_toward(q,dt*s.speed(a)/s.cost(a.p,p,a))
	if a.pos.distance_to(q)>.01:return
	if s.occupied(a,p):return
	if p in s.state.fords and (offer(s,a,p) or not secure(s,a,p)):return
	a.p=p
	a.scout_steps=a.get("scout_steps",0)+1
	a.path.pop_front()
	if a.path.is_empty():
		if a.has("cart_order"):
			a.mode="护送" if a.cart_guard else "截运"
			return
		s.scouting[a.id]={action="收兵",p=p,men=a.men,place=s.cities[p].title if p in s.cities else "抵达目的地"}
		if a.get("reinforce",false) and p in s.cities and s.cities[p].side==a.side and s.cities[p].type=="city" and s.room_for(s.cities[p],a):
			stand(s,a,s.cities[p])
			return
		if a.has("raid_goal"):
			a.mode="劫掠待命"
			return
		if a.has("op32"):
			a.mode=a.role32+"待命"
			a.camp=true
			return
		if a.get("ford_watch",-1)==p:
			a.mode="驻守渡口"
			s.scouting[a.id]={action=a.mode,p=p,men=a.men,place=s.river.docks[p]}
		elif returning:
			homecoming(s,a,s.cities[p])
		elif p in s.cities and s.cities[p].side==a.side:
			resettle(s,a.side,a.names,a.men,a.grain,p,s.corps.sync(a))
			s.armies.erase(a.id)
		else:withdraw(s,a)

# A short-range detachment must pay for its men and supplies and physically
# reach a visible wagon. Give up if it disappears, crosses water or changes hands.
func convoy_active(s,a):
	if a.men<s.freight.MIN_CAPTURE or not a.grain or s.state.day>a.cart_until:return false
	for t in s.state.convoys:
		if t.id!=a.cart_order:continue
		if t.node>=s.freight.SEA or t.p in s.cities or t.p in s.state.fords:return false
		if a.cart_guard:
			if t.side!=a.side:return false
		elif not s.peace.fighting(s,a.side,t.side) or not s.strategy.visible(s,a.side,t.p):return false
		if t.node!=a.objective:
			if s.point(a.p).distance_to(s.point(t.p))>4*s.STEP:return false
			var route=s.path(a.p,t.p,a.side,a.mix)
			if not route and a.p!=t.p:return false
			var prev=a.p
			for q in route:
				if not s.war.land_edge(s,prev,q) or not safe_step(s,a,q):return false
				prev=q
			a.path=route
			a.objective=t.p
		return true
	return false

func convoy_orders(s):
	if not s.economy.rules.ai.active or s.state.ends or s.event:return
	var busy={}
	for a in s.armies.values():
		if not a.has("cart_order"):continue
		if convoy_active(s,a):busy[a.side]=true
		else:withdraw(s,a)
	for t in s.state.convoys:
		if t.node>=s.freight.SEA or t.p in s.cities or t.p in s.state.fords:continue
		if t.cargo[4]<500 and t.cargo[3]<500 and t.cargo.slice(0,3).max()<100:continue
		var guarded=false
		var threat=false
		for a in s.armies.values():
			if a.port>=0 or a.retreat or not a.men:continue
			if a.side==t.side and a.p==t.p:guarded=true
			if a.men>=500 and s.peace.fighting(s,t.side,a.side) and s.strategy.visible(s,t.side,a.p) and s.point(a.p).distance_to(s.point(t.p))<4*s.STEP:threat=true
		if guarded:continue
		var best={}
		for c in s.cities.values():
			var side=c.side
			if side==s.player or side in busy or c.type!="city" or c.pool.size()<2 or c.guard<1700:continue
			if s.point(c.p).distance_to(s.point(t.p))>4*s.STEP:continue
			var escort=side==t.side
			if escort:
				if not threat:continue
			elif not s.peace.fighting(s,side,t.side) or not s.strategy.visible(s,side,t.p):continue
			if s.war.current(s,c) or c.has("famine") or s.economy.payroll(s,side).days:continue
			var r=s.raid.response(s,c,{p=t.p,men=500,raid=-1})
			if not r or r.days>2:continue
			r.guard=escort
			r.score+=r.path.size()-(100 if escort else 0)
			if not best or r.score<best.score:best=r
		if not best:continue
		var base=s.cities[best.p]
		base.grain-=best.food
		s.corps.equip(base,best.mix)
		base.guard-=best.n
		for name in best.names:
			base.pool.erase(name)
			base.leaders.erase(name)
		s.economy.appoint(s,base)
		s.corps.refresh(base)
		var a=s.armies[s.spawn(base.p,best.names,best.n,base.side,"普通步兵",best.food)]
		a.mix=best.mix
		a.path=best.path
		a.objective=t.p
		a.cart_order=t.id
		a.cart_guard=best.guard
		a.cart_until=s.state.day+best.days+1
		a.mode="护送" if a.cart_guard else "截运"
		a.departure=s.state.day
		a.origin=base.p
		busy[base.side]=true
		s.strategy.count(s,"cart_guards" if best.guard else "cart_hunts")
		s.state.ai_orders+=1
		s.revision+=1
