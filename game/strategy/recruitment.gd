extends RefCounted
const STAY=4
const LIMIT=3
const AI_HIRE_GAP=6
const LORDS={"wei":"曹操","shu":"刘备","wu":"孙权"}
var visitors=JSON.parse_string(FileAccess.get_file_as_string("res://data/visitors.json"))

var schedule=JSON.parse_string(FileAccess.get_file_as_string("res://data/debuts.json"))
var city_regions={}

func _init():
	for city in JSON.parse_string(FileAccess.get_file_as_string("res://data/cities.json")).values():
		city_regions[city.name]=city.region

func lord(s,side):
	var year=s.eras.year_of(s.state)
	if year in s.eras.data.eras and side in s.eras.data.eras[year].forces:
		return s.eras.data.eras[year].forces[side].lord
	return LORDS.get(side,"")

func available(s,side):
	return s.state.get("offers",{}).get(side,{})

func init(s):
	var fresh=not s.state.has("offers")
	var year=s.eras.year_of(s.state)
	if fresh:
		s.state.offers={}
		s.state.recruited={}
		for side in s.cfg.starts:
			s.state.offers[side]={}
			s.state.recruited[side]=0
	if s.state.has("pending_debuts"):
		if fresh:refresh(s,true)
		return
	s.state.pending_debuts={}
	s.state.travelling={}
	if year!="legacy":
		# Add guests missing from the scenario. Posted characters keep their jobs.
		var guests=visitors.keys()
		var extra=s.growth.data.profiles if year!="228" else s.eras.data.profiles
		for n in extra:
			if n in s.economy.rules.renowned or n in ["郭嘉","荀彧","典韦","高顺","贾诩","刘晔","张任","文聘","陈宫","吕布","庞德","太史慈"]:guests.append(n)
		for n in guests:
			if n in s.heroes or n in s.state.fallen:continue
			s.officer(n)
			s.state.ready.append(n)
	for n in s.heroes:
		if s.heroes[n].status=="流亡" and n not in s.state.ready:s.state.ready.append(n)
	for n in s.state.ready.duplicate():
		s.heroes[n].status="在野"
		if year=="legacy" or n not in schedule:continue
		var row=schedule[n]
		var excluded=fresh and int(year)>row.get("lastStart",999)
		if not excluded and due(s.state,n)>s.state.day:
			# Retain generated stats across saves without leaking future names into rankings.
			s.state.pending_debuts[n]=s.heroes[n]
		elif not excluded:continue
		s.state.ready.erase(n)
		s.heroes.erase(n)
	if fresh:refresh(s,true)
	else:
		for rows in s.state.offers.values():
			for n in rows.keys():
				if n not in s.state.ready or rows.keys().find(n)>=LIMIT:rows.erase(n)
				else:rows[n]=mini(rows[n],s.state.day+STAY)

func due(state,n):
	var row=schedule[n]
	var year=maxi(row.year,row.get("birth",0)+17)
	return (year-int(state.era))*12+2+3*int(row.season)-state.get("month_offset",0)

func valid(data,starts):
	if not data.has("offers"):return true
	if not data.offers is Dictionary or not data.get("recruited") is Dictionary:return false
	if not data.get("next_ai_hire",{}) is Dictionary:return false
	for side in data.get("next_ai_hire",{}):
		if side not in starts or typeof(data.next_ai_hire[side])!=TYPE_INT:return false
	var modern=data.has("pending_debuts")
	if modern:
		if not data.pending_debuts is Dictionary or not data.get("travelling") is Dictionary:return false
		for n in data.pending_debuts:
			if n not in schedule or n in data.heroes or n in data.fallen or data.get("era","legacy")=="legacy":return false
			if due(data,n)<=data.day or not data.pending_debuts[n] is Dictionary:return false
			if not data.pending_debuts[n].has_all(["war","energy","loyal","injury","status","lead"]):return false
		for n in data.travelling:
			if n not in data.ready or typeof(data.travelling[n])!=TYPE_INT or data.travelling[n]<=data.day:return false
	var seen={}
	for side in data.offers:
		var rows=data.offers[side]
		if side not in starts or not rows is Dictionary or rows.size()>(LIMIT if modern else 5):return false
		for n in rows:
			if not n in data.ready or n in seen or typeof(rows[n])!=TYPE_INT or rows[n]<=data.day or rows[n]>data.day+(STAY if modern else 5) or n in data.get("travelling",{}):return false
			seen[n]=true
	for side in starts:
		if side not in data.offers or typeof(data.recruited.get(side))!=TYPE_INT:return false
	var wild={}
	for n in data.ready:
		if n in wild or n not in data.heroes or n in data.fallen:return false
		wild[n]=true
	for c in data.cities.values():
		if not c is Dictionary or not c.get("pool") is Array or not c.get("captives") is Array:return false
		for n in c.pool+c.captives:
			if n in wild:return false
	for a in data.armies.values():
		if not a is Dictionary or not a.get("names") is Array:return false
		for n in a.names:
			if n in wild:return false
	return true

func refresh(s,opening=false):
	var market_rng=RandomNumberGenerator.new()
	market_rng.seed=s.rng.state ^ (s.state.day*7919)
	var day=s.state.day
	var free=s.state.ready.duplicate()
	var sides=s.cfg.starts.keys()
	for side in sides:
		var rows=available(s,side)
		for n in rows.keys():
			if side in s.state.defeated or n not in free:rows.erase(n)
			elif rows[n]<=day:
				rows.erase(n)
				s.state.travelling[n]=day+market_rng.randi_range(5,10)
			else:free.erase(n)
	for n in s.state.travelling.keys():
		if s.state.travelling[n]<=day or n not in s.state.ready:s.state.travelling.erase(n)
		else:free.erase(n)
	for i in range(sides.size()-1,0,-1):
		var j=market_rng.randi_range(0,i)
		var tmp=sides[j]
		sides[j]=sides[i]
		sides[i]=tmp
	var towns={}
	var regions={}
	var active=[]
	for c in s.cities.values():
		if c.type!="city" or c.side in s.state.defeated or c.side not in sides or s.war.current(s,c):continue
		towns[c.title]=c.side
		var region=s.economy.sites[c.id].region
		if region not in regions:regions[region]=[]
		if c.side not in regions[region]:regions[region].append(c.side)
		if c.side not in active:active.append(c.side)
	# A debut gets first choice of a vacancy, before ordinary travelling visitors.
	for n in s.state.pending_debuts.keys():
		if due(s.state,n)>day:continue
		var hero=s.state.pending_debuts[n]
		s.state.pending_debuts.erase(n)
		if n in s.heroes or n in s.state.fallen:continue
		s.heroes[n]=hero
		s.growth.refresh(n,hero)
		s.armory.debut(s,n)
		s.state.ready.append(n)
		var city=schedule[n].city
		var picks=[towns.get(city,"")]
		picks.append_array(regions.get(city_regions.get(city,""),[]))
		picks.append_array(sides)
		var placed=false
		for side in picks:
			if side not in active or available(s,side).size()>=LIMIT:continue
			available(s,side)[n]=day+STAY
			if side==s.player:s.bulletin(s.home(),"内政","%s在%s登场，来访停留%d回合"%[n,city,STAY])
			placed=true
			break
		if not placed:free.append(n)
	for side in sides:
		if not free:break
		var rows=available(s,side)
		if side not in active or rows.size()>=LIMIT:continue
		if not opening and market_rng.randf()>=.25:continue
		var choices=free
		if opening or market_rng.randf()<.7:
			var local=[]
			var nearby=[]
			for n in free:
				var city=schedule.get(n,{}).get("city","")
				if towns.get(city)==side:local.append(n)
				elif side in regions.get(city_regions.get(city,""),[]):nearby.append(n)
			if local:choices=local
			elif nearby:choices=nearby
		var n=choices[market_rng.randi_range(0,choices.size()-1)]
		free.erase(n)
		rows[n]=day+STAY

func price(s,n):
	var u=s.heroes[n]
	var best=maxi(maxi(u.war,u.lead),maxi(u.wit,u.politics))
	var score=.65*best+.25*(u.war+u.lead+u.wit+u.politics+u.charm)/5.+.10*minf(100.,u.lead)+s.growth.passive(u)
	return 3000 if score>=91 else 2000 if score>=85 else 1200 if score>=78 else 800 if score>=71 else 400

func reason(s,c,n):
	if not c or c.side in s.state.defeated:return "没有可入驻城池"
	if s.war.current(s,c):return "围城期间无法入驻"
	if available(s,c.side).get(n,0)<=s.state.day or n not in s.state.ready or n in s.state.fallen:return "该武将已离开"
	if s.economy.funds[c.side]<price(s,n):return "国库金钱不足"
	return ""

func hire(s,c,n):
	if reason(s,c,n):return false
	var cost=price(s,n)
	s.economy.funds[c.side]-=cost
	s.state.ready.erase(n)
	available(s,c.side).erase(n)
	s.state.recruited[c.side]+=1
	c.pool.append(n)
	s.heroes[n].status="在役"
	s.economy.appoint(s,c)
	s.revision+=1
	if c.side==s.player:
		s.msg("%s加入%s，已付%d金"%[n,c.title,cost])
		s.bulletin(c.p,"内政",s.note)
	return true

func release(s,n):
	s.economy.court.revoke(s,n)
	if n in s.state.fallen or n not in s.heroes:return
	s.heroes[n].status="在野"
	if n not in s.state.ready:s.state.ready.append(n)

func dismiss(s,c,n):
	if n not in c.pool or n==lord(s,c.side):return false
	c.pool.erase(n)
	c.leaders.erase(n)
	release(s,n)
	s.economy.appoint(s,c)
	s.revision+=1
	return true

func balance(s,side,replacement=null,opening=false):
	var b={coin_loss=0,crop_loss=0,guard_pay=0,gross=0,salary=0,custody=0,field=0,food=0,crop=0,men=0,mix=s.corps.ZERO.duplicate(),net=0,count=0}
	for l in s.economy.accounts(s,side,replacement,opening).values():
		b.coin_loss+=l.coin_loss
		b.crop_loss+=l.crop_loss
		b.guard_pay+=l.pay
		b.gross+=l.coin
		b.salary+=l.salary
		b.count+=l.headcount
		b.custody+=l.custody
		b.field+=l.field
		b.net+=l.gold
		b.crop+=l.crop
		b.food+=l.food
	for a in s.armies.values():
		if a.side!=side:continue
		b.men+=a.men
		b.mix=s.corps.add(b.mix,a.get("mix",s.corps.ZERO))
		if not s.stationed(a):b.food-=s.economy.ration(a,s)
	return b

func margin(s,side,b):
	return s.ai.economists[s.ai.profile(s,side)].margin(s,side,b)

func plan(s,side):
	var policy=s.ai.economists[s.ai.profile(s,side)]
	var e=s.economy
	var b=balance(s,side)
	var cash=e.funds[side]
	var towns=s.cities.values().filter(func(c):return c.side==side)
	if not towns:return 0
	if policy.crisis(b,cash):
		s.peace.seek_relief(s,side)
		for c in towns:
			for n in c.pool.duplicate():
				if n!=c.gov and n not in c.leaders and c.pool.size()>1 and dismiss(s,c,n):
					return 0
		for a in s.armies.values():
			if a.side!=side or a.men>1800 or a.port>=0 or a.p not in s.cities or s.cities[a.p].side!=side:continue
			s.regent.resettle(s,side,a.names,a.men,a.grain,a.p,s.corps.sync(a))
			s.armies.erase(a.id)
			s.revision+=1
			break
		return 0
	var room=margin(s,side,b)
	if room<=0 or e.payroll(s,side).days:return 0
	# Refill a friendly formation before considering another expedition.
	for a in s.armies.values():
		if a.side!=side or a.p not in s.cities or a.port>=0 or a.retreat or a.has("move32") or a.has("op32"):continue
		var c=s.cities[a.p]
		if c.side!=side or c.guard<=e.rules.ai.reserve:continue
		var add=mini(policy.reinforce(s,a,c,room),mini(s.capacity(a.names)-a.men,c.guard-int(e.rules.ai.reserve)))
		if add<100:continue
		var mix=s.corps.plan(s,c,a,a.names,a.men+add)
		var delta=s.corps.total(mix)-a.men
		if delta<=0 or s.corps.conflict(c,mix,a.mix):continue
		var location=e.rate(s,a)
		var cabinet=e.court.rate(s,side)
		var extra=e.wage(a.men+delta,mix,location,cabinet.military)-e.wage(a.men,a.mix,location,cabinet.military)
		var grain=e.field_food(a.men+delta,mix,location,cabinet.rations)-e.ration(a,s)
		if extra>room or grain>b.food+int(c.grain/10):continue
		var fee=s.war.equipment(mix,a.mix)
		if fee>e.funds[side]:continue
		e.funds[side]-=fee
		s.corps.equip(c,mix,a.mix)
		c.guard-=delta
		s.corps.refresh(c)
		a.mix=mix
		a.men+=delta
		s.trim_grain(a)
		room-=extra
		b.food-=grain
	if room<e.scale.salary or b.net<e.scale.salary:return maxi(0,room)
	# Avoid collecting every visitor when posts are already staffed.
	if not policy.recruit(s,towns,cash,b):return room
	if e.modern and s.state.get("next_ai_hire",{}).get(side,0)>s.state.day:return room
	var host=null
	var pick=""
	var score=-1.
	for c in towns:
		for n in available(s,side):
			var fee=price(s,n)
			if cash-fee<maxi(400,b.salary+b.custody+b.field) or reason(s,c,n):continue
			var u=s.heroes[n]
			var value=policy.value(u,c,fee)
			var q=s.strategy.plan(s,side)
			if q:
				if c.type!="city":value-=60
				elif c.p in q.bases and c.pool.size()<3:value+=85+u.lead*.2
				elif c.pool.size()==1 and c.guard>=2000:value+=36
				elif not c.gov:value+=u.politics*.4
			if value>score:score=value;pick=n;host=c
	if host and hire(s,host,pick):
		room-=maxi(0,b.net-balance(s,side).net)
		if e.modern:
			if not s.state.has("next_ai_hire"):s.state.next_ai_hire={}
			s.state.next_ai_hire[side]=s.state.day+AI_HIRE_GAP
	return maxi(0,room)

func preview(s,c,remove,add,men=0,previous=null,mix=[],projected=null):
	var e=s.economy
	var after=projected if projected!=null else c.duplicate(true)
	for n in remove:after.pool.erase(n)
	for n in add:
		if n not in after.pool:after.pool.append(n)
	e.appoint(s,after)
	var current=balance(s,c.side)
	var projected_balance=balance(s,c.side,after)
	var change=projected_balance.gross-current.gross if projected==null else projected_balance.net-current.net+projected_balance.salary-current.salary
	# Moving a name between city and army changes only the governor premium.
	var staff=e.court.rate(s,c.side)
	var premium=4*int(e.scale.salary)
	if e.governed(s,c) and c.gov not in staff.posts.values():change+=premium
	if e.governed(s,after) and after.gov not in staff.posts.values():change-=premium
	var location=e.rate(s,previous) if previous else (90 if e.modern else 60)
	var old=e.wage(previous.men,previous.mix,location) if previous else 0
	return current.net+change+roundi((old-e.wage(men,mix,location))*(1.-staff.military))

func support(e,b):
	# A simultaneous expansion in 1-officer / 1000-soldier groups at home.
	var pay=e.scale.fieldPay
	var food=e.scale.fieldFood
	if e.modern and b.men>0 and e.corps.total(b.mix)==b.men:
		pay=0.
		food=0.
		for i in 7:
			pay+=b.mix[i]*e.PAY[i]
			food+=b.mix[i]*e.FOOD[i]
		pay=ceili(pay/b.men)
		food=ceili(food/b.men)
	var gold_room=b.net-ceili(b.gross*.2)
	var food_room=b.food-ceili(b.crop*.2)
	var by_gold=floori(gold_room/float(e.scale.salary+pay))
	var by_food=floori(food_room/float(food))
	return maxi(0,mini(by_gold,by_food))

func describe(s):
	var b=balance(s,s.player)
	var e=s.economy
	var n=support(e,b)
	var tail="金粮留20%% · 驻城可增%d将和%d兵 · 建议共%d将%d兵"%[n,n*1000,b.count+n,b.men+n*1000] if n else "金粮留20%后不足增编1将和千兵"
	if b.net<0:tail="赤字 · 库金可撑%d轮"%int(e.funds[s.player]/-b.net)
	if b.food<0 and b.net<0:tail+=" · 每轮缺粮%d"%-b.food
	if b.food<0 and b.net>=0:tail="每轮缺粮%d · 暂缓扩军"%-b.food
	var cost="  关押−%d"%b.custody if b.custody else ""
	return "收入%d  %d将俸禄−%d  %d兵军饷−%d%s  净金%+d  |  %s"%[b.gross,b.count,b.salary,b.men,b.field,cost,b.net,tail]
