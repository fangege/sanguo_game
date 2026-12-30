extends SceneTree
const Prisoners=preload("res://game/strategy/prisoners.gd")
const Contract=preload("res://game/shared/contract.gd")
const Board=preload("res://game/hex/board.gd")
const Skirmish=preload("res://game/battle/skirmish.gd")
var checks=0
var failed=0
var s
func check(ok,why):
	checks+=1
	if not ok:
		failed+=1
		if failed<20:print("FAIL ",why)
func test_ledger(row):
	check(row.recovered+row.winner_dead==row.winner_loss and row.winner_dead>=0,"winner conservation")
	check(row.total==row.alive+row.wounded and row.dead+row.wounded==row.loss,"loss split")
	check(row.total==Contract.total(row.mix) and row.alive==Contract.total(row.alive_mix) and row.wounded==Contract.total(row.wounded_mix),"composition")
	if row.has("joined"):check(row.total==row.joined+row.reserve+row.sent+row.dismissed,"distribution")
func ratios():
	for v in [[100,100,20],[300,100,90],[100,900,10],[100,0,40],[0,0,0],[0,100,0],[1,999,1]]:
		var row=Prisoners.duel([400,100,50,10,30,30,380],v[0],v[1])
		check(row.wounded==v[2] and row.alive==1000-v[0],v)
		test_ledger(row)
	for pair in [[100,300,10,90],[300,100,90,10],[100,100,20,20],[100,0,40,0],[0,300,0,120],[0,0,0,0]]:
		var battle=Prisoners.duel([500,0,0,0,0,0,0],pair[1],pair[0])
		check(battle.recovered==pair[2] and battle.wounded==pair[3],pair)
	check(not Prisoners.duel(Prisoners.ZERO,0,0),"vacant")
	for i in range(101):
		for j in [0,1,33,100,300,4000]:
			var mix=[3,7,5,44,10,5,26]
			var r=Prisoners.duel(mix,i,j)
			test_ledger(r)
			if i:check(r.rate>=.10 and r.rate<=.40,"bounds")
			check(r.total<=100 and r.total+r.dead==100,"soldier conservation")
			for k in 7:check(r.mix[k]<=mix[k],"type conservation")
func field(near_home=false):
	s.reset("wei","228")
	s.rng.seed=5331
	var a=s.armies[0]
	var host=s.cities.values().filter(func(c):return c.side=="shu" and c.pool.size()>1)[0]
	var p=s.graph.weights.keys().filter(func(n):return n not in s.cities and not s.links[n].any(func(q):return q in s.cities))[0]
	if near_home:
		var town=s.cities[s.by_id[s.cfg.starts.wei.capital]]
		beds(town,2000)
		p=s.links[town.p].filter(func(q):return s.war.land_edge(s,q,town.p) and q not in s.cities)[0]
	a.p=s.links[p].filter(func(n):return s.legal(n))[0]
	a.pos=s.point(a.p)
	a.men=1000
	a.mix=[1000,0,0,0,0,0,0]
	var id=s.spawn(p,[host.pool.pop_back()],1000,"shu","普通步兵",7000)
	s.armies[id].mix=[1000,0,0,0,0,0,0]
	s.contact(a,p,id)
	s.event.aids=[]
	return s.encounter.build(s)
func trials():
	for won in [true,false]:
		for mode in ["hex","rts","auto","timeout","withdraw"]:
			if won and mode in ["timeout","withdraw"]:continue
			var spec=field()
			var side=int(won)
			var result
			if mode=="rts":
				var battle=Skirmish.new()
				battle.setup(spec)
				var count=[0,0]
				for u in battle.units:
					if u.hero:continue
					if count[u.side]<(3 if u.side==side else 1):u.hp=0
					count[u.side]+=1
				battle.finish(won)
				result=battle.result
			elif mode=="auto":
				result=Contract.result(spec,"auto",won,100 if won else 300,1000 if won else 100)
				result.survivors={-1:[1000-result.lost,0,0,0,0,0,0],-2:[1000-result.kill,0,0,0,0,0,0]}
			else:
				var board=Board.new(spec)
				board.army.count[side*7]=700
				board.army.count[(1-side)*7]=900
				if mode=="withdraw":board.lose(0,"主动撤退")
				elif mode=="timeout":board.lose(0,"限期已到")
				else:board.end(1-side,"主将溃败")
				result=board.result()
			var id=s.event.id
			var enemy=s.event.f
			var valid=s.encounter.accept(s,result)
			check(valid,mode+" ticket")
			if not valid:continue
			check(not s.encounter.accept(s,result),"no replay")
			if mode=="withdraw":
				check(s.armies[id].men==665 and not s.event.has("surrender"),"withdrawal")
				continue
			check(s.event.has("surrender"),"report")
			var r=s.event.surrender
			print(mode," ",won," ",s.event.note)
			test_ledger(r)
			check((enemy if won else id) not in s.armies,"loser gone")
			var winner=s.armies[id if won else enemy]
			check(winner.men==900+r.main_recovered+r.joined and s.corps.total(winner.mix)==winner.men,"winning survivors")
			if mode!="auto" or not won:check(r.alive==700 and r.wounded==90 and r.dead==210 and r.total==790,"700 + 90")
			var old=winner.men
			s.encounter.settlement.absorb(s,s.event,winner)
			check(old==winner.men,"no double payment")
			s.event={}
			var save="user://captives.test"
			check(s.save_game(save) and s.load_game(save),"save and reload")
func aids():
	for win in [true,false]:
		var request=field()
		var loser=int(win)
		for side in 2:request.groups.append({slot=side,side=side,mix=[0,500,0,0,0,0,0],names=[]})
		var a=Contract.result(request,"auto",win,100 if win else 500,1000 if win else 100)
		a.survivors={-1:[1000-a.lost,0,0,0,0,0,0],-2:[1000-a.kill,0,0,0,0,0,0],loser:[0,300,0,0,0,0,0],(1-loser):[0,400,0,0,0,0,0]}
		var r=s.encounter.checked_result(request,a,"auto")
		check(r and r.survivors[loser][1]==0 and r.survivors[1-loser][1]==410,"aid return")
		check(r.prisoners.winner_loss==200 and r.prisoners.loss==(1200 if win else 700),"both armies")
		check(a.survivors[loser][1]==300,"no caller mutation")
		test_ledger(r.prisoners)
		a.survivors[loser][1]=501
		check(not s.encounter.checked_result(request,a,"auto"),"reject forged input")
func siege():
	for defense in [true,false]:
		for win in [true,false]:
			s.reset("shu" if defense else "wei","228")
			var c=s.cities[s.by_id.n4]
			var origin=s.cities[s.by_id[s.cfg.starts.wei.capital]]
			var n=origin.pool.pop_back()
			var q=s.links[c.p].filter(func(p):return s.war.land_edge(s,p,c.p) and p not in s.cities)[0]
			var a=s.armies[s.spawn(q,[n],1000,"wei","普通步兵",90000)]
			a.mix=[1000,0,0,0,0,0,0]
			c.guard=1000
			c.mix=a.mix.duplicate()
			c.wall=0
			c.pop=80000
			c.population_floor=0
			if defense:s.regent.offer(s,a,c.p)
			else:s.contact(a,c.p,-1,true)
			s.event.aids=[]
			var ticket=s.encounter.build(s)
			var board=Board.new(ticket)
			board.army.count[int(win)*7]=700
			board.army.count[int(not win)*7]=900
			board.end(int(not win),"攻守")
			var outcome=board.result()
			var ok=s.encounter.accept(s,outcome)
			check(ok,"siege result")
			if not ok:continue
			var r=s.event.surrender
			test_ledger(r)
			check(r.total==790 and r.dead==210 and r.winner_loss==100,"siege total")
			var occupied=win!=defense
			check(c.pop==80000-300*(5 if occupied else 1),"no captive death penalty")
			check((c.side=="wei")==occupied,"site")
			check(s.muster.strength_at(s,c)==900+r.main_recovered+r.joined+r.reserve,"siege survivors")
			print("SIEGE ",defense," ",s.event.note)
func extra():
	# Auto assault waves retain a separate ledger for combat versus capture.
	s.reset("wei","228")
	var town=s.cities[s.by_id.n4]
	var a=s.armies[0]
	var bank=s.links[town.p].filter(func(n):return s.legal(n) and n not in s.cities)[0]
	a.p=bank
	a.pos=s.point(bank)
	a.men=1000
	a.mix=[1000,0,0,0,0,0,0]
	town.guard=1000
	town.mix=a.mix.duplicate()
	town.wall=0
	s.contact(a,town.p,-1,true)
	s.event.aids=[]
	var spec=s.encounter.build(s)
	var r=Contract.result(spec,"auto",false,300,100)
	r.survivors={-1:[700,0,0,0,0,0,0],-2:[900,0,0,0,0,0,0]}
	r.rounds=[{lost=300,kill=100}]
	check(s.encounter.accept(s,r),"wave settlement")
	check(a.id not in s.armies and s.event.surrender.total==790,"routed column")
	check(town.guard==910+s.event.surrender.reserve,"auto wave recovered exactly once")
	test_ledger(s.event.surrender)
	# The same men cannot be both a surviving detachment and a captive.
	var f=field()
	var b=Board.new(f)
	b.surrendered=true
	b.army.count[7]=700
	b.army.count[0]=900
	b.end(0,"全退")
	var answer=b.result()
	var forged=answer.duplicate(true)
	forged.captured[-2][0]=1001
	check(not s.encounter.accept(s,forged),"oversize")
	check(s.encounter.accept(s,answer) and s.event.surrender.total==790,"existing hex capture")
	var attacker=s.armies[0]
	var ledger=s.event.surrender
	attacker.men=s.capacity(attacker.names)
	s.corps.sync(attacker)
	var full={}
	s.encounter.settlement.absorb(s,full,attacker,null,Prisoners.duel([1000,0,0,0,0,0,0],300,100))
	check(full.surrender.sent==790 and full.surrender.dismissed==0 and full.surrender.joined==0,"no overflow")
	for side in [0,1]:
		f=field()
		var lead=s.armies[s.event.id]
		var foe=s.armies[s.event.f]
		s.player=""
		s.event={}
		var weak=lead if side==0 else foe
		weak.men=100
		s.corps.sync(weak)
		s.encounter.settlement.field(s,lead,foe,foe.p)
		check(weak.id not in s.armies,"bot rout")
		var row=s.state.bulletins[0].report.surrender
		test_ledger(row)
		check(row.alive==35 and row.loss==65,"bot survivors")
func capacity_battle():
	field(true)
	var a=s.armies[s.event.id]
	var cap=s.capacity(a.names)
	a.men=cap
	a.mix=[cap,0,0,0,0,0,0]
	s.event.own=cap
	var spec=s.encounter.build(s)
	var b=Board.new(spec)
	b.army.count[7]=700
	b.army.count[0]=cap-100
	b.end(0,"满编")
	var ok=s.encounter.accept(s,b.result())
	check(ok,"full battle accepted")
	if not ok:return
	var r=s.event.surrender
	print("FULL ",s.event.note)
	check(r.recovered==10 and a.men==cap and r.joined==90 and r.sent==700 and r.dismissed==0,"heal first")
	var cart=s.freight.find(s,r.convoy_id)
	check(cart and cart.cargo[3]==700 and cart.node==s.event.p,"actual field start")
	s.encounter.settlement.absorb(s,s.event,a)
	check(s.state.convoys.size()==1,"no duplicate convoy")
	var town=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	check(cart.dest==town.p and s.economy.free_beds(town)==2000,"booked without credit")
	s.event={}
	s.economy.funds.wei=99999
	var file="user://field_delivery.test"
	check(s.save_game(file) and s.load_game(file),"full battle save")
	s.freight.advance(s)
	check(not s.state.convoys and s.economy.free_beds(s.cities[town.p])==1300,"700 reserve delivered")
	print("ARRIVAL ",town.title," beds remaining ",s.economy.free_beds(s.cities[town.p]))

func beds(c,n):
	c.guard=s.economy.limits(c).guard-n
	c.mix=[c.guard,0,0,0,0,0,0]
func shipping():
	var v=[39,33,22,8,6,5,4]
	var n=Contract.total(v)
	for side in ["wei","shu"]:
		s.reset("wei","228")
		var f=s.freight
		f.build(s)
		s.economy.funds[side]=99999
		var home=s.cities[s.by_id[s.cfg.starts[side].capital]]
		var p=f.graph.weights[home.p].keys().filter(func(q):return q<f.SEA and q not in s.cities and q not in s.state.fords and not s.armies.values().any(func(a):return a.p==q))[0]
		var towns=s.cities.values().filter(func(c):return c.side==side and c.type=="city")
		for c in towns:beds(c,0)
		beds(home,n+1)
		var before=home.guard
		var original=home.mix.duplicate()
		var t=f.repatriate(s,side,p,v)
		check(t.dest==home.p and t.path==[home.p] and home.guard==before,"nearest / no instant guard")
		check(f.room(s,home)[3]==1,"incoming accounted for")
		var file="user://escort.test"
		check(s.save_game(file) and s.load_game(file),"mixed convoy reload")
		home=s.cities[home.p]
		t=s.state.convoys[0]
		check(t.troops==v and t.cargo[3]==n and t.has("escort_from"),"saved manifest")
		s.economy.funds[side]=0
		f.advance(s)
		check(t.status=="欠费停运" and t.node==p and home.guard==before,"no funds")
		s.economy.funds[side]=99999
		f.advance(s)
		check(home.guard==before+n and home.mix==s.corps.add(original,v) and not s.state.convoys,"mixed arrival")
		f.advance(s)
		check(home.guard==before+n,"single credit")
		beds(home,0)
		t=f.repatriate(s,side,p,v)
		var cash=s.economy.funds[side]
		f.advance(s)
		check(t.dest==-1 and t.cargo[3]==n and cash==s.economy.funds[side] and t in s.state.convoys,"wait for beds")
		beds(home,31)
		f.advance(s)
		check(home.guard==s.economy.limits(home).guard and t.cargo[3]==n-31 and t in s.state.convoys,"partial arrival")
		beds(home,n)
		f.advance(s)
		check(not s.state.convoys and s.economy.free_beds(home)==31,"retry at city")
		beds(home,n)
		t=f.repatriate(s,side,p,v)
		var second=f.repatriate(s,side,p,v)
		check(second.dest==-1 and t.dest==home.p,"booking")
		home.side="wu"
		f.advance(s)
		check(t.dest==-1 and t.cargo[3]==n and s.economy.free_beds(home)==n,"no enemy delivery")
		var choices=[]
		for c in s.cities.values():
			if c.side!=side or c.type!="city":continue
			beds(c,1000)
			var path=f.route(s,side,p,c.p,true,true)
			if not path:continue
			var last=p
			var cost=0
			for q in path:
				cost+=f.graph.weights[last][q]
				last=q
			choices.append(cost)
		f.escort_plan(s,t)
		var price=0
		var node=p
		for q in t.path:
			price+=f.graph.weights[node][q]
			node=q
		check(choices and price==choices.min() and t.dest==node and node!=home.p,"reroute lowest cost")
		print("REROUTE ",side," ",home.title," -> ",s.cities[t.dest].title," cost=",price," candidates=",choices.size())
		var target=s.cities[t.dest]
		var stock=target.guard
		for turn in range(100):
			if not s.state.convoys:break
			f.advance(s)
		check(not s.state.convoys and target.guard==stock+n*2,"alternate city received")
		beds(target,40)
		t=f.repatriate(s,side,target.p,v)
		check(t.cargo[3]==n-40 and s.economy.free_beds(target)==0,"local deposit")
		if side==s.player:
			check(f.hold(s,t.id) and not t.has("escort_from"),"explicit manual override")

func blocked():
	s.reset("wei","228")
	var f=s.freight
	var target=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	for c in s.cities.values():
		if c.type=="city" and c.side=="wei":beds(c,0)
	beds(target,1000)
	var near=s.links[target.p].filter(func(q):return s.war.land_edge(s,q,target.p) and q not in s.cities)
	var q=near[0]
	var p=near[1]
	var id=s.spawn(q,[],3000,"shu","普通步兵",99999)
	s.armies[id].block=target.p
	target.besieger=id
	check(not f.open(s,target,"wei"),"siege setup")
	var t=f.repatriate(s,"wei",p,[73,0,0,0,0,0,0])
	check(t.dest==-1 and t.cargo[3]==73,"siege exclusion")
	s.war.clear(s,s.armies[id])
	s.armies.erase(id)
	var enemy=s.spawn(target.p,[],500,"shu","普通步兵",5000)
	f.escort_plan(s,t)
	check(t.dest==-1 and t.status=="等待通路","occupied destination")
	s.armies.erase(enemy)
	f.escort_plan(s,t)
	check(t.dest==target.p and t.path,"reopen after blockade")
	var ui=load("res://game/ui/freight_panel.gd").new()
	check(ui.route_label(s,t)=="俘兵押送 → "+target.title,"convoy label")
	s.economy.funds.wei=9999
	f.advance(s)
	check(not s.state.convoys and s.economy.free_beds(target)==927,"deliver after blockade")
	var army=s.armies[0]
	army.men=0
	var report={p=p}
	s.encounter.settlement.absorb(s,report,army,null,Prisoners.duel([99,0,0,0,0,0,0],0,100))
	check(report.surrender.sent==99 and report.surrender.dismissed==0,"removed leader")
	var cart=s.state.convoys[0]
	cart.troops[0]+=1
	check(not f.valid(s,s.state),"invalid manifest rejected")
	cart.troops[0]-=1
	cart.escort_from=-1000
	check(not f.valid(s,s.state),"bad origin rejected")

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	ratios()
	trials()
	aids()
	siege()
	extra()
	capacity_battle()
	shipping()
	blocked()
	print("RECOVERY checks=",checks," failed=",failed)
	quit(int(failed>0))
