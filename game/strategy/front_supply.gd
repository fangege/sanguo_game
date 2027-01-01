extends RefCounted

# Cache only map topology. Ownership, wars and moving columns are live.
const BORDER=7
const DANGER=4
const ORDERS=2
const ACTIVE=3
var distances={}

func limits32(s,x):
	var n=s.strategy.sizes.get(x,0)
	return [2,3] if n<=3 else [3,6] if n<=7 else [5,10] if n<=15 else [8,16] if n<=25 else [12,24]

func area(s,start):
	if distances.has(start):return distances[start]
	var depth={start:0}
	var queue=[start]
	var head=0
	while head<queue.size():
		var p=queue[head]
		head+=1
		if depth[p]>=BORDER:continue
		for q in s.graph.weights.get(p,{}):
			if depth.has(q):continue
			# A long sea connection is not a land border.
			if s.edge(p,q) in s.crossings and s.point(p).distance_to(s.point(q))>3.01*s.STEP:continue
			depth[q]=depth[p]+1
			queue.append(q)
	distances[start]=depth
	return depth

func classify(s):
	var ranks={}
	for c in s.cities.values():
		if c.type!="city" or c.side==s.player or c.side in s.state.defeated:continue
		var reach=area(s,c.p)
		for a in s.armies.values():
			if a.side==c.side or a.men<=0 or a.retreat or a.port>=0:continue
			if s.strategy.visible(s,c.side,a.p) and reach.get(a.p,99)<=DANGER and s.peace.fighting(s,c.side,a.side):
				ranks[c.p]=2
				break
		if c.p in ranks:continue
		for p in s.cities:
			if p in reach and s.cities[p].side!=c.side and s.peace.fighting(s,c.side,s.cities[p].side):
				ranks[c.p]=1
				break
	return ranks

# Ask the real defensive roster for an unrestricted loadout, without
# modifying either its live inventory or its displayed garrison.
func kit(s,count):
	return s.corps.cost(s.corps.portion([0,24,22,24,13,12,5],count))

func lot(need,space,unit):
	var amount=mini(space,ceili(float(maxi(0,need))/unit)*unit)
	return amount-amount%unit

func request(s,c,rank):
	var f=s.freight
	if c.type!="city" or not rank or c.side==s.player or not f.open(s,c,c.side):return {}
	var front=rank==2
	var now=f.assets(c)
	var booked=f.incoming(s,c.p)
	for i in 5:now[i]+=booked[i]
	var room=f.room(s,c)
	var cap=f.limits(s,c)
	var target=mini(5000 if front else 3500,floori(cap[3]*.9))
	var q=s.strategy.plan(s,c.side)
	var rally=c.p in q.get("bases",[])
	if q:
		target=mini(cap[3],maxi(ceili(cap[3]*(.95 if rally else .9 if front else .73)),s.strategy.pressure.get(c.p,0)))
	var want=f.EMPTY.duplicate()
	if now[3]<target*(1. if rally else .85 if front else .7):
		want[3]=lot(target-now[3],room[3],f.LOT[3])
	var men=now[3]+want[3]
	var cost=kit(s,men)
	for i in 3:
		if now[i]<cost[i]*.80:
			want[i]=lot(ceili(cost[i]*1.25)-now[i],room[i],f.LOT[i])
	var b=s.economy.raw_ledger(s,c)
	var other=b.mouths+b.posted_food
	var daily=other+ceili(men*s.economy.RESERVE_FOOD*.001)
	# Food covers residents, stationed troops and arriving reserves.
	var desired=f.supply.target_food(s,c,daily,rank)
	var floor_food=int(desired*.8)
	if now[4]<floor_food:
		want[4]=lot(desired-now[4],room[4],f.LOT[4])
	if not want.max():return {}
	var hungry=now[4]<daily*4
	var score=(70 if rally else 0)+(100 if front else 0)+(80 if hungry else 0)+(25 if want[3]>0 else 0)
	return {p=c.p,want=want,now=now,other=other,priority=score+float(want[3])/maxi(target,1)}

func available(s,c):
	var safe=s.freight.supply.surplus(s,c)
	if c.id==s.cfg.starts[c.side].capital:safe[0]=mini(safe[0],maxi(0,c.guard-2800))
	var keep=kit(s,c.guard)
	var stock=s.freight.assets(c)
	for i in 3:stock[i]=maxi(0,stock[i]-maxi(keep[i],[300,500,1000][i]))
	stock[3]=safe[0]
	stock[4]=safe[1]
	return stock

func cargo_for(s,r,stock):
	var f=s.freight
	var v=f.EMPTY.duplicate()
	for i in 5:
		var qty=mini(r.want[i],stock[i])
		v[i]=qty-qty%f.LOT[i]
	# If the city is starving, a delivery of equipment must not take
	# priority over food. Reduce reinforcements to a supportable size.
	while v[3] and r.now[4]+v[4]<4*(r.other+ceili((r.now[3]+v[3])*s.economy.RESERVE_FOOD*.001)):
		v[3]-=f.LOT[3]
	if not v[4] and r.now[4]<4*(r.other+ceili(r.now[3]*s.economy.RESERVE_FOOD*.001)):
		return f.EMPTY.duplicate()
	return v

func choose(s,d,r,cash,depots):
	var f=s.freight
	var best={}
	for p in depots:
		if p==d.p:continue
		var v=cargo_for(s,r,depots[p])
		if not v.max():continue
		var path=f.route(s,d.side,p,d.p)
		if not path:continue
		var rebate=s.economy.court.rebate(s,d.side)
		var trip=f.estimate(p,path,v,f.AP,rebate)
		var troops=v[3]
		while v[3] and r.now[4]+trip.grain<4*(r.other+ceili((r.now[3]+v[3])*s.economy.RESERVE_FOOD*.001)):
			v[3]-=f.LOT[3]
		if not v.max():continue
		if v[3]!=troops:trip=f.estimate(p,path,v,f.AP,rebate)
		if trip.cost>cash:continue
		var score=-float(trip.days)-trip.cost*.002
		for i in 5:
			if v[i]:score+=float(trip.grain if i==4 else v[i])/r.want[i]*[4,4,4,8,12][i]
		if not best or score>best.score:best={score=score,origin=p,cargo=v,cost=trip.cost}
	return best

# First call on transport slots, including inland towns outside the front.
func relieve(s,cash):
	var f=s.freight
	var targets={}
	for a in s.armies.values():
		if s.raid.active(s,a) and s.strategy.visible(s,a.raid_enemy,a.p):targets[a.raid]=true
	var needs=[]
	for c in s.cities.values():
		if c.type!="city" or c.side==s.player or c.side in s.state.defeated or not f.open(s,c,c.side):continue
		if not c.has("famine") and c.p not in targets:continue
		if f.incoming(s,c.p)[4]>0:continue
		var b=s.economy.raw_ledger(s,c)
		var burn=b.mouths+b.army
		if not c.has("famine") and c.grain>=burn*4:continue
		var food=lot(maxi(burn*5,f.supply.target_food(s,c,burn))-c.grain,f.room(s,c)[4],f.LOT[4])
		if food:needs.append({p=c.p,priority=c.get("famine",{}).get("days",0),want=[0,0,0,0,food],now=f.assets(c),other=burn})
	needs.sort_custom(func(a,b):return a.priority>b.priority if a.priority!=b.priority else a.p<b.p)
	for r in needs:
		var c=s.cities[r.p]
		var side=c.side
		var budget=cash[side]-f.supply.CASH_FLOOR
		if budget<=0 or s.economy.payroll(s,side).days:continue
		var limits=limits32(s,side)
		var active=s.state.convoys.filter(func(t):return t.side==side)
		if active.size()>=limits[1] or active.filter(func(t):return t.age==0).size()>=limits[0]:continue
		var sources={}
		for depot in s.cities.values():
			if depot.type!="city" or depot.p==c.p or not f.open(s,depot,side):continue
			if depot.has("famine") or depot.p in targets or f.supply.threatened(s,depot):continue
			var spare=f.supply.surplus(s,depot)[1]
			if spare>=f.LOT[4]:sources[depot.p]=[0,0,0,0,spare]
		var pick=choose(s,c,r,budget,sources)
		if pick and f.dispatch(s,side,pick.origin,c.p,pick.cargo)>0:
			cash[side]-=pick.cost
			s.strategy.count(s,"convoys")
			s.strategy.count(s,"relief_food",pick.cargo[4])
			s.strategy.count(s,"grain",pick.cargo[4])

func plan(s,ranks,cash):
	var f=s.freight
	var active={}
	var busy={}
	for t in s.state.convoys:
		if t.side==s.player:continue
		if t.has("recipient"):
			active[t.side]=active.get(t.side,0)+1
			continue
		if t.dest in s.cities and s.cities[t.dest].type=="city":
			busy[t.dest]=true
			active[t.side]=active.get(t.side,0)+1
		if t.dest<0 and t.get("retry",false):busy[t.p]=true
	var needs=[]
	for p in ranks:
		if p in busy or (s.state.has("plans32") and not s.strategy.plan(s,s.cities[p].side)):continue
		var r=request(s,s.cities[p],ranks[p])
		if r:needs.append(r)
	# Behind the front, replenish only low stocks to avoid shuttling grain back.
	for c in s.cities.values():
		if c.type!="city" or c.p in ranks or c.p in busy or c.side==s.player or c.side in s.state.defeated or not f.open(s,c,c.side):continue
		var b=s.economy.raw_ledger(s,c)
		var burn=b.mouths+b.army
		var goal=f.supply.target_food(s,c,burn)
		if c.grain>=goal*.6 or f.incoming(s,c.p)[4]:continue
		var food=lot(goal-c.grain,f.room(s,c)[4],f.LOT[4])
		if food:needs.append({p=c.p,priority=0,want=[0,0,0,0,food],now=f.assets(c),other=burn})
	needs.sort_custom(func(a,b):return a.priority>b.priority if a.priority!=b.priority else a.p<b.p)
	var sent={}
	for t in s.state.convoys:
		if t.age==0 and (t.has("recipient") or (t.dest in s.cities and s.cities[t.dest].type=="city")):sent[t.side]=sent.get(t.side,0)+1
	var depots={}
	for r in needs:
		var c=s.cities[r.p]
		var side=c.side
		var limits=limits32(s,side)
		if active.get(side,0)>=limits[1] or sent.get(side,0)>=limits[0]:continue
		if cash[side]<=f.supply.CASH_FLOOR or s.economy.payroll(s,side).days:continue
		if not depots.has(side):
			depots[side]={}
			for town in s.cities.values():
				if town.type!="city" or town.p in ranks or town.p in busy or not f.open(s,town,side):continue
				if f.supply.threatened(s,town):continue
				var stock=available(s,town)
				if stock.max():depots[side][town.p]=stock
		# A staging depot may forward delivered stock, but never borrow expected
		# shipments or strip another front of its assigned defensive core.
		var sources=depots[side].duplicate()
		if s.strategy.role(s,c) in ["急防","前线"]:
			for p in s.strategy.plan(s,side).get("bases",[]):
				var depot=s.cities[p]
				if p==c.p or p in busy or not f.open(s,depot,side) or f.supply.threatened(s,depot):continue
				var supply=available(s,depot)
				supply[3]=mini(supply[3],maxi(0,depot.guard-ceili(f.limits(s,depot)[3]*.75)))
				if supply.max():sources[p]=supply
		var choice=choose(s,c,r,cash[side]-f.supply.CASH_FLOOR,sources)
		if not choice:continue
		if f.dispatch(s,side,choice.origin,c.p,choice.cargo)>0:
			s.strategy.count(s,"convoys")
			s.strategy.count(s,"grain",choice.cargo[4])
			s.strategy.count(s,"men",choice.cargo[3])
			if choice.origin in ranks:s.strategy.count(s,"relay")
			busy[choice.origin]=true
			busy[c.p]=true
			depots[side].erase(c.p)
			depots[side].erase(choice.origin)
			cash[side]-=choice.cost
			sent[side]=sent.get(side,0)+1
			active[side]=active.get(side,0)+1
