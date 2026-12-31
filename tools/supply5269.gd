extends SceneTree
var checks=0
var failed=0
var s
var f
var ai
var gate
var base

func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)

func _initialize():go.call_deferred()

func setup():
	s.reset("wei","228")
	gate=s.cities[s.by_id.jm]
	for c in s.cities.values():
		if c.title=="成都":base=c
		if c.side==gate.side and c.type=="city":
			c.guard=1500
			c.grain=3000
			s.corps.refresh(c)
	base.guard=7000
	base.grain=22000
	s.corps.refresh(base)
	gate.guard=1000
	gate.grain=1000
	s.corps.refresh(gate)
	s.economy.funds[gate.side]=50000

# Keep each potential donor at its actual retention threshold.
func retain_only():
	for c in s.cities.values():
		if c.type!="city" or c.side!=gate.side:continue
		var b=s.economy.raw_ledger(s,c)
		c.grain=ai.target_food(s,c,b.army+b.mouths)
		check(ai.surplus(s,c)[1]==0,"no spare below target")

func convoy():
	for t in s.state.convoys:
		if t.side==gate.side and t.dest==gate.p:return t
	return null

func go():
	s=load("res://game/strategy/campaign.gd").new()
	f=s.freight
	ai=f.supply
	setup()
	var side=gate.side
	var own=s.cities.values().filter(func(c):return c.type=="gate" and c.side==s.player).front()
	own.guard=0
	own.grain=0
	check(not ai.request(s,own),"never dispatch for player")
	gate.guard=2000
	gate.grain=2000
	check(not ai.request(s,gate),"exactly 20 turns, 2000 troops")
	gate.grain=1999
	var r=ai.request(s,gate)
	check(r and r.food==4000 and r.troops==0,"food rounds up to lot")
	gate.guard=1999
	gate.grain=12000
	r=ai.request(s,gate)
	check(r and r.troops==2000 and r.food==0,"round soldiers up to 500")
	gate.guard=7000
	gate.grain=40000
	check(not ai.request(s,gate),"full")
	setup()
	var starting=f.assets(base)
	var initial=f.assets(gate)
	var treasury=s.economy.funds[side]
	ai.plan(s)
	var t=convoy()
	check(t!=null,"AI order")
	if not t:
		quit(1)
		return
	check(t.cargo==[0,0,0,2500,8000],"combined lot, food for added troops")
	check(t.origin==base.p and base.guard==4500 and base.grain==14000,"stock removed once")
	check(not f.find(s,t.id) and not f.destroy(s,t.id) and not f.hold(s,t.id),"no player control")
	check(not ai.request(s,gate),"incoming counted")
	var serial=s.state.next_cart
	ai.plan(s)
	check(s.state.next_cart==serial,"idempotent")
	s.state.day+=1
	s.recruits.refresh(s)
	ai.plan(s)
	check(s.state.next_cart==serial,"avoid duplicate next turn")
	var trip=f.estimate(t.node,t.path,t.cargo)
	print("MIXED ",base.title," -> ",gate.title," ",t.cargo," ETA ",trip.days," cost ",trip.cost)
	check(trip.days>1,"real travel")
	f.advance(s)
	check(t.p!=base.p and gate.grain==1000 and gate.guard==1000,"cargo still en route")
	check(t.paid==trip.first and treasury-s.economy.funds[side]==trip.first,"first payment")
	var path="user://supply5269.sav"
	var snap=t.duplicate(true)
	check(s.save_game(path) and s.load_game(path),"save/load")
	gate=s.cities[gate.p]
	base=s.cities[base.p]
	t=convoy()
	check(t==snap and not ai.request(s,gate),"preserve cargo and reservation")
	for i in trip.days-1:f.advance(s)
	check(not convoy() and gate.guard==3500 and gate.grain==9000,"unload")
	check(t.paid==trip.cost and treasury-s.economy.funds[side]==trip.cost,"full cost")
	check(starting[3]+initial[3]==base.guard+gate.guard and starting[4]+initial[4]==base.grain+gate.grain,"conservation")
	check(not s.arrivals(),"no player arrival alert")
	setup()
	base.guard=2000
	retain_only()
	ai.plan(s)
	check(not convoy(),"protected rear")
	setup()
	s.economy.funds[side]=201
	ai.plan(s)
	check(not convoy(),"budget protection")
	setup()
	retain_only()
	ai.plan(s)
	check(not convoy(),"no soldiers into starvation")
	setup()
	base.guard=2000
	ai.plan(s)
	t=convoy()
	check(t and t.cargo[3]==0 and t.cargo[4]>0,"grain first")
	setup()
	var enemy=s.armies[s.my_units()[0].id]
	enemy.p=s.links[gate.p][0]
	enemy.pos=s.point(enemy.p)
	gate.guard=2700
	gate.grain=16000
	check(not ai.request(s,gate),"neutral proximity")
	s.peace.engage(s,side,s.player)
	r=ai.request(s,gate)
	check(r and r.troops==2500 and r.priority>=200,"wartime 5000 rounded")
	gate.guard=1000
	gate.grain=1000
	ai.plan(s)
	t=convoy()
	check(t and t.cargo==[0,0,0,4000,12000],"wartime actual order")
	if t:print("FRONT ",t.cargo)
	setup()
	enemy=s.my_units()[0]
	enemy.p=s.links[gate.p].filter(func(q):return s.war.land_edge(s,q,gate.p) and q not in s.cities)[0]
	enemy.pos=s.point(enemy.p)
	enemy.block=gate.p
	gate.besieger=enemy.id
	ai.plan(s)
	check(not convoy(),"no siege teleport")
	setup()
	ai.plan(s)
	t=convoy()
	gate.side=s.player
	f.advance(s)
	check(not s.state.convoys and base.guard==7000 and base.grain==22000 and gate.grain==1000,"return when destination falls")
	setup()
	ai.plan(s)
	t=convoy()
	f.advance(s)
	enemy=s.my_units()[0]
	enemy.p=s.links[gate.p].filter(func(q):return s.war.land_edge(s,q,gate.p) and q not in s.cities)[0]
	enemy.pos=s.point(enemy.p)
	enemy.block=gate.p
	gate.besieger=enemy.id
	f.advance(s)
	check(gate.guard==1000 and gate.grain==1000 and (not s.state.convoys or t.dest!=gate.p),"reroute around siege")
	setup()
	ai.plan(s)
	t=convoy()
	var p=-1
	for q in t.path:
		if q<f.SEA and q not in s.cities:
			p=q
			break
	check(p>=0,"interceptable road")
	if p>=0:
		while t.node!=p:f.step(s,t)
		enemy=s.my_units()[0]
		enemy.p=p
		enemy.pos=s.point(p)
		for c in s.cities.values():
			if c.side==s.player:
				c.guard=0
				c.grain=0
				s.corps.refresh(c)
		f.intercept(s)
		check(convoy()!=null,"peaceful army cannot loot")
		s.peace.engage(s,s.player,side)
		f.intercept(s)
		check(not convoy() and gate.grain==1000 and gate.guard==1000,"intercepted")
		check(s.economy.total_food(s,s.player)==8000,"captor acquires cargo")
		check(ai.request(s,gate).food==8000,"lost shipment no longer reserved")
	setup()
	s.daily()
	check(convoy()!=null,"end turn AI integration")
	setup()
	s.economy.rules.ai.active=false
	s.daily()
	check(not convoy(),"disabled AI")
	print("SUPPLY checks=",checks," failed=",failed)
	quit(1 if failed else 0)
