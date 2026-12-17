extends RefCounted
const STAY=5
const LIMIT=5
const LORDS={"wei":"曹操","shu":"刘备","wu":"孙权"}
var visitors=JSON.parse_string(FileAccess.get_file_as_string("res://data/visitors.json"))

func lord(s,side):
	var year=s.eras.year_of(s.state)
	if year in s.eras.data.eras and side in s.eras.data.eras[year].forces:
		return s.eras.data.eras[year].forces[side].lord
	return LORDS.get(side,"")

func available(s,side):
	return s.state.get("offers",{}).get(side,{})

func init(s):
	if s.state.has("offers"):return
	s.state.offers={}
	s.state.recruited={}
	for side in s.cfg.starts:
		s.state.offers[side]={}
		s.state.recruited[side]=0
	var year=s.eras.year_of(s.state)
	if year!="legacy":
		# Keep the scenario roster authoritative. Unassigned guests supplement it.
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
	for n in s.state.ready:s.heroes[n].status="在野"
	refresh(s,true)

func valid(data,starts):
	if not data.has("offers"):return true
	if not data.offers is Dictionary or not data.get("recruited") is Dictionary:return false
	var seen={}
	for side in data.offers:
		var rows=data.offers[side]
		if side not in starts or not rows is Dictionary or rows.size()>LIMIT:return false
		for n in rows:
			if not n in data.ready or n in seen or typeof(rows[n])!=TYPE_INT or rows[n]<=data.day or rows[n]>data.day+STAY:return false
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
	var free=s.state.ready.duplicate()
	var sides=s.cfg.starts.keys()
	for side in sides:
		var rows=available(s,side)
		for n in rows.keys():
			if side in s.state.defeated or n not in free:rows.erase(n)
			elif rows[n]<=s.state.day:
				rows.erase(n)
				free.erase(n) # spend one turn travelling
			else:free.erase(n)
	for i in range(sides.size()-1,0,-1):
		var j=market_rng.randi_range(0,i)
		var tmp=sides[j]
		sides[j]=sides[i]
		sides[i]=tmp
	for side in sides:
		if side in s.state.defeated:continue
		var rows=available(s,side)
		if not opening and market_rng.randf()>=.4:continue
		for k in (2 if opening and s.eras.year_of(s.state)!="legacy" else 1):
			if not free or rows.size()>=LIMIT:break
			var n=free.pop_at(market_rng.randi_range(0,free.size()-1))
			rows[n]=s.state.day+STAY

func price(s,n):
	var u=s.heroes[n]
	var best=maxi(maxi(u.war,u.lead),maxi(u.wit,u.politics))
	var score=.65*best+.25*(u.war+u.lead+u.wit+u.politics+u.charm)/5.+.10*minf(100.,u.command/45.)+s.growth.passive(u)
	return 3000 if score>=91 else 2000 if score>=85 else 1200 if score>=78 else 800 if score>=71 else 400

func reason(s,c,n):
	if not c or c.side in s.state.defeated:return "没有可入驻城池"
	if s.war.current(s,c):return "围城期间无法入驻"
	if available(s,c.side).get(n,0)<=s.state.day or n not in s.state.ready or n in s.state.fallen:return "该武将已离开"
	if c.pool.size()>=s.economy.limits(c).staff:return "驻将已满，请换城"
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

func balance(s,side):
	var b={gross=0,salary=0,field=0,food=0,crop=0,men=0,mix=s.corps.ZERO.duplicate(),net=0,count=0}
	for c in s.cities.values():
		if c.side!=side:continue
		var l=s.economy.ledger(s,c)
		b.gross+=l.coin
		b.salary+=l.salary
		b.field+=l.field
		b.net+=l.gold
		b.crop+=l.crop
		b.food+=l.food
	for a in s.armies.values():
		if a.side!=side:continue
		b.men+=a.men
		b.mix=s.corps.add(b.mix,a.get("mix",s.corps.ZERO))
		if not s.stationed(a):b.food-=s.economy.ration(a,s)
	b.count=int(b.salary/s.economy.scale.salary)
	return b

func margin(s,side,b):
	var cash=s.economy.funds[side]
	var reserve=ceili(b.gross*.1)
	if cash>=b.gross*3 and s.armies.values().any(func(a):return a.side!=side and a.get("objective",-1) in s.cities and s.cities[a.objective].side==side):
		reserve=-mini(int(cash/12),180)
	return b.net-reserve

func plan(s,side):
	var e=s.economy
	var b=balance(s,side)
	var cash=e.funds[side]
	var towns=s.cities.values().filter(func(c):return c.side==side)
	if not towns:return 0
	if b.net<0 and cash<=-b.net*4:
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
		if a.side!=side or a.p not in s.cities or a.port>=0 or a.retreat:continue
		var c=s.cities[a.p]
		if c.side!=side or c.guard<=e.rules.ai.reserve:continue
		var add=mini(s.capacity(a.names)-a.men,mini(c.guard-int(e.rules.ai.reserve),int(room*1000/e.PAY.min())))
		if add<100:continue
		var mix=s.corps.plan(s,c,a,a.names,a.men+add)
		var delta=s.corps.total(mix)-a.men
		if delta<=0:continue
		var location=e.rate(s,a)
		var extra=e.wage(a.men+delta,mix,location)-e.wage(a.men,a.mix,location)
		var grain=e.upkeep(a.men+delta,mix,e.FOOD,location)-e.ration(a,s)
		if extra>room or grain>b.food+int(e.grain[side]/10):continue
		var fee=s.war.equipment(mix,a.mix)
		if fee>e.funds[side]:continue
		e.funds[side]-=fee
		c.mix=s.corps.add(s.corps.add(s.corps.sync(c),s.corps.sync(a)),mix,-1)
		c.guard-=delta
		a.mix=mix
		a.men+=delta
		room-=extra
		b.food-=grain
	if room<e.scale.salary or b.net<e.scale.salary:return maxi(0,room)
	# Avoid collecting every visitor when posts are already staffed.
	if not towns.any(func(t):return not t.gov) and (b.count>=towns.size()*(3 if cash>20*(b.salary+b.field) else 2)+2 or (b.count>=towns.size()+2 and s.state.day%3!=0)):return room
	var host=null
	var pick=""
	var score=-1.
	for c in towns:
		if c.pool.size()>=e.limits(c).staff or c.pool.size()>=4:continue
		for n in available(s,side):
			var fee=price(s,n)
			if cash-fee<maxi(400,b.salary+b.field) or reason(s,c,n):continue
			var u=s.heroes[n]
			var value=(200+u.politics if not c.gov else u.command/50.+u.lead*.3)-fee*.012-c.pool.size()*15
			if value>score:score=value;pick=n;host=c
	if host and hire(s,host,pick):room-=int(e.scale.salary)
	return maxi(0,room)

func preview(s,c,remove,add,men=0,previous=null,mix=[]):
	var e=s.economy
	var after=c.duplicate(true)
	for n in remove:after.pool.erase(n)
	for n in add:
		if n not in after.pool:after.pool.append(n)
	e.appoint(s,after)
	var change=e.ledger(s,after).coin-e.ledger(s,c).coin
	var location=e.rate(s,previous) if previous else (90 if e.modern else 60)
	var old=e.wage(previous.men,previous.mix,location) if previous else 0
	return balance(s,c.side).net+change-e.wage(men,mix,location)+old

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
	return "收入%d  %d将俸禄−%d  %d兵军饷−%d  净金%+d  |  %s"%[b.gross,b.count,b.salary,b.men,b.field,b.net,tail]
