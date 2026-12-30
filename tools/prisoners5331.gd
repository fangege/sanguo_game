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
	check(row.total==row.alive+row.wounded and row.dead+row.wounded==row.loss,"loss split")
	check(row.total==Contract.total(row.mix) and row.alive==Contract.total(row.alive_mix) and row.wounded==Contract.total(row.wounded_mix),"composition")
	if row.has("joined"):check(row.total==row.joined+row.reserve+row.dismissed,"distribution")
func ratios():
	for v in [[100,100,20],[300,100,90],[100,900,10],[100,0,40],[0,0,0],[0,100,0],[1,999,1]]:
		var row=Prisoners.duel([400,100,50,10,30,30,380],v[0],v[1])
		check(row.wounded==v[2] and row.alive==1000-v[0],v)
		test_ledger(row)
	check(not Prisoners.duel(Prisoners.ZERO,0,0),"vacant")
	for i in range(101):
		for j in [0,1,33,100,300,4000]:
			var mix=[3,7,5,44,10,5,26]
			var r=Prisoners.duel(mix,i,j)
			test_ledger(r)
			if i:check(r.rate>=.10 and r.rate<=.40,"bounds")
			check(r.total<=100 and r.total+r.dead==100,"soldier conservation")
			for k in 7:check(r.mix[k]<=mix[k],"type conservation")
func field():
	s.reset("wei","228")
	s.rng.seed=5331
	var a=s.armies[0]
	var host=s.cities.values().filter(func(c):return c.side=="shu" and c.pool.size()>1)[0]
	var p=s.graph.weights.keys().filter(func(n):return n not in s.cities and not s.links[n].any(func(q):return q in s.cities))[0]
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
			check(winner.men==900+r.joined and s.corps.total(winner.mix)==winner.men,"winning survivors")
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
		check(r and r.survivors[loser][1]==0 and r.survivors[1-loser][1]==400,"aid return")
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
			check(c.pop==80000-310*(5 if occupied else 1),"no captive death penalty")
			check((c.side=="wei")==occupied,"site")
			check(s.muster.strength_at(s,c)==900+r.joined+r.reserve,"siege survivors")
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
	check(full.surrender.dismissed==790 and full.surrender.joined==0,"no overflow")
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
func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	ratios()
	trials()
	aids()
	siege()
	extra()
	print("PRISONERS checks=",checks," failed=",failed)
	quit(int(failed>0))
