extends SceneTree
const Board=preload("res://game/hex/board.gd")
const RTS=preload("res://game/battle/skirmish.gd")
const L=preload("res://game/shared/leadership.gd")
const Protocol=preload("res://game/shared/contract.gd")
var checks=0
var failures=0
var s
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)

func fixture(kind):
	var spec=s.encounter.build(s,kind)
	spec.practice=false
	spec.ticket=5357
	for h in spec.heroes.values():
		h.lead=100
		h.injured=false
		h.mastery=[0,0,0,0,0,0,0]
	return spec

func mechanics():
	check(L.effective({lead=100,injured=true})==0,"injury")
	check(L.bonus(120,true,4)==Vector2(72,49),"S")
	check(L.bonus(200,true)==Vector2(32,24),"upper limit")
	check(L.bonus(30,false,4)==Vector2.ZERO,"floor")
	check(L.adjust(70,-10,120)==64,"mitigation")
	for pair in [[100,10],[90,10],[89,0],[70,0],[69,-10],[50,-10],[49,-20],[30,-20],[29,-35],[1,-35]]:
		check(L.percent(pair[0])==pair[1],pair)
	var spec=fixture(2)
	var b=Board.new(spec)
	var h=b.units[15]
	var u=b.units[1]
	var enemy=b.units[8]
	check(b.morale(0).x==13.5,"main, deputies and reinforcement")
	for i in [15,16,17]:b.units[i].p=b.at(0,0)
	var baseline=b.damage(u,enemy)
	var incoming=b.damage(enemy,u)
	h.p=u.p
	b.bind_at(h)
	check(b.command_bonus(u)==24 and b.aura(u)==18,"D direct")
	check(b.damage(u,enemy)>baseline and b.damage(enemy,u)<incoming,"damage")
	h.mastery[1]=4
	check(b.orders_bonus(u)==Vector2(64,43),"S direct")
	h.p+=Vector2i.RIGHT
	b.units[16].p=u.p+Vector2i.DOWN
	b.units[16].lead=90
	check(b.orders_bonus(u)==Vector2(12,9),"strongest adjacent")
	u.effects["离间"]={penalty=.35}
	check(b.orders_bonus(u)==Vector2.ZERO,"disrupted")
	u.effects.clear()
	h.p=u.p
	b.bind_at(h)
	b.hurt(u.id,220)
	check(u.resolve==70,"exact 20")
	b.hurt(u.id,177)
	check(u.resolve==63,"heavy hit")
	h.hp=0
	b.fallen(h,enemy)
	check(u.resolve==38 and enemy.resolve==85,"officer fall")
	check(b.morale(0).x==7.5,"remove influence")
	b.encourage(0)
	check(u.resolve==48,"gate morale")
	for data in spec.heroes.values():data.lead=120
	check(Board.new(spec).morale(0).x==15.,"army cap")
	for side in 2:
		var c=Board.new(spec)
		var victim=c.units[side*7+1]
		var ally=c.units[side*7+2]
		var captor=c.units[(1-side)*7+1]
		c.shift(captor,-200)
		victim.resolve=1
		c.hurt(victim.id,300)
		check(not c.units.has(victim.id) and c.routed[side]==800 and ally.resolve<70,"rout shock")
		c.end(1-side,"溃退")
		var answer=c.result()
		var clean=s.encounter.checked_result(spec,answer,"hex")
		check(not clean.is_empty(),"hex protocol")
		var row=clean.prisoners
		check(row.loss==300 and row.winner_loss==0 and row.loser_routed==800 and row.winner_routed==1100,"hex ledger")
		check(row.alive+row.loss==4500,"relief conservation")
		answer.routed[side]=5000
		check(not Protocol.valid(spec,answer),"bad ledger")
	var c=Board.new(spec)
	for troop in c.units.values():
		if troop.s==1 and troop.k<7:c.shift(troop,-200)
	c.check_rout(1)
	check(c.winner==0 and c.routed[1]==4500,"all routed")
	c=Board.new(spec)
	for troop in c.units.values():
		if troop.s==0 and troop.k<7:troop.resolve=1
	c.shift(c.units[1],-10)
	check(c.routed[0]>=2000,"cascade")
	c=Board.new(spec)
	for k in 3:c.units[7+k].p=c.units[1].p+Board.DIR[k]
	c.finish()
	check(c.units[1].resolve<70,"surrounded")
	h.mastery[1]=0
	c=Board.new(spec)
	var striker=c.units[1]
	var defender=c.units[8]
	striker.p=c.at(5,4)
	defender.p=striker.p+Vector2i.RIGHT
	defender.resolve=1
	c.army.count[defender.id]=600
	var forecast=c.preview(striker,defender.p)
	check(forecast.size()==3 and c.breaks(defender,forecast[1]) and forecast[2]==0,"routed defender cannot retaliate")
	check(c.attack(striker,defender.p) and c.routed[1]==600-forecast[1] and striker.resolve==80,"preview matches outcome")
	var m=RTS.new()
	m.setup(spec)
	var officer=m.live.filter(func(v):return v.primary and v.side==0)[0]
	var troop=m.live.filter(func(v):return not v.hero and v.side==0)[0]
	for v in m.live:
		if v.hero:v.p=Vector2(60,0)
	troop.p=Vector2.ZERO
	officer.p=Vector2(4,0)
	m.refresh_orders()
	check(troop.direct and troop.command_bonus==Vector2(32,24),"RTS direct")
	officer.p=Vector2(10,0)
	m.refresh_orders()
	check(not troop.direct and troop.command_bonus==Vector2(16,12),"RTS adjacent")
	var foe=m.live.filter(func(v):return not v.hero and v.side==1)[0]
	m.shift(troop,-200)
	m.shift(foe,-200)
	check(troop.fallen>=1.35 and troop.hp==0 and troop.escaped==100,"RTS hidden")
	for i in 60:m.step(1./30.)
	check(troop not in m.live and foe not in m.live,"RTS remove from renderer")
	m.finish(true)
	var report=s.encounter.checked_result(spec,m.result,"rts")
	check(not report.is_empty(),"RTS protocol")
	check(report.prisoners.alive==4500 and report.prisoners.winner_loss==0 and report.prisoners.loser_routed==100 and report.prisoners.winner_routed==100,"RTS ledger")

func simulate(kind):
	var spec=fixture(kind)
	for n in spec.heroes:spec.heroes[n]=s.encounter.officer(s,n,true)
	var b=Board.new(spec)
	for i in 1500:
		if b.winner>=0:break
		b.brain.step(b)
	check(b.winner>=0 and Protocol.valid(spec,b.result()),"hex complete "+str(kind))
	print("HEX ",kind," ",b.turn," ",b.reason," ",b.routed)
	var m=RTS.new()
	m.setup(spec)
	m.command(m.own(),"attack",Vector2(48,0))
	for i in 7300:
		if m.result:break
		m.step(1./30.)
	check(not m.result.is_empty() and Protocol.valid(spec,m.result),"RTS complete "+str(kind))
	print("RTS ",kind," ",m.result.seconds," win=",m.result.win," ",m.routed)

func _initialize():
	seed(5357)
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	check(s.growth.profile("司马懿").base[1]==97,"司马懿")
	mechanics()
	for kind in [1,2,3,4]:simulate(kind)
	print("MORALE checks=",checks," failed=",failures)
	quit(int(failures>0))
