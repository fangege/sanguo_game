extends SceneTree
var checks=0
var failed=0
var s
var f
var ai
var front
var base
var h

func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)

func _initialize():go.call_deferred()

func setup():
	s.reset("wei","228")
	s.peace.engage(s,"shu","wei")
	for c in s.cities.values():
		if c.title=="成都":base=c
		if c.title=="汉中":h=c
		if c.side=="shu" and c.type=="city":
			c.guard=s.economy.limits(c).guard
			c.grain=f.limits(s,c)[4]
			c.material=s.corps.depot(c)
			s.corps.refresh(c)
	base.guard=7000
	base.grain=22000
	base.material=[3000,6000,8000]
	s.corps.refresh(base)
	h.guard=500
	h.grain=500
	h.material=[0,0,0]
	s.corps.refresh(h)
	s.economy.funds["shu"]=50000

func convoy():
	for t in s.state.convoys:
		if t.side=="shu" and t.dest==h.p:return t
	return null

func go():
	s=load("res://game/strategy/campaign.gd").new()
	f=s.freight
	ai=f.supply
	front=ai.frontlines
	s.reset("wei","228")
	check(not front.classify(s),"neutral map")
	setup()
	var ranks=front.classify(s)
	check(ranks.get(h.p)==1 and not ranks.has(base.p),"Hanzhong border, Chengdu rear")
	check(ranks.keys().all(func(p):return s.cities[p].side!=s.player and s.cities[p].type=="city"),"AI cities only")
	var r=front.request(s,h,1)
	check(r.want.min()>0 and r.want[3]==3000,"five distinct deficits")
	var start=f.assets(base)
	var before=f.assets(h)
	var cash=s.economy.funds["shu"]
	ai.plan(s)
	var t=convoy()
	check(t!=null,"dispatched")
	if not t:
		quit(1)
		return
	var v=t.cargo.duplicate()
	var trip=f.estimate(t.node,t.path,v)
	print("MIXED ",s.cities[t.origin].title,"->",h.title," ",v," ETA ",trip.days," fee ",trip.cost)
	check(t.origin==base.p and v==r.want and f.valid_cargo(v),"whole mixed lots")
	check(f.assets(h)==before,"no instant credit")
	for i in 5:check(f.assets(base)[i]+v[i]==start[i],"single debit "+str(i))
	check(not f.find(s,t.id),"not controllable")
	check(not front.request(s,h,1),"booked quantities")
	var serial=s.state.next_cart
	ai.plan(s)
	check(serial==s.state.next_cart,"same day")
	check(trip.days>1,"multiple turns")
	f.advance(s)
	check(t.paid==trip.first and t.node!=base.p and f.assets(h)==before,"charged and moved")
	s.state.day+=1
	s.recruits.refresh(s)
	ai.plan(s)
	check(s.state.convoys.filter(func(a):return a.dest==h.p).size()==1,"no duplicate")
	var snap=t.duplicate(true)
	var file="user://front5270.sav"
	check(s.save_game(file) and s.load_game(file),"save in transit")
	base=s.cities[base.p]
	h=s.cities[h.p]
	t=convoy()
	check(t and snap==t,"restore cargo, position, payments")
	for i in trip.days-1:f.advance(s)
	check(not convoy() and cash-s.economy.funds["shu"]==trip.cost,"delivery and fee")
	for i in 5:check(f.assets(h)[i]==before[i]+v[i],"received "+str(i))
	check(h.mix.slice(1).min()>0,"all specialized garrison types")
	var old=f.assets(h)
	var group=h.pool.slice(0,3)
	var options=[]
	for c in s.cities.values():
		if c.side=="wei" and c.p in front.area(s,h.p):
			c.guard=500
			s.corps.refresh(c)
			options.append({origin=h.p,target=c.p,goal=c.p,names=group,men=2000})
	var msg=s.regent.execute(s,"shu",s.economy.rules.ai,20000,options,"no launch")
	check(msg=="已出征","real AI launch from resupplied town")
	for a in s.armies.values():
		if a.get("origin",-1)!=h.p:continue
		var cost=s.corps.cost(a.mix)
		print("DEPLOY ",s.cities[a.objective].title," ",a.mix," equipment ",cost," food ",a.grain)
		check(cost.min()>0 and a.grain>0,"all material types used")
		check(h.guard+a.men==old[3] and h.grain+a.grain==old[4],"men and food used")
		for i in 3:check(h.material[i]+cost[i]==old[i],"deployed materials "+str(i))
	setup()
	var a=s.my_units()[0]
	a.p=s.links[h.p][0]
	a.pos=s.point(a.p)
	check(front.classify(s).get(h.p)==2,"army priority")
	var high=front.request(s,h,2)
	check(high.priority>r.priority and high.want[3]<=f.room(s,h)[3],"threat and capacity")
	a.block=h.p
	h.besieger=a.id
	ai.plan(s)
	check(not convoy(),"siege")
	setup()
	s.state.fronts={}
	ai.plan(s)
	check(not convoy(),"no transport in peacetime")
	setup()
	s.economy.funds.shu=201
	ai.plan(s)
	check(not convoy(),"funds")
	setup()
	for c in s.cities.values():
		if c.side!="shu" or c.type!="city" or c.p in ranks:continue
		c.guard=2000
		c.grain=4000
		c.material=[300,500,1000]
		s.corps.refresh(c)
	ai.plan(s)
	check(not convoy(),"rear safety floors")
	setup()
	var lean=front.cargo_for(s,r,[3000,5000,9000,5000,0])
	check(lean.max()==0,"no unfed reinforcements")
	h.material=s.corps.depot(h)
	h.guard=3500
	h.grain=500
	s.corps.refresh(h)
	r=front.request(s,h,1)
	check(r.want.slice(0,4).max()==0 and r.want[4]>0,"grain only")
	h.grain=15000
	h.material[0]=0
	r=front.request(s,h,1)
	check(r.want[0]>0 and r.want.slice(1).max()==0,"horses only")
	setup()
	ai.plan(s)
	t=convoy()
	h.side="wei"
	f.advance(s)
	check(not convoy() and f.assets(h)==before,"lost city diversion")
	check(f.assets(base)==start,"return all five")
	setup()
	s.daily()
	check(convoy()!=null,"actual daily turn")
	check(not s.state.convoys.any(func(item):return item.side=="wei"),"no player dispatch")
	print("FRONT checks=",checks," failed=",failed)
	quit(1 if failed else 0)
