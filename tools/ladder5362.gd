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
	spec.ticket=5362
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

func contest(side,kind):
	var a=army(3000,side,kind)
	var b=a[0];var l=a[1];var u=a[2];var h=a[3];var top=a[4]
	var g=b.units[(1-side)*7+3]
	g.p=top
	b.army.count[g.id]=12000
	var hp=b.wall_hp(top)
	check(l.can_climb(b,u,top) and top in b.reach(u),"contested highlight")
	check(not b.attack(u,top) and b.move(u,top),"first click starts")
	for wave in [1,2,3]:
		check((l.progress==wave*1000 if wave<3 else l.rider==u.id) and l.remaining(b)==3-wave and b.active(u) and h.done,"retains attack")
		check(u.p==l.foot and b.occupant(top)==g.id and b.reach(u).size()==1,"separate positions")
		check(not b.move(u,top) and not b.move(u,b.at(7,6)),"stationary")
		if wave==3:
			check(l.aboard(u) and l.climber<0,"at platform")
			b.army.count[g.id]=1
		var n=b.army.count[g.id]
		check(b.target(u,top)=="攻击","unit over wall")
		check(b.attack(u,top) and b.army.count[g.id]<n,"damage")
		check(b.wall_hp(top)==hp and u.done and not b.attack(u,top),"no extra attack")
		if wave<3:
			b.finish()
			check(b.active(g) and not l.can_climb(b,g,top) and not b.move(g,l.foot),"defender cannot descend")
			b.finish()
	check(l.aboard(u) and l.aboard(h) and b.companion(u)==h.id and l.climber<0 and u.done,"hold on kill")
	check(not b.attack(u,b.at(8,6)),"landing does not reset")
	b.finish()
	b.finish()
	check(b.active(u) and b.target(u,b.at(8,6))=="攻击","fight along wall")
	check(b.move(u,top) and b.move(u,b.at(9,5)),"cross then exit into city")
	check(b.target(u,top)=="" and b.can_enter(u,top),"stairs not breach")

func walls(side):
	for defending in [false,true]:
		for k in 7:
			var a=army(1000,side)
			var b=a[0];var l=a[1];var top=a[4]
			var team=1-side if defending else side
			var v=b.units[team*7+k]
			l.raised=true
			l.bound=-1
			l.top=top
			if defending:b.finish()
			a[2].p=b.at(2,4)
			a[3].p=a[2].p
			v.p=l.foot
			var allowed=k in [0,1,2,3] and not defending
			check(l.can_climb(b,v,top)==allowed,"ladder eligibility")
			check(not b.can_enter(v,top),"outside stairs forbidden")
			if not allowed:check(not b.move(v,top),"cannot borrow ladder")
			v.p=b.at(9,5)
			var stairs=k not in [4,5]
			check(b.can_enter(v,top)==stairs and (top in b.reach(v))==stairs,"stairs "+str([side,defending,k]))
			check(b.move(v,top)==stairs,"real wall move")
			if stairs:
				check(not b.can_enter(v,l.foot),"no outside exit")
				check(b.can_enter(v,b.gate),"along rampart")
				check(b.can_enter(v,b.at(9,5)),"inside exit")

func special(side):
	for mode in ["vacate","hero","empty","ai","friendly"]:
		var a=army(1000,side)
		var b=a[0];var l=a[1];var u=a[2];var top=a[4]
		var guard=b.units[(1-side)*7+3]
		if mode=="friendly":
			b.units[side*7+2].p=top
			check(not b.move(u,top),"friendly blocks")
			continue
		if mode=="hero":
			guard=b.units[15+(1-side)*3]
			guard.hp=1
		if mode!="empty":guard.p=top
		check(b.move(u,top),"start "+mode)
		match mode:
			"hero":
				check(b.target(u,top)=="伤将" and b.attack(u,top) and l.aboard(u),"officer at exit")
			"vacate":
				b.finish()
				check(b.move(guard,b.at(9,5)) and l.aboard(u) and u.done,"stay after withdrawal")
			"empty":
				check(b.active(u) and l.aboard(u) and b.attack(u,b.at(8,6)) and u.done,"attack after arrival")
			"ai":
				var n=b.army.count[guard.id]
				b.brain.step(b)
				check(u.done and b.army.count[guard.id]<n,"AI attacks guard")

func siege_line(side):
	var a=army(3000,side)
	var b=a[0];var l=a[1];var u=a[2];var top=a[4]
	var guard=b.units[(1-side)*7+3]
	var hero=b.units[15+(1-side)*3]
	guard.p=top
	hero.p=top
	hero.hp=1
	b.bind_at(hero)
	b.army.count[guard.id]=1
	check(b.move(u,top),"occupied by guard and officer")
	for wave in 2:
		b.finish()
		b.finish()
	check(l.remaining(b)==0 and b.active(u) and u.p==l.foot,"completed and contested")
	check(b.target(u,top)=="攻击" and b.attack(u,top) and not b.units.has(guard.id),"guard first")
	check(b.occupant(top,true)==hero.id and u.p==l.foot and u.done,"officer still there")
	b.finish()
	b.finish()
	check(l.remaining(b)==0 and l.rider==u.id and b.active(u),"progress retained next turn")
	check(b.target(u,top)=="伤将" and b.attack(u,top) and l.aboard(u) and u.done,"officer cleared last")

func _initialize():
	seed(5362)
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	for side in 2:
		for kind in 4:contest(side,kind)
		walls(side)
		special(side)
		siege_line(side)
	print("LIP checks=",checks," failed=",failed)
	quit(int(failed>0))
