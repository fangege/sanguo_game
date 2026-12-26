extends RefCounted
# Independent layer: no combat slot, commander, garrison or diplomatic action.
const Works=preload("res://game/strategy/construction.gd")
const NAMES=["战马","铁","木材","预备兵","粮食"]
const LOT=[100,500,500,500,1000]
const RATE=[3,3,2,5,2]
const EMPTY=[0,0,0,0,0]
const SEA=10000
const AP=60
var districts=preload("res://game/ui/territories.gd").new()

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
func build(s):
	if graph.get_point_count():return
	districts.build(s)
	for p in s.graph.weights:graph.add_point(p,s.point(p))
	for p in s.river.water.get_point_ids():graph.add_point(p+SEA,s.point(p))
	for p in s.graph.weights:
		for q in s.graph.weights[p]:
			if s.edge(p,q) in s.crossings:continue
			graph.link(p,q,ceili(15*s.cost(p,q)))
	for p in s.river.water.get_point_ids():
		for q in s.river.water.get_point_connections(p):
			graph.link(SEA+p,SEA+q,maxi(1,ceili(s.point(p).distance_to(s.point(q))*5./s.STEP-.001)))
	for p in s.river.berths:
		for q in s.river.berths[p]:
			graph.link(p,SEA+q,5)
			graph.link(SEA+q,p,5)

func open(s,c,side):
	return c!=null and c.side==side and not s.war.current(s,c)

func route(s,side,start,goal,actual=false):
	build(s)
	if not graph.has_point(start) or not graph.has_point(goal) or start==goal:return []
	var disabled={}
	for p in s.cities:
		var c=s.cities[p]
		if not open(s,c,side):
			disabled[p]=true
			if c.side!=side:
				for x in districts.districts.get(p,[]):
					if x not in s.river.docks:disabled[x]=true
	for p in s.state.fords:
		if s.river.owner(s,p)!=side:disabled[p]=true
	for a in s.armies.values():
		if a.side==side or a.men<=0:continue
		if not actual and not s.sight.army(s,a):continue
		disabled[a.p+(SEA if a.port>=0 else 0)]=true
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
		if t.id==skip or t.dest!=p or t.side!=s.cities[p].side:continue
		for i in 5:v[i]+=t.cargo[i]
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

func fee(cargo,boat):
	var price=10
	for i in 5:price+=int(cargo[i]/LOT[i])*RATE[i]
	return ceili(price*.5) if boat else price

# Use the same movement budget in previews, actual turns and reroutes.
func leg(node,path):
	var left=AP
	var water=false
	var count=0
	for q in path:
		var n=graph.weights[node][q]
		if n>left and count:break
		if node>=SEA or q>=SEA:water=true
		left-=n
		node=q
		count+=1
	return [node,count,water]

func estimate(node,path,cargo):
	var cost=0
	var days=0
	var water=0
	var first=0
	while path:
		var step=leg(node,path)
		node=step[0]
		path=path.slice(step[1])
		days+=1
		water+=int(step[2])
		var amount=fee(cargo,step[2])
		if days==1:first=amount
		cost+=amount
	return {days=days,water=water,cost=cost,first=first}

func valid_cargo(v):
	if not v is Array or v.size()!=5:return false
	for i in 5:
		if typeof(v[i])!=TYPE_INT or v[i]<0 or v[i]>10000000 or v[i]%LOT[i]:return false
	return v.max()>0

func issue(s,side,origin,dest,v,path):
	if s.event or s.state.ends:return "当前不能调运"
	if origin==dest:return "请选择其他据点"
	var c=s.cities.get(origin)
	var d=s.cities.get(dest)
	if not open(s,c,side) or not open(s,d,side):return "仅限未被围困的己方据点"
	if not path:return "没有安全通路，请检查沿途辖区及渡口"
	if not valid_cargo(v):return "请按批次装货"
	var space=room(s,d)
	var stock=assets(c)
	for i in 5:
		if v[i]>stock[i]:return c.title+NAMES[i]+"不足"
		if v[i]>space[i]:return d.title+NAMES[i]+"空位不足（已计在途）"
	if estimate(origin,path,v).first>s.economy.funds[side]:return "国库不足以支付首轮运费"
	return ""

# The AI can use this same validated entry point in a later release.
func dispatch(s,side,origin,dest,v):
	var path=route(s,side,origin,dest)
	var reason=issue(s,side,origin,dest,v,path)
	if reason:
		if side==s.player:s.msg(reason)
		return -1
	var c=s.cities[origin]
	var id=s.state.next_cart
	s.state.next_cart+=1
	for i in 3:c.material[i]-=v[i]
	c.guard-=v[3]
	c.grain-=v[4]
	s.corps.refresh(c)
	s.state.convoys.append({id=id,side=side,origin=origin,dest=dest,p=origin,node=origin,cargo=v.duplicate(),path=path,paid=0,age=0,status="已装车",heading=0.,last_fee=0})
	s.revision+=1
	return id

func find(s,id):
	for t in s.state.convoys:
		if t.id==id and t.side==s.player:return t
	return null

func at_origin(s,t):
	return t.node==t.origin and t.p==t.origin and open(s,s.cities.get(t.origin),t.side)

# Scuttle only the selected convoy. Cargo left the origin at dispatch.
func destroy(s,id):
	var t=find(s,id)
	if not t or s.event or s.state.ends or at_origin(s,t):return false
	s.state.convoys.erase(t)
	s.revision+=1
	s.bulletin(t.p,"运输","运输队 %03d 已销毁，损失 "%id+label(t.cargo)+"，已付 %d 金"%t.paid)
	return true

func redirect(s,id,dest):
	var t=find(s,id)
	if not t or s.event or s.state.ends or not open(s,s.cities.get(dest),s.player):return false
	var path=route(s,t.side,t.node,dest)
	if t.node!=dest and not path:return false
	var space=room(s,s.cities[dest],id)
	for i in 5:
		if t.cargo[i]>space[i]:return false
	t.dest=dest
	t.path=path
	t.status="返程" if dest==t.origin else "改道"
	if dest==t.node:unload(s,t)
	s.revision+=1
	return true

func unload(s,t):
	# A route order, a stale reference or a boat at a berth cannot credit a city.
	if t.node!=t.dest or t.p!=t.dest or not s.state.convoys.any(func(item):return is_same(item,t)):return false
	var c=s.cities.get(t.dest)
	if not open(s,c,t.side):return false
	var available=assets(c)
	var cap=limits(s,c)
	for i in 5:
		if t.cargo[i] and available[i]+t.cargo[i]>cap[i]:
			t.status="待腾仓"
			return false
	for i in 3:c.material[i]+=t.cargo[i]
	c.guard+=t.cargo[3]
	c.grain+=t.cargo[4]
	s.corps.refresh(c)
	s.state.convoys.erase(t)
	if t.side==s.player:
		var action="返回" if t.dest==t.origin else "抵达"
		s.bulletin(c.p,"抵达","运输队 %03d %s%s，已入库 · "%[t.id,action,c.title]+label(t.cargo))
	return true

func advance(s):
	if not s.state.convoys:return 0
	var paid=0
	for t in s.state.convoys.duplicate():
		var d=s.cities[t.dest]
		var path=route(s,t.side,t.node,t.dest,true)
		var prev=t.status
		var step=leg(t.node,path)
		var price=fee(t.cargo,step[2] if path else t.node>=SEA)
		t.last_fee=0
		t.age+=1
		t.path=path
		if s.economy.funds[t.side]<price:t.status="欠费停运"
		else:
			t.last_fee=price
			t.paid+=price
			if t.side==s.player:paid+=price
			s.economy.funds[t.side]-=price
			if not open(s,d,t.side):t.status="终点失守" if d.side!=t.side else "终点被围"
			elif not path and t.node!=t.dest:t.status="道路受阻"
			else:
				if path:
					var last=t.node if step[1]==1 else path[step[1]-2]
					t.node=step[0]
					t.p=t.node%SEA
					var dir=s.point(t.p)-s.point(last%SEA)
					t.heading=atan2(dir.x,dir.y)
					t.path=path.slice(step[1])
				t.status="返程" if t.dest==t.origin else "水运" if t.node>=SEA else "陆运"
				if t.node==t.dest:unload(s,t)
		if t.side==s.player and t.status!=prev and t.status not in ["水运","陆运","返程"]:
			s.bulletin(t.p,"运输","运输 %03d · "%t.id+t.status+"，可在运输总览改道")
	s.revision+=1
	return paid

func valid(s,data):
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
		if t.side not in data.funds or t.origin not in data.cities or t.dest not in data.cities or not valid_cargo(t.cargo):return false
		build(s)
		if typeof(t.node)!=TYPE_INT or not graph.has_point(t.node) or t.p!=t.node%SEA or not t.path is Array:return false
		var p=t.node
		for q in t.path:
			if typeof(q)!=TYPE_INT or not graph.weights.get(p,{}).has(q):return false
			p=q
		if t.path and p!=t.dest:return false
	return true

