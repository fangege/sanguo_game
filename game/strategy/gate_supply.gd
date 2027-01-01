extends RefCounted

# AI only sets orders. All stock changes, movement, costs and capture go
# through the same freight code as a manually dispatched convoy.
const LOW_DAYS=20
const TARGET_DAYS=50
const LOW_MEN=2000
const TARGET_MEN=3500
const FRONT_MEN=5000
const CASH_FLOOR=200
var frontlines=preload("res://game/strategy/front_supply.gd").new()

func threatened(s,c):
	for a in s.armies.values():
		if not s.strategy.visible(s,c.side,a.p) or a.side==c.side or a.men<=0 or a.retreat or a.port>=0:continue
		if not s.peace.fighting(s,c.side,a.side):continue
		if s.point(c.p).distance_to(s.point(a.p))<=3.01*s.STEP:return true
	return false

func burn(s,men,posted):
	return ceili(men*s.economy.RESERVE_FOOD*.001)+posted

func request(s,c):
	if c.type!="gate" or c.side==s.player or c.side in s.state.defeated or not s.freight.open(s,c,c.side):return {}
	var arriving=s.freight.incoming(s,c.p)
	var men=c.guard+arriving[3]
	var grain=c.grain+arriving[4]
	var front=threatened(s,c)
	var goal=FRONT_MEN if front else TARGET_MEN if men<LOW_MEN else men
	var posted=s.economy.raw_ledger(s,c).posted_food
	var daily=burn(s,maxi(men,goal),posted)
	if goal<=men and grain>=daily*LOW_DAYS:return {}
	var space=s.freight.room(s,c)
	var troops=mini(space[3],maxi(0,goal-men)+s.freight.LOT[3]-1)
	troops-=troops%s.freight.LOT[3]
	var need=burn(s,men+troops,posted)
	var food=mini(space[4],maxi(0,need*TARGET_DAYS-grain)+s.freight.LOT[4]-1) if grain<need*LOW_DAYS else 0
	food-=food%s.freight.LOT[4]
	if not troops and not food:return {}
	var days=float(grain)/maxi(need,1)
	return {p=c.p,troops=troops,food=food,grain=grain,men=men,posted=posted,
		priority=(200 if front else 0)+(100 if days<5 else 0)+maxf(0,LOW_DAYS-days)}

# Days of actual local demand. Troops retain ownership of their baggage.
func target_food(s,c,daily,rank=0):
	var q=s.strategy.plan(s,c.side)
	var job=s.strategy.role(s,c)
	var days=3 if job=="发展" and q else 4
	if rank or job=="前线":days=5
	if job=="都城" or c.id==s.cfg.starts[c.side].capital:days=6
	if rank==2 or job=="急防":days=8
	var target=daily*days
	if c.p in q.get("bases",[]):target=maxi(target,daily*5+q.get("quota",0))
	return mini(s.Works.storage(c),target)

func surplus(s,c):
	var b=s.economy.raw_ledger(s,c)
	var keep_food=target_food(s,c,b.mouths+b.army,s.strategy.ranks.get(c.p,0))
	var keep_men=s.strategy.keep(s,c) if s.strategy.plan(s,c.side) else maxi(LOW_MEN,ceili(c.guard*.4))
	return [maxi(0,c.guard-keep_men),maxi(0,c.grain-keep_food)]

func choose(s,d,r,cash,ranks={}):
	var f=s.freight
	var best={}
	for c in s.cities.values():
		if c.type!="city" or c.p in ranks or not f.open(s,c,d.side) or threatened(s,c):continue
		var stock=surplus(s,c)
		var food=mini(r.food,stock[1])
		food-=food%f.LOT[4]
		var troops=mini(r.troops,stock[0])
		troops-=troops%f.LOT[3]
		if not troops and not food:continue
		var path=f.route(s,c.side,c.p,d.p)
		if not path:continue
		var cargo=[0,0,0,troops,food]
		var trip=f.estimate(c.p,path,cargo,f.AP,s.economy.court.rebate(s,c.side))
		while troops>0 and r.grain+trip.grain<LOW_DAYS*burn(s,r.men+troops,r.posted):
			troops-=f.LOT[3]
		if not troops and not trip.grain:continue
		if troops!=cargo[3]:
			cargo[3]=troops
			trip=f.estimate(c.p,path,cargo,f.AP,s.economy.court.rebate(s,c.side))
		if trip.cost>cash:continue
		var coverage=float(troops)/maxi(1,r.troops)+float(trip.grain)/maxi(1,r.food)
		var score=coverage*10.-trip.days-trip.cost*.001
		if not best or score>best.score:best={score=score,origin=c.p,cargo=cargo,cost=trip.cost}
	return best

# One pass for every kind of expedition, including autonomous raids and sieges.
# Budget for loss en route and keep excess on the convoy after topping up.
func field_supply(s,cash):
	var f=s.freight
	var busy={}
	var sent={}
	var active={}
	for t in s.state.convoys:
		active[t.side]=active.get(t.side,0)+1
		if not t.age:sent[t.side]=sent.get(t.side,0)+1
		if t.has("recipient"):busy[t.recipient]=true
	var queue=[]
	for a in s.armies.values():
		var x=a.side
		if x==s.player or x not in cash or x in s.state.defeated or a.id in busy:continue
		if not a.men or a.retreat or a.get("returning",false) or s.stationed(a):continue
		var gap=s.grain_room(a)
		if gap<=0:continue
		var burn=maxi(1,s.economy.ration(a,s))
		queue.append({unit=a,gap=gap,burn=burn,priority=float(a.grain)/burn-(.5 if a.has("block") else 0.)})
	queue.sort_custom(func(a,b):return a.priority<b.priority if a.priority!=b.priority else a.unit.id<b.unit.id)
	for row in queue:
		var a=row.unit
		var x=a.side
		var limits=frontlines.limits32(s,x)
		if sent.get(x,0)>=limits[0] or active.get(x,0)>=limits[1]:continue
		if cash[x]<=CASH_FLOOR or s.economy.payroll(s,x).days:continue
		var node=f.supply_node(s,a)
		if node<0:continue
		var best={}
		var lot=f.LOT[4]
		for c in s.strategy.cities(s,x):
			if not f.open(s,c,x) or threatened(s,c):continue
			var spare=surplus(s,c)[1]
			if spare<lot:continue
			var path=f.route(s,x,c.p,node,false,true)
			if not path and node!=c.p:continue
			var days=f.estimate(c.p,path,[0,0,0,0,lot]).days
			# The first delivery can precede the next meal, even for an empty unit.
			if days>maxi(1,ceili(float(a.grain)/row.burn)):continue
			if best and days>=best.days:continue
			var gap=row.gap+mini(a.grain,maxi(0,days-1)*row.burn)
			var needed=gap
			for i in days:needed=ceili(needed*100./(100-f.loss_rate(days-i-1)))
			var n=mini(int(spare/lot),maxi(1,ceili(float(needed)/lot)))*lot
			var cargo=[0,0,0,0,n]
			var rebate=s.economy.court.rebate(s,x)
			var cost=f.estimate(c.p,path,cargo,f.AP,rebate).cost if days else f.fee(cargo,false,rebate)
			if cost>cash[x]-CASH_FLOOR:continue
			best={origin=c.p,cargo=cargo,cost=cost,days=days}
		if not best or a.grain>maxi(3,best.days+1)*row.burn:continue
		if f.dispatch(s,x,best.origin,node,best.cargo,true,a.id)>0:
			cash[x]-=best.cost
			sent[x]=sent.get(x,0)+1
			active[x]=active.get(x,0)+1
			s.strategy.count(s,"field_food")

func plan(s):
	if not s.economy.modern or not s.economy.rules.ai.active or s.state.ends or s.event:return
	if s.state.get("supply_day",-1)==s.state.day:return
	s.state.supply_day=s.state.day
	var cash=s.economy.funds.duplicate()
	for t in s.state.convoys:
		if t.side==s.player:continue
		var rest=s.freight.estimate(t.node,t.path,t.cargo,s.freight.ap(t),s.economy.court.rebate(s,t.side)).cost if t.path else s.freight.price(t,s.economy.court.rebate(s,t.side))
		cash[t.side]-=rest
	var ranks=frontlines.classify(s)
	for c in s.cities.values():
		if c.type=="city" and c.side!=s.player and c.p in s.strategy.plan(s,c.side).get("bases",[]):
			ranks[c.p]=maxi(1,ranks.get(c.p,0))
	frontlines.relieve(s,cash)
	field_supply(s,cash)
	var needs=[]
	for c in s.cities.values():
		var r=request(s,c)
		if r:needs.append(r)
	needs.sort_custom(func(a,b):return a.priority>b.priority if a.priority!=b.priority else a.p<b.p)
	for r in needs:
		var c=s.cities[r.p]
		if cash[c.side]<=CASH_FLOOR or s.economy.payroll(s,c.side).days:continue
		var choice=choose(s,c,r,cash[c.side]-CASH_FLOOR,ranks)
		if not choice:continue
		if s.freight.dispatch(s,c.side,choice.origin,c.p,choice.cargo)>0:
			cash[c.side]-=choice.cost
	for x in s.state.get("plans32",{}):
		for p in s.strategy.plan(s,x).bases:
			if s.cities[p].side==x:ranks[p]=maxi(1,ranks.get(p,0))
	frontlines.plan(s,ranks,cash)

# Divert stranded AI cargo to an open home town. Never teleport cargo.
func recover(s,t):
	var f=s.freight
	var best={}
	for c in s.cities.values():
		if c.type!="city" or not f.open(s,c,t.side):continue
		var path=f.route(s,t.side,t.node,c.p,true,t.get("field_return",false))
		if not path and t.node!=c.p:continue
		var room=f.room(s,c,t.id)
		var fits=true
		for i in 5:
			if room[i]<t.cargo[i]:fits=false
		var score=f.estimate(t.node,path,t.cargo).days+(0 if fits else 100)
		if not best or score<best.score:best={p=c.p,path=path,score=score}
	if not best:return
	t.dest=best.p
	t.path=best.path
	t.progress=0
	t.status="返程"
	t.retry=false
