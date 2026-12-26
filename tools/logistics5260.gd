extends SceneTree
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func run():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var f=s.freight
	var lib=s.corps
	var ec=s.economy
	var c=s.cities[s.home()]
	var side=s.player
	var other
	for city in s.cities.values():
		if city.side==side and city.p!=c.p:
			other=city
			break
	var money=ec.funds[side]
	var grain=other.grain
	c.grain=0
	check(not s.pay(c,10,1) and other.grain==grain and ec.funds[side]==money,"local shortage")
	ec.deposit(c,0,24000)
	check(s.pay(other,1,0) and ec.funds[side]==money-1,"shared funds")
	s.armies.clear()
	var n=c.pool.front()
	lib.db.officers[n]=[100,100,100,100,100,100,100]
	s.heroes[n].command=5000
	s.heroes[n].lead=100
	ec.funds[side]=50000
	c.guard=2500
	c.material=[1000,120,1200]
	var before=f.assets(c)
	check(s.dispatch(c,[n],200,"普通步兵",[0,100,0,0,0,100,0])==-1 and before==f.assets(c),"joint iron check")
	c.material=[0,0,0]
	check(lib.plan(s,c,null,[n],500)==[500,0,0,0,0,0,0],"militia fallback")
	c.material=[1000,1000,1200]
	var mix=[100,100,100,100,100,100,100]
	check(lib.cost(mix)==[200,250,470],"recipes")
	var pop=c.pop
	var uid=s.dispatch(c,[n],700,"普通步兵",mix)
	check(uid>0 and c.material==[800,750,730] and c.guard==1800 and c.pop==pop,"equip "+s.note)
	if uid>0:
		var a=s.armies[uid]
		check(s.command(a,c.p,false,"入城"),"enter")
		var tr=load("res://game/transfer.gd").new()
		tr.uid=uid
		tr.city=c.p
		tr.food=a.grain
		tr.mix=[100,100,100,100,200,100,100]
		tr.soldiers=800
		check(tr.commit(s,a.names.duplicate()) and c.material==[700,750,730] and c.guard==1700,"reinforce only delta")
		check(s.disband(uid) and c.material==[970,950,1059] and c.guard==2500 and c.pop==pop,"refund and population")
	print("EQUIP ",c.material," guard ",c.guard)
	s.reset("wei","228")
	var start
	var end
	s.armies.clear()
	for city in s.cities.values():
		city.side=side
		if city.title=="武威":start=city
		if city.title=="长沙":end=city
	for ford in s.state.fords.values():ford.side=side
	if not start or not end:
		print("FAIL missing endpoints ",s.cities.values().map(func(t):return t.title))
		quit(1)
		return
	start.material=[1000,1500,1000]
	start.guard=2000
	start.grain=20000
	end.material=[0,0,0]
	end.pop=60000
	end.guard=0
	end.grain=0
	ec.funds[side]=50000
	var v=[500,500,500,500,1000]
	var route=f.route(s,side,start.p,end.p)
	var estimate=f.estimate(start.p,route,v)
	print("武威→长沙 ",estimate)
	var stock=f.assets(start)
	for bad in [[99,0,0,0,0],[0,1,0,0,0],[0,0,499,0,0],[0,0,0,499,0],[0,0,0,0,999],[0,0,0,0,0],[1100,0,0,0,0],[-100,0,0,0,0]]:
		check(f.dispatch(s,side,start.p,end.p,bad)==-1 and stock==f.assets(start),"invalid lot")
	var id=f.dispatch(s,side,start.p,end.p,v)
	check(id>0 and f.assets(start)==[500,1000,500,1500,19000] and f.assets(end)==f.EMPTY,"load")
	if id<0:
		print("FAIL ",s.note)
		quit(1)
		return
	var t=f.find(s,id)
	var dp=end.p
	var origin=start.p
	var malformed=s.state.duplicate(true)
	malformed.convoys[0].cargo[0]=1
	check(not f.valid(s,malformed),"bad save")
	ec.funds[side]=0
	f.advance(s)
	check(t.p==origin and not t.paid and t.status=="欠费停运","unpaid")
	ec.funds[side]=50000
	end.side="wu"
	f.advance(s)
	check(t.p==origin and t.status=="终点失守" and t.paid==f.fee(v,false),"lost destination")
	end.side=side
	var cash=ec.funds[side]
	var afloat=0
	for i in estimate.days:
		f.advance(s)
		if i==0:
			var node=t.node
			check(s.save_game("user://in-transit.sav") and s.load_game("user://in-transit.sav"),"reload")
			t=f.find(s,id)
			end=s.cities[dp]
			start=s.cities[origin]
			check(t and t.node==node and t.cargo==v and f.assets(start)==[500,1000,500,1500,19000],"route persistence")
		if f.find(s,id) and t.node>=f.SEA:afloat+=1
	check(f.find(s,id)==null and f.assets(end)==v,"delivery")
	check(cash-ec.funds[side]==estimate.cost,"predicted fee")
	print("DELIVERY ",f.assets(end)," paid ",cash-ec.funds[side]," water positions ",afloat)
	f.advance(s)
	check(f.assets(end)==v and not s.state.convoys,"exactly once")
	var cap=f.limits(s,end)
	end.material[0]=cap[0]-100
	id=f.dispatch(s,side,origin,dp,[100,0,0,0,0])
	var second_order=f.dispatch(s,side,origin,dp,[100,0,0,0,0])
	check(id>0 and second_order>0 and f.room(s,end)[0]==0,"overflow may depart")
	check(f.redirect(s,second_order,origin) and not f.find(s,second_order),"cancel second")
	var ledger=ec.close_books(s)
	ec.collect(s,end,ledger[dp])
	check(end.material[0]==cap[0]-100,"reserve against production")
	check(f.redirect(s,id,origin) and not f.find(s,id) and start.material[0]==500,"recall")
	print("LOGISTICS checks=",checks," failures=",failures)
	quit(1 if failures else 0)
