extends SceneTree
const Board=preload("res://game/hex/board.gd")
const Protocol=preload("res://game/shared/contract.gd")
const Scene=preload("res://game/hex/scene.gd")
var s
var checks=0
var failed=0

func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		if failed<18:print("FAIL ",label)

func army(men,side=0,kind=1):
	var spec=s.encounter.build(s,3+side)
	spec.practice=false
	spec.ticket=5363
	spec.groups[side].mix[kind]=men
	var b=Board.new(spec)
	var l=b.ladder
	var u=b.units[side*7+kind]
	var h=b.units[15+side*3]
	l.foot=b.at(7,5)
	l.bound=u.id
	u.p=l.foot
	h.p=l.foot
	b.bind_at(h)
	return [b,l,u,h,b.at(8,5)]

func cycle(b):
	b.finish()
	b.finish()

func post(side,k):
	var a=army(3000,side,k)
	var b=a[0];var l=a[1];var u=a[2];var h=a[3];var wall=a[4]
	var adjacent=b.at(8,6)
	var g=b.units[(1-side)*7+6]
	var counts=b.army.count.duplicate()
	check(b.move(u,wall) and l.rider<0,"start")
	cycle(b)
	check(l.progress==2000 and not l.posted(l.foot),"still climbing")
	cycle(b)
	check(l.aboard(u) and l.aboard(h) and u.p==l.foot and b.occupant(wall)<0,"outside platform")
	check(b.trace==[l.foot,l.foot] and b.trace_actor==u.id,"vertical path")
	check(b.active(u) and u.mp==0 and not b.move(u,wall),"arrival cost")
	check(b.target(u,adjacent)=="攻击" and b.target(u,wall)=="","flank garrison")
	var sim=Board.new(b.spec)
	sim.ladder.copy_from(l)
	check(sim.ladder.rider==u.id and sim.ladder.aboard(u),"forecast copy")
	sim.ladder.destroy()
	check(l.rider==u.id,"copy independent")
	for i in 3:
		b.hold(u,true)
		b.finish()
		check(l.aboard(u) and not b.move(g,l.foot) and b.target(g,l.foot)=="攻击","no enemy access")
		b.finish()
		check(l.aboard(u) and b.occupant(wall)<0 and b.active(u),"persistent")
		check(wall in b.reach(u) and not l.can_climb(b,u,wall) and b.target(u,wall)=="","move not climb")
		check(not b.move(h,b.at(6,5)),"officer cannot depart separately")
	check(b.army.count==counts,"no duplication")
	var hp=b.wall_hp(adjacent)
	check(b.attack(u,adjacent) and not b.attack(u,adjacent) and l.aboard(u),"attack in place")
	check(hp==b.wall_hp(adjacent),"intact wall")
	cycle(b)
	if b.occupant(adjacent)>=0:b.units[b.occupant(adjacent)].p=b.at(12,7)
	check(not b.move(u,adjacent) and not b.move(u,b.at(9,5)),"linked section only")
	check(b.move(u,wall) and u.p==wall and h.p==wall and l.rider<0,"explicit crossing")
	var next=b.units[side*7+(2 if k!=2 else 1)]
	next.p=b.at(6,5)
	next.mp=2
	b.army.count[next.id]=1001
	check(b.move(next,l.foot) and next.mp>0,"second approaches")
	check(b.move(next,wall) and l.climber==next.id and l.progress==1000,"friendly wall allowed")
	cycle(b)
	check(l.aboard(next) and b.occupant(wall)==u.id and b.occupant(l.foot)==next.id,"separate allies")
	check(not b.move(next,wall),"no overwrite")
	cycle(b)
	check(not b.move(next,wall) and not b.move(u,l.foot),"no swapping through ladder")
	check(b.move(next,b.at(7,6)) and l.rider<0 and l.raised,"voluntary descent")
	for team in 2:
		for kind in 7:
			var v=b.units.get(team*7+kind)
			if not v:continue
			check(b.can_enter(v,l.foot,b.at(6,5))==(team==side and kind<4),"outside admission")

func specials(side):
	for mode in ["ai","fallen","collapse","vacant","kill","rout"]:
		var a=army(1000,side)
		var b=a[0];var l=a[1];var u=a[2];var h=a[3];var wall=a[4]
		var guard=b.units[(1-side)*7+3]
		if mode in ["kill","vacant"]:guard.p=wall
		check(b.move(u,wall) and l.aboard(u),"post "+mode)
		match mode:
			"ai":
				cycle(b)
				b.brain.step(b)
				check(u.p==wall and l.rider<0 and b.trace_actor==u.id,"AI makes move")
			"fallen":
				b.hurt(u.id,1000)
				check(l.rider<0 and l.raised and h.bound<0,"defeat releases")
			"rout":
				b.shift(u,-180)
				check(l.rider<0 and l.raised,"rout releases")
			"collapse":
				var siege=b.units[side*7+6]
				siege.p=b.at(5,5)
				b.forts[wall]=1
				check(b.attack(siege,wall) and not l.present and l.rider<0 and u.p==l.foot,"broken anchor")
			"vacant":
				b.finish()
				check(b.move(guard,b.at(9,5)) and l.aboard(u),"vacating")
				b.finish()
				check(b.occupant(wall)<0 and l.aboard(u),"no auto-cross")
			"kill":
				b.army.count[guard.id]=1
				check(b.attack(u,wall) and b.occupant(wall)<0 and l.aboard(u),"kill stays")
				cycle(b)
				check(l.aboard(u) and u.mp>0 and b.active(u),"attack refreshed")

func _initialize():
	seed(5363)
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	for side in 2:
		for k in 4:post(side,k)
		specials(side)
	print("DECK checks=",checks," failed=",failed)
	quit(int(failed>0))
