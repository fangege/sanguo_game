extends RefCounted
# Independent layer: no combat slot, commander, garrison or diplomatic action.
const Works=preload("res://game/strategy/construction.gd")
const NAMES=["战马","铁","木材","预备兵","粮食"]
const LOT=[100,500,500,500,1000]
const RATE=[3,3,2,5,2]
const EMPTY=[0,0,0,0,0]
const SEA=10000
const AP=60
var districts

class Network extends AStar2D:
	var weights={}
	func _compute_cost(u,v):return weights[u][v]
	func _estimate_cost(_a,_b):return 0.
	func link(u,v,w):
		if not has_point(u) or not has_point(v):return
		if not weights.has(u):weights[u]={}
		weights[u][v]=w
		connect_points(u,v,false)

var graph=Network.new()
var supply=preload("res://game/strategy/gate_supply.gd").new()
func build(s):
	if graph.get_point_count():return
	districts=s.land
	for p in s.graph.weights:graph.add_point(p,s.point(p))
	for p in s.river.water.get_point_ids():graph.add_point(p+SEA,s.point(p))
	for p in s.graph.weights:
		for q in s.graph.weights[p]:
			if s.edge(p,q) in s.crossings:continue
			graph.link(p,q,ceili(15*s.cost(p,q)))
	for p in s.river.water.get_point_ids():
		for q in s.river.water.get_point_connections(p):
			graph.link(SEA+p,SEA+q,maxi(1,ceili(s.point(p).distance_to(s.point(q))*5./s.STEP-.001)))
	# A shuttle has the same world coordinate as the channel, but no
	# connection to it. Only a port can transfer a cart onto a through ship.
	for w in s.piers:
		var shuttle=2*SEA+w
		graph.add_point(shuttle,s.point(w))
		for p in s.piers[w]:
			graph.link(p,shuttle,5)
			graph.link(shuttle,p,5)
	for p in s.river.ports:
		for q in s.river.berths[p]:
			graph.link(p,SEA+q,5)
			graph.link(SEA+q,p,5)

func open(s,c,side):
	return c!=null and c.side==side and not s.war.current(s,c)

func route(s,side,start,goal,actual=false,manual=false):
	build(s)
	if start in s.cities and not open(s,s.cities[start],side):return []
	if not graph.has_point(start) or not graph.has_point(goal) or start==goal:return []
	var disabled={}
	for p in s.cities:
		var c=s.cities[p]
		if not open(s,c,side):
			disabled[p]=true
			if not manual and c.side!=side:
				for x in districts.districts.get(p,[]):
					if x not in s.river.docks and x not in s.cities:disabled[x]=true
	for p in s.state.fords:
		if s.river.owner(s,p)!=side:disabled[p]=true
	for a in s.armies.values():
		if a.side==side or a.men<=0:continue
		if not actual and side==s.player and not s.sight.army(s,a):continue
		var node=army_node(s,a)
		if node>=0:disabled[node]=true
		if node>=SEA and node%SEA in s.piers:disabled[node+SEA]=true
	if goal in disabled:return []
	disabled.erase(start)
	for p in disabled:
		if graph.has_point(p):graph.set_point_disabled(p,true)
	var path=Array(graph.get_id_path(start,goal))
	for p in disabled:
		if graph.has_point(p):graph.set_point_disabled(p,false)
	if path:path.pop_front()
	return path

func assets(c):return c.material+[c.guard,c.grain]
func limits(s,c):return s.corps.depot(c)+[s.economy.limits(c).guard,Works.storage(c)]
func incoming(s,p,skip=-1):
	var v=EMPTY.duplicate()
	for t in s.state.convoys:
		if t.has("recipient") or t.id==skip or t.dest!=p or t.side!=s.cities[p].side:continue
		if t.get("auto_store",true):
			for i in 4:v[i]+=t.cargo[i]
		if t.cargo[4]:
			build(s)
			v[4]+=estimate(t.node,t.path,t.cargo,ap(t)).grain if t.path else remaining(t.cargo[4],1)
	return v

func room(s,c,skip=-1):
	var v=limits(s,c)
	var now=assets(c)
	var booked=incoming(s,c.p,skip)
	for i in 5:v[i]=maxi(0,v[i]-now[i]-booked[i])
	return v

func label(cargo):
	var names=[]
	for i in 5:
		if cargo[i]:names.append(NAMES[i]+str(cargo[i]))
	return "  ".join(names)

# Only freight that remains aboard across the turn boundary pays the grain loss.
const Eras=preload("res://game/strategy/eras.gd")
var calendar={}
var settling=false
func loss_rate(delta=0):
	if not calendar:return 5
	return 7 if Eras.season(Eras.month(calendar,delta-int(settling)))==2 else 5

func loss(grain,delta=0):
	return int((grain*loss_rate(delta)+99)/100)

func remaining(grain,days):
	for i in days:
		if grain==0:break
		grain-=loss(grain,i)
	return grain

func fee(cargo,boat,rebate=0.):
	var price=10
	for i in 5:price+=ceili(float(cargo[i])/LOT[i])*RATE[i]
	return ceili((ceili(price*.5) if boat else price)*(1.-rebate))

# Use the same movement budget in previews, actual turns and reroutes.
func leg(node,path,left=AP):
	var water=false
	var count=0
	for q in path:
		var n=graph.weights[node][q]
		if n>left and (count or left<AP):break
		if node>=SEA or q>=SEA:water=true
		left-=n
		node=q
		count+=1
	return [node,count,water]

func estimate(node,path,cargo,left=AP,rebate=0.):
	var loadout=cargo.duplicate()
	var cost=0
	var days=0
	var water=0
	var first=0
	while path:
		loadout[4]-=loss(loadout[4],days)
		var step=leg(node,path,left)
		left=AP
		if not step[1]:
			days+=1
			continue
		node=step[0]
		path=path.slice(step[1])
		days+=1
		water+=int(step[2])
		var amount=fee(loadout,step[2],rebate)
		if days==1:first=amount
		cost+=amount
	return {days=days,water=water,cost=cost,first=first,grain=loadout[4]}

func valid_cargo(v,whole=true):
	if not v is Array or v.size()!=5:return false
	for i in 5:
		if typeof(v[i])!=TYPE_INT or v[i]<0 or v[i]>10000000 or (whole and v[i]%LOT[i]):return false
	return v.max()>0

func issue(s,side,origin,dest,v,path,uid=-1):
	if s.event or s.state.ends:return "当前不能调运"
	if uid<0 and origin==dest:return "请选择其他据点"
	var c=s.cities.get(origin)
	var d=s.cities.get(dest)
	if not open(s,c,side) or (uid<0 and dest!=-1 and not open(s,d,side)):return "仅限未被围困的己方据点"
	if uid>=0:
		if dest<0 or supply_node(s,recipient(s,side,uid))!=dest:return "受粮队伍已移动或不可达"
		if not valid_cargo(v) or not v[4]:return "请至少装载 1,000 粮食"
		if v.slice(0,4).max():return "直接给军队发车只能装粮食"
	if dest!=-1 and dest!=origin and not path:return "没有安全通路，请检查沿途辖区及渡口"
	if not valid_cargo(v):return "请按批次装货"
	if uid<0 and not d and stationed(s,origin).size()>=s.economy.team_limit(c):return "运输驻位已满，可选目的地直接发车"
	var stock=assets(c)
	for i in 5:
		if v[i]>stock[i]:return c.title+NAMES[i]+"不足"
	var rebate=s.economy.court.rebate(s,side)
	if (estimate(origin,path,v,AP,rebate).first if path else fee(v,false,rebate))>s.economy.funds[side]:return "国库不足以支付首轮运费"
	return ""

# Shared by manual dispatch and AI gate resupply.
func manifest(s,c,n,k=-1):
	var stock=s.corps.sync(c)
	if k>=0:
		if k>=7 or stock[k]<n:return []
		var picked=s.corps.ZERO.duplicate()
		picked[k]=n
		return picked
	if c.side==s.player:return s.corps.portion(stock,n)
	# Send a mixed specialist detachment but leave a local defensive core.
	var experts=stock.duplicate()
	experts[0]=0
	var trained=s.corps.total(experts)
	var part=s.corps.portion(experts,mini(trained,maxi(n-stock[0],mini(n,ceili(trained*.6)))))
	part[0]=n-s.corps.total(part)
	return part

func dispatch(s,side,origin,dest,v,auto_store=true,uid=-1,k=-1):
	if uid>=0:dest=supply_node(s,recipient(s,side,uid))
	var path=route(s,side,origin,dest,false,uid>=0) if dest!=-1 else []
	var reason=issue(s,side,origin,dest,v,path,uid)
	if reason:
		if side==s.player:s.msg(reason)
		return -1
	var c=s.cities[origin]
	var troops=manifest(s,c,v[3],k)
	if not troops:return -1
	c.mix=s.corps.add(c.mix,troops,-1)
	var id=s.state.next_cart
	s.state.next_cart+=1
	for i in 3:c.material[i]-=v[i]
	c.guard-=v[3]
	c.grain-=v[4]
	s.corps.refresh(c)
	s.state.convoys.append({id=id,side=side,origin=origin,dest=dest,p=origin,node=origin,troops=troops,cargo=v.duplicate(),path=path,paid=0,age=0,auto_store=auto_store,status="驻城" if dest==-1 else "已装车",heading=0.,last_fee=0})
	if uid>=0:
		var t=s.state.convoys.back()
		t.recipient=uid
		t.status="运粮"
		if dest==origin and charge(s,t):deliver(s,t)
	s.revision+=1
	return id

# The recorded origin is the administrative return city for normal freight
# orders. The actual departure node and the cargo come only from the battle.
func repatriate(s,side,p,stock):
	build(s)
	var home=s.refuge(side,p)
	var node=p if graph.has_point(p) else SEA+p
	var t={id=s.state.next_cart,side=side,origin=home.p if home else s.cities.keys()[0],
		escort_from=node,dest=-1,p=p,node=node,troops=stock.duplicate(),
		cargo=[0,0,0,s.corps.total(stock),0],partial=true,auto_store=true,
		path=[],paid=0,age=0,status="等待接收",heading=0.,last_fee=0}
	s.state.next_cart+=1
	s.state.convoys.append(t)
	escort_plan(s,t)
	if t.dest>=0:t.origin=t.dest
	s.revision+=1
	return t

func escort_plan(s,t):
	t.dest=-1
	t.path=[]
	t.status="等待接收"
	var targets=[]
	for c in s.cities.values():
		if c.type!="city" or not open(s,c,t.side):continue
		var beds=room(s,c,t.id)[3]
		if beds<=0:continue
		if c.p==t.node:
			if exchange_stock(s,t,[0,0,0,mini(beds,t.cargo[3]),0],false):return
		else:targets.append(c.p)
	if not targets:return
	# A zero-cost terminal allows one shortest-path query across all open
	# cities. Remove all temporary edges before movement or serialization.
	var sink=3*SEA
	graph.add_point(sink,Vector2.ZERO)
	targets.sort()
	for p in targets:graph.link(p,sink,0)
	var path=route(s,t.side,t.node,sink,true,true)
	graph.remove_point(sink)
	for p in targets:
		if graph.weights.has(p):graph.weights[p].erase(sink)
	if not path:
		t.status="等待通路"
		return
	path.pop_back()
	t.dest=path.back()
	t.path=path
	t.status="押送中"

func find(s,id):
	for t in s.state.convoys:
		if t.id==id and t.side==s.player:return t
	return null

func at_origin(s,t):
	return t.node==t.origin and t.p==t.origin and open(s,s.cities.get(t.origin),t.side)

# Scuttle only the selected convoy. Cargo left the origin at dispatch.
func destroy(s,id):
	var t=find(s,id)
	if not t or s.event or s.state.ends or (not t.get("captured",false) and (at_origin(s,t) or parked(s,t))):return false
	s.state.convoys.erase(t)
	s.revision+=1
	s.bulletin(t.p,"运输","运输队 %03d 已销毁，损失 "%id+label(t.cargo)+"，已付 %d 金"%t.paid)
	return true

# Army IDs and map node IDs are independent. Never treat a lost army as a city order.
func recipient(s,side,uid):
	var a=s.armies.get(uid)
	return a if a and a.side==side and a.men>0 and a.names else null

func army_label(s,side,uid):
	var a=recipient(s,side,uid)
	return a.names[0]+"队" if a else "目标已撤编"

func supply_node(s,a):
	if not a:return -1
	var node=army_node(s,a)
	if node in s.cities and not open(s,s.cities[node],a.side):return -1
	return node

func food_order(s,id,uid):
	var t=find(s,id)
	if not t or s.event or s.state.ends or t.cargo[4]<=0:return false
	var node=supply_node(s,recipient(s,t.side,uid))
	if node<0:return false
	var path=route(s,t.side,t.node,node,false,true)
	if t.node!=node and not path:return false
	t.retry=false
	t.dest=node
	t.recipient=uid
	t.direct=true
	t.path=path
	t.progress=0
	t.status="运粮"
	if t.node==node and charge(s,t):deliver(s,t)
	s.revision+=1
	return true

func rest(s,t):
	t.erase("recipient")
	t.retry=false
	t.path=[]
	t.direct=false
	t.progress=0
	if t.node in s.cities and s.cities[t.node].side==t.side:
		park(s,t)
		if t.dest>=0:t.auto_store=false
	else:
		t.dest=-1
		t.status="待命"

# Forecast only cargo that can reach the current tile before the unit runs dry.
# Never add this forecast to actual grain or skip the normal starvation check.
func timely_supply(s,a):
	var burn=maxi(1,s.economy.ration(a,s))
	for t in s.state.convoys:
		if t.side!=a.side or t.get("recipient",-1)!=a.id:continue
		if t.dest!=supply_node(s,a) or (not t.path and t.node!=t.dest):continue
		var rebate=s.economy.court.rebate(s,a.side)
		var trip=estimate(t.node,t.path,t.cargo,ap(t),rebate)
		if not t.path:
			trip.grain=remaining(t.cargo[4],1)
			trip.cost=price(t,rebate)
		if trip.grain and trip.cost<=s.economy.funds[a.side] and (trip.days-1)*burn<a.grain:
			return true
	return false

func rest_after_supply(s,t):
	rest(s,t)
	if t.side!=s.player:
		t.auto_store=true
		t.field_return=true
		supply.recover(s,t)

func supply_army(s,t,a,limit=10000000):
	var amount=mini(limit,mini(t.cargo[4],s.grain_room(a)))
	if not amount:return 0
	a.grain+=amount
	t.cargo[4]-=amount
	t.partial=true
	if t.side!=s.player:
		s.strategy.count(s,"field_delivered")
		s.strategy.count(s,"field_grain",amount)
	return amount

func deliver(s,t,settled=false):
	var a=recipient(s,t.side,t.get("recipient",-1))
	if not a or not in_reach(s,t,supply_node(s,a)) or not t.charged or not t.cargo[4]:return false
	var amount=supply_army(s,t,a)
	var detail="卸空撤队"
	if t.cargo[4]:
		# Do not repeat this order every animation frame when the army is full.
		t.direct=false
		t.path=[]
		t.status="随军补给"
		detail="余粮随军"
	elif t.cargo.max()>0:
		rest_after_supply(s,t)
		detail="余货留车"
	else:s.state.convoys.erase(t)
	s.revision+=1
	if amount and t.side==s.player:
		var body="运输队 %03d 向%s队补给 %d 粮，现携粮 %d · %s"%[t.id,a.names[0],amount,a.grain,detail]
		s.arrival(t.p,body,a.id,-1,settled)
		s.msg(body)
	return true

# Only true map neighbours are in range. A ferry connection is not a land edge.
func in_reach(s,t,node):
	if node<0 or (t.node in s.cities and not open(s,s.cities[t.node],t.side)):return false
	if node==t.node:return true
	if t.node>=SEA or node>=SEA:
		return t.node>=SEA and t.node<2*SEA and node>=SEA and node<2*SEA and s.river.water.are_points_connected(t.p,node-SEA)
	return s.war.land_edge(s,t.p,node)

func local_supply(s,t):
	if t.has("recipient") or not t.cargo[4] or t.path or t.dest not in [-1,t.node]:return
	if t.node in s.cities and not open(s,s.cities[t.node],t.side):return
	var before=t.cargo[4]
	var units=[]
	for a in s.armies.values():
		if a.side!=t.side or a.men<=0 or not a.names or a.retreat:continue
		if not in_reach(s,t,supply_node(s,a)) or s.grain_room(a)<=0:continue
		var burn=maxi(1,s.economy.ration(a,s))
		units.append({unit=a,time=float(a.grain)/burn,burn=burn})
	units.sort_custom(func(a,b):return a.time<b.time if a.time!=b.time else a.unit.id<b.unit.id)
	# Prevent imminent starvation before filling a single depot or pack to capacity.
	for row in units:
		if not t.cargo[4] or row.time>1.:break
		supply_army(s,t,row.unit,2*row.burn-row.unit.grain)
	var towns=[]
	for c in s.cities.values():
		if not open(s,c,t.side) or not in_reach(s,t,c.p):continue
		var gap=Works.storage(c)-c.grain
		if gap>0:towns.append([0 if c.p==t.node else 1,c.grain,c.p,gap])
	towns.sort()
	for row in towns:
		var amount=mini(row[3],t.cargo[4])
		s.cities[row[2]].grain+=amount
		t.cargo[4]-=amount
		if not t.cargo[4]:break
	for row in units:
		if not t.cargo[4]:break
		supply_army(s,t,row.unit)
	if before==t.cargo[4]:return
	t.partial=true
	if t.side==s.player:s.bulletin(t.p,"运输","运输队 %03d 就近补粮 %d · 车余 %d"%[t.id,before-t.cargo[4],t.cargo[4]])
	if not t.cargo.max():s.state.convoys.erase(t)
	s.revision+=1

func track(s,t):
	var a=recipient(s,t.side,t.recipient)
	if not a or (t.side!=s.player and (a.retreat or a.get("returning",false) or s.stationed(a))):
		rest_after_supply(s,t)
		s.revision+=1
		if t.side==s.player:
			var body="运输队 %03d 的受粮部队已失效，货物留车待命"%t.id
			s.bulletin(t.p,"运输",body)
			s.msg(body)
		return false
	var node=supply_node(s,a)
	if node<0:
		t.status="等待会合"
		t.path=[]
		t.progress=0
		return false
	if node!=t.dest:
		t.dest=node
		t.progress=0
		t.path=[]
	return true

func redirect(s,id,dest):
	var t=find(s,id)
	if not t or s.event or s.state.ends or not open(s,s.cities.get(dest),s.player):return false
	var path=route(s,t.side,t.node,dest,false,true)
	if t.node!=dest and not path:return false
	t.erase("escort_from")
	t.erase("recipient")
	t.retry=false
	t.dest=dest
	t.direct=true
	t.progress=0
	t.path=path
	t.status="返程" if dest==t.origin else "改道"
	if dest==t.node:unload(s,t)
	s.revision+=1
	return true

func parked(s,t):
	return t.dest==-1 and t.p==t.node and t.p in s.cities and s.cities[t.p].side==t.side

func stationed(s,p,skip=-1):
	return s.state.convoys.filter(func(a):return a.p==p and a.id!=skip and parked(s,a))

func free_space(s,c):
	var v=limits(s,c)
	var stock=assets(c)
	for i in 5:v[i]=maxi(0,v[i]-stock[i])
	return v

func handling_limit(s,t,loading):
	var c=s.cities[t.p]
	var v=assets(c) if loading else free_space(s,c)
	for i in 5:
		if loading:v[i]=floori(float(mini(v[i],10000000-t.cargo[i]))/LOT[i])*LOT[i]
		else:v[i]=mini(v[i],t.cargo[i])
	return v

# Transfer a previously validated vector. Only the empty wagon is retired.
func exchange_stock(s,t,v,loading,arriving=false):
	var c=s.cities[t.p]
	var part=manifest(s,c,v[3]) if loading else s.corps.portion(t.troops,v[3])
	var direction=1 if loading else -1
	c.mix=s.corps.add(s.corps.sync(c),part,-direction)
	t.troops=s.corps.add(t.troops,part,direction)
	for i in 5:
		var n=-v[i] if loading else v[i]
		t.cargo[i]-=n
		if i<3:c.material[i]+=n
		elif i==3:c.guard+=n
		else:c.grain+=n
	s.corps.refresh(c)
	s.revision+=1
	if t.cargo.max()==0:
		s.state.convoys.erase(t)
		if not arriving and t.side==s.player:s.bulletin(c.p,"运输","运输队 %03d 已在%s卸空并撤销 · "%[t.id,c.title]+label(v))
		return true
	t.partial=true
	return false

func transfer(s,id,v,loading=false):
	var t=find(s,id)
	if not t or s.event or s.state.ends or not parked(s,t) or not open(s,s.cities[t.p],t.side):return false
	if not valid_cargo(v,loading):return false
	var cap=handling_limit(s,t,loading)
	for i in 5:
		if v[i]>cap[i]:return false
	t.erase("escort_from")
	t.retry=false
	t.status="驻城"
	exchange_stock(s,t,v.duplicate(),loading)
	return true

func park(s,t,retry=false):
	t.erase("recipient")
	t.path=[]
	t.direct=false
	t.progress=0
	t.retry=retry
	if t.dest!=-1 and stationed(s,t.p,t.id).size()>=s.economy.team_limit(s.cities[t.p]):
		t.dest=t.p
		t.status="等候驻位"
		return
	t.dest=-1
	t.status="待腾仓" if retry else "驻城"

func unload(s,t,arriving=false):
	if t.has("recipient") or t.node!=t.dest or t.p!=t.dest or not s.state.convoys.any(func(item):return is_same(item,t)):return false
	var c=s.cities.get(t.dest)
	if not open(s,c,t.side):return false
	var auto=t.get("auto_store",true)
	if auto:
		var v=handling_limit(s,t,false)
		if v.max()>0:
			if exchange_stock(s,t,v,false,arriving):return true
			if t.side==s.player:s.bulletin(t.p,"运输","%s入库 %s，车上剩余 %s"%[c.title,label(v),label(t.cargo)])
	park(s,t,auto)
	return false

# A field order releases any old city reservation. -1 is an explicit hold.
func hold(s,id):
	var t=find(s,id)
	if not t or s.event or s.state.ends:return false
	if t.node in s.cities and s.cities[t.node].side==t.side:
		if stationed(s,t.p,id).size()>=s.economy.team_limit(s.cities[t.p]):
			s.msg("运输驻位已满，请改道或等待")
			return false
		t.erase("escort_from")
		park(s,t)
		s.revision+=1
		return true
	t.erase("escort_from")
	t.erase("recipient")
	t.path=[]
	t.dest=-1
	t.direct=false
	t.progress=0
	t.status="待命"
	s.revision+=1
	return true

func order(s,id,p):
	var t=find(s,id)
	if not t or s.event or s.state.ends or p<0 or p>=s.cells.size():return false
	if p in s.cities:return redirect(s,id,p)
	build(s)
	var goal=p if graph.has_point(p) else SEA+p
	if not graph.has_point(goal):return false
	if t.node==goal:return hold(s,id)
	var path=route(s,t.side,t.node,goal,false,true)
	if not path:return false
	t.erase("escort_from")
	t.erase("recipient")
	t.retry=false
	t.dest=goal
	t.path=path
	t.direct=true
	t.progress=0
	t.status="行军"
	s.revision+=1
	return true

func ap(t):return t.get("left",AP)
func can_step(t):
	if not t.path or t.dest<0 or ap(t)<=0:return false
	return ap(t)==AP or graph.weights[t.node][t.path[0]]<=ap(t)

func marching(s):
	for t in s.state.convoys:
		if t.get("direct",false) and can_step(t) and t.status!="欠费停运":return true
	return false

func duration(t):
	return clampi(ceili(graph.weights[t.node][t.path[0]]*.5),3,14)

func price(t,rebate=0.,forecast=true):
	if t.get("charged",false):return 0
	var cargo=t.cargo
	if forecast and cargo[4]:
		cargo=cargo.duplicate()
		cargo[4]-=loss(cargo[4])
		if not cargo.max():return 0
	return fee(cargo,leg(t.node,t.path)[2] if t.path else t.node>=SEA,rebate)

func charge(s,t):
	if t.get("charged",false):return true
	var gold=price(t,s.economy.court.rebate(s,t.side),false)
	if s.economy.funds[t.side]<gold:
		t.status="欠费停运"
		t.last_fee=0
		return false
	t.last_fee=gold
	t.paid+=gold
	t.charged=true
	s.economy.funds[t.side]-=gold
	if t.side==s.player:s.state.freight_paid=s.state.get("freight_paid",0)+gold
	return true

func prepare_leg(s,t):
	if t.node in s.cities and s.war.current(s,s.cities[t.node]):
		t.status="被围"
		t.path=[]
		t.progress=0
		return
	if t.has("recipient") and not track(s,t):return
	if t.dest<0:return
	var d=s.cities.get(t.dest)
	if d and not open(s,d,t.side):
		t.status="终点失守" if d.side!=t.side else "终点被围"
		t.path=[]
		t.progress=0
		return
	if t.node==t.dest:return
	var path=route(s,t.side,t.node,t.dest,true,t.has("recipient") or t.get("field_return",false) or t.get("direct",false))
	if not path:
		t.status="道路受阻"
		t.progress=0
	if path!=t.path:t.progress=0
	t.path=path

func step(s,t,settled=false):
	var q=t.path.pop_front()
	var dir=s.point(q%SEA)-s.point(t.p)
	t.left=maxi(0,ap(t)-graph.weights[t.node][q])
	t.heading=atan2(dir.x,dir.y)
	t.node=q
	t.p=q%SEA
	t.progress=0
	t.status="押送中" if t.has("escort_from") else "返程" if t.dest==t.origin else "水运" if q>=SEA else "陆运"
	s.revision+=1
	if t.node!=t.dest:return
	if t.has("recipient"):
		if not deliver(s,t,settled):prepare_leg(s,t)
		return
	if t.dest in s.cities:
		var goods=label(t.cargo)
		var retired=unload(s,t,true)
		if t.side==s.player:
			var status="全部入库 · "+goods if retired else t.status+" · 车上 "+label(t.cargo)
			s.arrival(t.p,"运输队 %03d 抵达%s，%s"%[t.id,s.place_name(t.p),status],-1,t.id,settled)
	else:
		t.status="待命"
		t.direct=false
		t.dest=-1
		if t.side==s.player:s.arrival(t.p,"运输队 %03d 抵达%s，原地待命"%[t.id,s.place_name(t.p)],-1,t.id,settled)

# Play direct orders during the player's movement phase. The end-of-turn
# settlement uses only the unspent part of that same budget.
func tick(s):
	for t in s.state.convoys.duplicate():
		if not t.get("direct",false) or t.status=="欠费停运":continue
		if t.has("recipient"):
			var a=recipient(s,t.side,t.recipient)
			if not a or supply_node(s,a)!=t.dest:
				prepare_leg(s,t)
				if not t.has("recipient"):continue
			if t.node==supply_node(s,a):
				if charge(s,t):deliver(s,t)
				continue
		if not can_step(t):continue
		if not t.get("progress",0):
			prepare_leg(s,t)
			if not can_step(t) or not charge(s,t):continue
		t.progress=t.get("progress",0)+1
		if t.progress>=duration(t):step(s,t)

func army_node(s,a):
	if a.port<0:return a.p
	var p=s.nearest(a.pos)
	return p+SEA if p>=0 and s.river.water.has_point(p) and a.pos.distance_to(s.point(p))<s.STEP*.48 else -1

# Only a belligerent detachment with troops can seize an unescorted convoy.
func intercept(s):
	if not s.state.convoys:return
	var occupants={}
	for a in s.armies.values():
		if a.men<=0 or a.retreat:continue
		var node=army_node(s,a)
		if node<0:continue
		if not occupants.has(node):occupants[node]=[]
		occupants[node].append(a)
	for t in s.state.convoys.duplicate():
		var here=occupants.get(SEA+t.p if t.node>=SEA else t.node,[])
		if not here or here.any(func(a):return a.side==t.side):continue
		if t.node in s.cities and s.cities[t.node].side==t.side:continue
		for a in here:
			if a.men<MIN_CAPTURE or a.side==t.side or not s.peace.fighting(s,a.side,t.side):continue
			seize(s,t,a.side)
			break

func capture_city(s,c,old):
	for t in s.state.convoys.duplicate():
		if t.side==old and t.node==c.p and t.p==c.p:seize(s,t,c.side,c)

const MIN_CAPTURE=500
func seize(s,t,winner,local=null):
	# A capture changes ownership, never the position, cargo, troop manifest or remaining AP.
	var old=t.side
	var depot=local
	var best=INF
	if not depot:
		for c in s.cities.values():
			if c.side!=winner:continue
			var d=s.point(c.p).distance_squared_to(s.point(t.p))
			if not open(s,c,winner):d+=1e10
			if d<best:
				best=d
				depot=c
	for k in ["recipient","escort_from","returning_reserves","field_return"]:t.erase(k)
	t.origin=depot.p if depot else t.origin
	t.side=winner
	t.captured=true
	t.path=[]
	t.dest=-1
	t.status="缴获待命"
	t.direct=false
	t.progress=0
	t.retry=false
	t.auto_store=false
	t.partial=true
	t.last_fee=0
	t.paid=0
	t.charged=false
	s.revision+=1
	if winner!=s.player:
		s.strategy.count(s,"captured_convoys")
		t.auto_store=true
		t.field_return=true
		supply.recover(s,t)
	if old==s.player:
		s.state.last_convoy_loss=s.state.day
		var note="运输队 %03d 被%s截获 · 损失 "%[t.id,s.side_name(winner)]+label(t.cargo)
		s.bulletin(t.p,"运输",note)
		s.msg(note)
	elif winner==s.player:
		var note="缴获运输队 %03d · "%t.id+label(t.cargo)+" · 在运输总览改道或随军"
		s.arrival(t.p,note,-1,t.id,false,"运输")
		s.msg(note)

func advance(s):
	settling=s.closing_month
	intercept(s)
	for t in s.state.convoys.duplicate():
		var prev=t.status
		t.age+=1
		if t.cargo[4]:
			t.cargo[4]-=loss(t.cargo[4])
			t.partial=true
			if not t.cargo.max():
				s.state.convoys.erase(t)
				s.revision+=1
				continue
			if not t.cargo[4] and t.has("recipient"):rest_after_supply(s,t)
		if t.has("escort_from"):
			escort_plan(s,t)
			if t.path and charge(s,t):
				while can_step(t):step(s,t,true)
			t.left=AP
			t.charged=false
			t.progress=0
			continue
		prepare_leg(s,t)
		if t.side!=s.player and t.dest<0 and t.get("auto_store",true):
			if t.cargo[4] and charge(s,t):local_supply(s,t)
			if t not in s.state.convoys:continue
			supply.recover(s,t)
		if not t.has("recipient") and t.side!=s.player and t.dest>=0 and not t.path and (t.node!=t.dest or not open(s,s.cities.get(t.dest),t.side)):
			supply.recover(s,t)
		if charge(s,t):
			if t.has("recipient") and in_reach(s,t,t.dest) and t.node!=t.dest and not t.path:
				deliver(s,t,true)
			elif t.dest<0:
				if not parked(s,t):t.status="待命"
				elif not open(s,s.cities[t.p],t.side):t.status="被围"
				elif t.get("retry",false) and t.get("auto_store",true):
					t.dest=t.p
					if unload(s,t):continue
				else:t.status="驻城"
			elif t.node==t.dest:
				if t.has("recipient"):
					if deliver(s,t,true) and t not in s.state.convoys:continue
				elif unload(s,t):continue
			else:
				while can_step(t):
					step(s,t,true)
					if not t.path:break
			if t in s.state.convoys:
				if t.has("recipient") and t.node!=t.dest and in_reach(s,t,t.dest):deliver(s,t,true)
				else:local_supply(s,t)
		if t not in s.state.convoys:continue
		t.left=AP
		t.charged=false
		t.progress=0
		if t.side==s.player and t.status!=prev and t.dest!=t.node and t.status not in ["驻城","待腾仓","水运","陆运","返程","待命","随军补给"]:
			s.bulletin(t.p,"运输","运输 %03d · "%t.id+t.status+"，可在运输总览改道")
	var paid=s.state.get("freight_paid",0)
	s.state.erase("freight_paid")
	if paid or s.state.convoys:s.revision+=1
	settling=false
	return paid


func valid(s,data):
	if typeof(data.get("freight_paid",0))!=TYPE_INT or data.get("freight_paid",0)<0:return false
	if not data.has("supply_version"):return true
	if not data.get("convoys") is Array:return false
	if data.supply_version!=1 or typeof(data.get("next_cart"))!=TYPE_INT or data.next_cart<1:return false
	for c in data.cities.values():
		if typeof(c.get("grain"))!=TYPE_INT or c.grain<0:return false
		if not c.get("material") is Array or c.material.size()!=3:return false
		for n in c.material:
			if typeof(n)!=TYPE_INT or n<0:return false
	var ids={}
	for t in data.convoys:
		if not t is Dictionary or not t.has_all(["id","origin","dest","side","node","p","cargo","path","status","age","paid","last_fee","heading"]):return false
		if typeof(t.id)!=TYPE_INT or t.id<=0 or t.id>=data.next_cart or ids.has(t.id):return false
		ids[t.id]=true
		if not t.status is String or typeof(t.heading) not in [TYPE_INT,TYPE_FLOAT]:return false
		for value in [t.p,t.paid,t.age,t.last_fee]:
			if typeof(value)!=TYPE_INT or value<0:return false
		for flag in ["captured","partial","auto_store","retry","field_return"]:
			if typeof(t.get(flag,false))!=TYPE_BOOL:return false
		if t.side not in data.funds or t.origin not in data.cities or typeof(t.dest)!=TYPE_INT or not valid_cargo(t.cargo,not t.get("partial",false)):return false
		if t.has("troops") and (not s.corps.valid_mix(t.troops) or s.corps.total(t.troops)!=t.cargo[3]):return false
		build(s)
		if t.has("escort_from"):
			if typeof(t.escort_from)!=TYPE_INT or not graph.has_point(t.escort_from):return false
			if not t.has("troops") or t.cargo!=[0,0,0,t.cargo[3],0] or not t.get("auto_store",true) or t.get("direct",false):return false
			if t.dest!=-1 and t.dest not in data.cities:return false
		if typeof(t.node)!=TYPE_INT or not graph.has_point(t.node) or t.p!=t.node%SEA or not t.path is Array:return false
		if t.dest!=-1 and not graph.has_point(t.dest):return false
		if t.dest==-1 and t.path:return false
		if t.has("recipient") and (typeof(t.recipient)!=TYPE_INT or t.recipient<0 or t.dest<0 or t.cargo[4]<=0 or t.get("retry",false)):return false
		if typeof(ap(t))!=TYPE_INT or ap(t)<0 or ap(t)>AP:return false
		if typeof(t.get("progress",0))!=TYPE_INT or t.get("progress",0)<0 or t.get("progress",0)>14:return false
		if typeof(t.get("charged",false))!=TYPE_BOOL or typeof(t.get("direct",false))!=TYPE_BOOL:return false
		var p=t.node
		for q in t.path:
			if typeof(q)!=TYPE_INT:return false
			if not graph.weights.get(p,{}).has(q):
				# Accept only previously valid boarding edges when migrating.
				var bank=mini(p,q)
				var w=maxi(p,q)-SEA
				if bank not in s.river.opposite or bank not in s.piers.get(w,[]):return false
			p=q
		if t.path and p!=t.dest:return false
	return true


func replan_legacy(s):
	for t in s.state.get("convoys",[]):
		if not t.has("troops"):t.troops=[t.cargo[3],0,0,0,0,0,0]
		var prev=t.node
		for q in t.path:
			if not graph.weights.get(prev,{}).has(q):
				# An old shuttle stopped halfway must finish locally.
				if prev==t.node and prev>=SEA and q in s.piers.get(prev-SEA,[]):
					t.node=2*SEA+t.p
				t.path=[]
				t.progress=0
				prepare_leg(s,t)
				break
			prev=q
