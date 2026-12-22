extends SceneTree
const Board=preload("res://game/hex/board.gd")
const Campaign=preload("res://game/strategy/campaign.gd")
var s
var checks=0
var errors=0

func check(ok,label):
	checks+=1
	if not ok:
		push_error(label)
		errors+=1

func trial(kind=1):
	var req=s.encounter.build(s,kind)
	for g in req.groups:
		if g.slot<0:g.names=g.names.slice(0,1)
	var b=Board.new(req)
	for p in b.land:b.land[p]="平地"
	return b

func face(b):
	var u=b.units[15]
	var v=b.units[18]
	u.p=b.at(4,4)
	v.p=b.at(5,4)
	v.hp=1
	u.skill="斩将"

func breach(b,site):
	var k=b.army.attacker*7
	var u=b.units[k]
	u.p=site+Vector2i.LEFT
	u.done=false
	b.forts[site]=1
	check(b.attack(u,site) and b.forts[site]==0,"break "+str(site))

func combat():
	for skill in ["斩将","射将","雷击",""]:
		var b=trial()
		face(b)
		var u=b.units[15]
		u.skill=skill
		u.plans=["雷击"]
		if skill=="射将":u.title="黄忠"
		check(b.attack(u,b.units[18].p),"attack "+skill)
		check(b.winner==0 and b.surrendered,"last commander "+skill)
		var r=b.result()
		check(r.captured[-2]==b.army.initial.slice(7,14) and r.kill==3500 and b.army.total(1)==3500,"intact captives")
		check(r==b.result() and r.survivors[-2]==s.corps.ZERO,"repeat result")
	var b=trial(2)
	face(b)
	check(b.attack(b.units[15],b.units[18].p),"relief")
	var r=b.result()
	check(r.captured.has(1) and s.corps.total(r.captured[1])==1000 and s.corps.total(r.survivors[0])==1000,"relief split")
	for mutual in [false,true]:
		b=trial()
		face(b)
		var v=b.units[18]
		if not mutual:v.hp=100
		b.units[15].hp=1
		b.units[8].p=v.p
		b.bind_at(v)
		check(b.attack(b.units[15],v.p) and not b.units.has(15),"lethal escort")
		check(b.winner==(-1 if mutual else 1),"simultaneous resolution")
	b=Board.new(s.encounter.build(s,1))
	b.units.erase(18)
	b.units.erase(19)
	b.check_rout(1)
	check(b.winner<0,"one officer left")
	b.lose(1,"撤退")
	check(not b.result().has("captured"),"withdrawal is not surrender")
	var req=s.encounter.build(s,1)
	req.groups[1].names=[]
	b=Board.new(req)
	b.check_rout(1)
	check(b.winner<0,"unled at deployment")
	b=trial(3)
	face(b)
	check(b.attack(b.units[15],b.units[18].p) and b.winner<0,"wall holds")
	breach(b,b.at(9,3))
	check(b.winner<0 and b.army.wall>0,"outpost insufficient")
	breach(b,b.city)
	check(b.winner==0 and b.surrendered,"wall last")
	b=trial(3)
	breach(b,b.city)
	check(b.winner<0,"officers remain")
	face(b)
	check(b.attack(b.units[15],b.units[18].p) and b.winner==0,"officers last")
	b=trial(3)
	for id in range(7,14):b.hurt(id,b.army.count[id])
	b.check_rout(1)
	check(b.winner<0,"zero troops still requires breach")
	breach(b,b.city)
	check(b.winner==0 and not b.result().has("captured"),"no ghost prisoners")
	b=trial(4)
	b.units.erase(18)
	b.check_rout(1)
	check(b.winner==0 and b.forts[b.city]>0 and b.surrendered,"defender need not breach")

func absorb_tests():
	var unit={names=["诸葛亮"],men=60,mix=[60,0,0,0,0,0,0]}
	s.officer("诸葛亮")
	s.heroes["诸葛亮"].command=100
	var town=s.cities[s.home()]
	var batch=[80,0,0,0,30,20,0]
	for field in [true,false]:
		var team=unit.duplicate(true)
		town.guard=0
		town.mix=s.corps.ZERO.duplicate()
		var e={win=true,manual={captured={-2:batch}}}
		for repeat in 2:s.encounter.settlement.absorb(s,e,team,null if field else town)
		check(team.men==100 and team.mix==[100,0,0,0,0,0,0],"locked survivors and cap")
		check(town.guard==(0 if field else 40) and town.mix[0]==town.guard,"overflow")
		check(e.surrender.dismissed==(90 if field else 50),"incompatible horsemen")
		check(e.surrender.total==e.surrender.joined+e.surrender.reserve+e.surrender.dismissed,"conservation")
	var cap=s.corps.limits(town)
	town.mix=cap.duplicate()
	town.mix[0]-=3
	town.guard=s.corps.total(town.mix)
	var report={win=true,manual={captured={-2:batch}}}
	s.encounter.settlement.absorb(s,report,unit,town)
	check(town.mix==cap and report.surrender.reserve==3 and report.surrender.dismissed==87,"city cap")
	s.officer("关羽")
	s.heroes["关羽"].command=100
	var keep=[0,0,0,0,50,0,0]
	var v=s.corps.allocate(s,["关羽"],keep,100,[0,0,0,0,50,50,0])
	check(v[4]==55 and v[5]==45 and not s.corps.issue(s,["关羽"],v,v),"per-type and shared cap")
	var roster=["关羽","诸葛亮"]
	v=s.corps.allocate(s,roster,[100,0,0,0,0,0,0],200,[0,0,0,0,55,45,0])
	check(v==[100,0,0,0,55,45,0] and not s.corps.issue(s,roster,v,v),"reroute without evicting survivors")

func campaign(siege,win,relief=false):
	s.reset("shu","228")
	s.rng.seed=1404
	var a=s.armies[0]
	var c=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	a.names=["诸葛亮"]
	s.officer("诸葛亮")
	s.heroes["诸葛亮"].command=1000
	a.men=950
	a.mix=[950,0,0,0,0,0,0]
	var mix=[150,0,0,0,40,10,0]
	var id=-1
	if siege:
		c.mix=mix
		c.guard=200
		s.contact(a,c.p,-1,true)
	else:
		var name=c.pool.pop_back()
		id=s.spawn(c.p,[name],200,"wei","普通步兵",200)
		s.armies[id].mix=mix
		s.contact(a,c.p,id)
	var event=s.event
	event.aids=[]
	if relief:
		var name=c.pool.pop_back()
		var uid=s.spawn(c.p,[name],100,"wei","普通步兵",100)
		event.aids.append({town=false,key=uid,side=1,names=[name],on=true,n=100,angle=1.})
	var pop=c.pop
	var req=s.encounter.build(s)
	var b=Board.new(req)
	var loser=int(win)
	for u in b.units.values():
		if u.k==7 and u.s==loser:b.units.erase(u.id)
	if siege and win:
		b.check_rout(loser)
		check(b.winner<0,"campaign wall")
		breach(b,b.city)
	else:b.check_rout(loser)
	check(b.winner==1-loser,"campaign outcome")
	var answer=b.result()
	var bad=answer.duplicate(true)
	bad.captured[-1-loser][0]+=1
	check(not s.encounter.accept(s,bad,"hex"),"reject overclaim")
	bad=answer.duplicate(true)
	bad.mode="auto"
	check(not s.encounter.accept(s,bad),"reject unrelated mode")
	check(s.encounter.accept(s,answer,"hex"),"campaign ticket")
	check(not s.encounter.accept(s,answer,"hex"),"one settlement")
	check(event.kind=="战报" and event.has("surrender"),"campaign report")
	var row=event.surrender
	check(row.total==row.joined+row.reserve+row.dismissed,"accounted")
	check(s.state.bulletins.any(func(x):return x.get("report",{}).has("surrender")),"archived")
	if win:
		check(row.total==(300 if relief else 200) and a.men==1000 and a.mix[0]==1000,"campaign additions")
		check(row.dismissed==(50 if siege else row.total-50),"campaign disband")
		if siege:
			check(c.side=="shu" and c.guard==100 and c.mix[0]==100 and c.pop==pop,"city guard and civilians")
		else:
			check(id not in s.armies and (not relief or uid_for(event) not in s.armies),"no surviving duplicate")
	else:
		check(a.id not in s.armies and row.total==950,"defeated army removed")
		if siege:check(c.pop==pop and c.guard==200+row.reserve,"city defender receives")
		else:check(s.armies[id].men==200+row.joined,"opponent receives")

func uid_for(e):return e.aids[0].key

func wall_test(home,timeout_loss):
	s.reset("shu","228")
	s.rng.seed=55
	var town=s.cities[s.home()] if home else s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var original=town.side
	var place=town.p
	town.wall=100
	town.guard=400
	town.mix=[400,0,0,0,0,0,0]
	var invader=s.armies[0]
	if home:
		var foe=s.cities[s.by_id[s.cfg.starts.wei.capital]]
		var id=s.spawn(foe.p,[foe.pool.pop_back()],300,"wei","普通步兵",100)
		invader=s.armies[id]
		check(s.regent.offer(s,invader,place),"defense offer")
	else:s.contact(invader,place,-1,true)
	s.event.aids=[]
	var b=Board.new(s.encounter.build(s))
	var atk=b.army.attacker
	var def=1-atk
	check(atk==int(home) and b.forts[b.city]>0,"perspective")
	if timeout_loss:
		for id in range(def*7,def*7+7):
			if b.units.has(id):b.hurt(id,b.army.count[id])
		b.check_rout(def)
		check(b.winner<0,"no early victory")
		b.turn=b.limit
		b.phase=def
		b.finish()
		check(b.winner==def and b.result().get("wall_held",false),"intact at deadline")
	else:
		for u in b.units.values():
			if u.k==7 and u.s==atk:b.units.erase(u.id)
		b.check_rout(atk)
		check(b.winner==def and b.surrendered,"wall not required for defending side")
	var answer=b.result()
	check(s.encounter.accept(s,answer,"hex"),"wall outcome accepted")
	check(s.event.win==home and town.side==original,"city retained")
	check(town.guard==s.corps.total(town.mix),"city mix")
	if timeout_loss:check(town.guard==0 and not s.event.has("surrender"),"empty secure city")
	else:check(town.guard==400+s.event.surrender.reserve,"guard replenished")

func auto_play():
	for tier in 3:
		for case in [1,2,3,4]:
			var req=s.encounter.build(s,case)
			req.difficulty=tier
			req.practice=false
			var b=Board.new(req)
			b.arts.rng.seed=33
			for step in 1500:
				if b.winner>=0:break
				b.brain.step(b)
			check(b.winner>=0 and b.army.Protocol.valid(req,b.result()),"AI battle result")

func _initialize():
	run.call_deferred()

func report_ui():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.battles.themes.path=""
	g.begin("wei","228")
	var sim=g.sim
	var town=sim.cities[sim.by_id[sim.cfg.starts.shu.capital]]
	sim.contact(sim.armies[0],town.p,-1,true)
	sim.event.aids=[]
	check(g.battles.open(g,"hex"),"open siege UI")
	var b=g.rts.b
	for u in b.units.values():
		if u.k==7 and u.s==1:b.units.erase(u.id)
	b.check_rout(1)
	check(b.winner<0,"UI wall requirement")
	breach(b,b.city)
	var answer=b.result()
	g.rts.command("完成")
	for i in 3:
		g.hud.queue_redraw()
		await process_frame
	check(not g.rts and sim.event.kind=="战报" and sim.event.has("surrender"),"visible report")
	check(not sim.encounter.accept(sim,answer),"UI settlement once")
	g.queue_free()
	await process_frame

func run():
	s=Campaign.new()
	combat()
	auto_play()
	for home in [false,true]:
		wall_test(home,true)
		wall_test(home,false)
	absorb_tests()
	campaign(false,true)
	campaign(false,true,true)
	campaign(false,false)
	campaign(true,true)
	campaign(true,false)
	await report_ui()
	print("Surrender checks=",checks," failures=",errors)
	quit(1 if errors else 0)
