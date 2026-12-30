extends SceneTree
const Board=preload("res://game/hex/board.gd")
const Protocol=preload("res://game/shared/contract.gd")
var s
var checks=0
var failed=0
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)

func make(kind=3,rank=3):
	var spec=s.encounter.build(s,kind)
	spec.city_level=rank
	spec.practice=false
	spec.ticket=5360
	return spec

func setup_check():
	for kind in [1,2]:check(not Board.new(make(kind)).ladder.present,"field")
	for kind in [3,4]:
		var spec=make(kind)
		var b=Board.new(spec)
		check(b.ladder.bound==b.army.attacker*7+1,"attacker only")
		check(b.ladder.mp==b.units[b.army.attacker*7+6].mp,"catapult pace")
		spec.groups[b.army.attacker].mix[6]=0
		check(not Board.new(spec).ladder.present,"defending engines cannot grant ladder")
		spec=make(kind)
		spec.city_kind="port"
		check(not Board.new(spec).ladder.present,"port")
		spec=make(kind)
		spec.gate_hp=0
		check(not Board.new(spec).ladder.present,"open wall")
	var spec=make()
	spec.groups[0].mix=[0,0,0,0,100,100,100]
	var b=Board.new(spec)
	check(b.ladder.present and b.ladder.bound<0,"no carriers")
	for kind in [0,1,2,3,4,5,6]:
		b=Board.new(make())
		var l=b.ladder
		var unit=b.units[kind]
		if kind==1:
			check(l.transfer(b,l.foot) and l.bound<0,"drop")
		else:unit.p=l.foot+Vector2i.RIGHT
		var allowed=kind<=3
		check(l.transfer(b,unit.p)==allowed,"transfer "+str(kind))
		check(l.bound==(kind if allowed else 1),"bound "+str(kind))
	b=Board.new(make())
	var l=b.ladder
	var start=l.foot
	b.units[6].p=b.at(0,7)
	b.land[b.units[2].p]="平原"
	b.land[start+Vector2i.RIGHT]="平原"
	b.land[start+2*Vector2i.RIGHT]="平原"
	check(l.transfer(b,start+Vector2i.RIGHT) and l.bound<0 and l.mp==1,"roll")
	check(l.transfer(b,start) and l.bound==1 and l.mp==0,"rebind")
	check(b.reach(b.units[1]).size()==1,"no extra movement")
	check(not b.swap_plan(b.units[1],b.units[2].p).has("other"),"no swap bypass")
	b.finish()
	check(not l.transfer(b,start),"wrong side")
	b.finish()
	check(l.mp==2,"next round")
	check(b.move(b.units[1],b.units[2].p) and l.foot==b.units[1].p and l.mp==1,"swap")
	b.hurt(1,b.army.count[1])
	check(l.bound<0 and l.present,"lost escort drops cart")
	b=Board.new(make(3,5))
	l=b.ladder
	l.foot=b.at(5,3)
	b.units[1].p=l.foot
	check(not l.routes(b).has(b.at(6,3)) and l.routes(b).has(b.at(6,4)),"moat")
	check(not b.move(b.units[1],b.at(6,3)),"no moat bypass")
	b=Board.new(make())
	l=b.ladder
	var h=b.units[15]
	h.p=l.foot
	b.bind_at(h)
	check(b.move(b.units[1],l.foot+Vector2i.RIGHT) and h.p==l.foot and h.bound==l.bound,"hero+ladder")
	check(l.transfer(b,l.foot) and h.bound==1,"drop keeps hero")
	check(l.transfer(b,l.foot) and h.bound==1,"attach keeps hero")
	b.shift(b.units[1],-200)
	check(l.bound<0 and h.bound<0 and b.routed[0]==900,"rout drops both")

func wall_check():
	for k in [0,1,2,3,4,5,6]:
		var spec=make()
		spec.tower_level=1
		var b=Board.new(spec)
		var l=b.ladder
		var u=b.units[k]
		var top=b.at(8,5)
		var foot=b.at(7,5)
		u.p=foot
		l.foot=foot
		l.bound=k if k<4 else -1
		var h=b.units[15]
		h.p=foot
		b.bind_at(h)
		check(not l.can_climb(b,u,b.gate),"gate")
		var count=b.army.count.duplicate()
		var walls=b.forts.duplicate()
		if k>=4:
			check(not b.move(u,top),"no climb "+str(k))
			continue
		var guard=b.units[10]
		var prev=guard.p
		guard.p=top
		check(l.can_climb(b,u,top),"contested")
		guard.p=prev
		check(b.preview(u,top).is_empty(),"not a breach attack")
		check(b.move(u,top) and u.p==foot and h.p==foot and l.rider==u.id,"climb")
		check(b.active(u) and u.mp==0 and h.done and b.companion(u)==h.id,"climb leaves attack")
		check(b.forts==walls and b.army.count==count and not b.breached() and l.raised,"no damage")
		check(not l.transfer(b,foot),"stationary")
		b.phase=b.army.attacker
		b.turn+=1
		b.begin()
		var inside=b.at(9,5)
		check(b.move(u,top) and l.rider<0 and b.move(u,inside),"manual crossing then descend")
		var second=b.units[0 if k!=0 else 1]
		second.p=foot
		check(b.move(second,top),"second wave")
		var enemy=b.units[8]
		enemy.p=b.at(10,0)
		b.units[9].p=b.at(10,1)
		b.units[18].p=b.at(11,8)
		for v in b.units.values():
			if v.s!=u.s and v.p==b.city:v.p=b.at(12,0)
		b.begin()
		u.p=b.at(10,4)
		h.p=u.p
		if k==3:check(not b.move(u,b.city),"archer cannot take keep")
		else:
			check(b.move(u,b.city) and b.winner==0,"keep without breach")
			check(Protocol.valid(spec,b.result()),"settlement")
	var spec=make()
	spec.tower_level=2
	var b=Board.new(spec)
	var u=b.units[1]
	for y in [3,4]:
		var p=b.at(8,y)
		u.p=b.at(7,y)
		b.ladder.foot=u.p
		check(not b.move(u,p),"tower, gate")
	u.p=b.at(7,5)
	b.ladder.foot=u.p
	b.ladder.mp=0
	check(not b.move(u,b.at(8,5)),"spent")
	b.begin()
	check(b.move(u,b.at(8,5)),"new round")

func ai():
	var raised=0
	for kind in [3,4]:
		for rank in [1,3,4,5]:
			var spec=make(kind,rank)
			spec.difficulty=1
			var b=Board.new(spec)
			var turn=0
			for step in 1600:
				if b.winner>=0:break
				b.brain.step(b)
				if not turn and b.ladder.raised:turn=b.turn
			print("SIEGE ",kind," level=",rank," ladder=",turn," turns=",b.turn," winner=",b.winner," reason=",b.reason)
			if turn:raised+=1
			check(b.winner>=0 and Protocol.valid(spec,b.result()),"AI settlement")
	check(raised>0,"AI uses ladder")

func _initialize():
	seed(5360)
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	setup_check()
	wall_check()
	ai()
	print("LADDER checks=",checks," failed=",failed)
	quit(int(failed>0))
