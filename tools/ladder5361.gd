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
	spec.ticket=5361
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

func boundary(men,side,kind):
	var a=army(men,side,kind)
	var b=a[0];var l=a[1];var u=a[2];var h=a[3];var top=a[4]
	var count=b.army.count.duplicate()
	var expected=ceili(men/1000.)
	var fort=b.forts.duplicate()
	var view=Scene.new()
	view.reset(b)
	var saved=view.snapshot()
	check(l.rounds(men)==expected and l.can_climb(b,u,top),"forecast")
	check(b.move(u,top),"issue")
	for wave in range(1,expected):
		check(b.turn==wave and b.phase==side and l.climber==u.id and l.progress==wave*1000,"progress")
		check(l.remaining(b)==expected-wave and u.p==l.foot and h.p==l.foot,"foot")
		check(b.active(u) and not u.mp and h.done and b.occupant(top)==-1 and not b.trace,"locked")
		check(not b.move(u,top) and not b.move(h,b.at(7,6)) and not l.transfer(b,l.foot),"movement")
		var sim=Board.new(b.spec)
		sim.ladder.copy_from(l)
		check(sim.ladder.progress==l.progress and sim.ladder.used_turn==l.used_turn and sim.ladder.climber==u.id,"AI copy")
		sim.ladder.cancel()
		check(l.climber==u.id,"copy isolated")
		b.begin()
		check(l.progress==wave*1000 and b.active(u) and not u.mp and h.done,"duplicate begin")
		b.finish()
		check(b.phase!=side and l.progress==wave*1000 and u.p==l.foot,"defender phase")
		saved=view.snapshot()
		b.finish()
	check(l.rider==u.id and u.p==l.foot and h.p==l.foot and b.companion(u)==h.id and b.turn==expected,"arrival")
	check(b.active(u) and not u.mp and h.done and l.climber<0 and l.progress==0,"arrival permits attack")
	check(count==b.army.count and b.forts==fort and b.routed==[0,0],"intact")
	var elapsed=view.animate(saved)
	check(view.ascending and view.escort==h.id and elapsed>.64,"animation")
	b.finish()
	b.finish()
	check(b.active(u) and b.active(h),"released")
	if side==0:print("WAVE men=",men," turn=",expected," animation=",elapsed)
	b.end(side,"test")
	check(Protocol.valid(b.spec,b.result()),"result")

func interruptions():
	for cause in ["loss","heal","wipe","rout","hero","guard","wall","cancel","withdraw","timeout","second"]:
		var a=army(3000)
		var b=a[0];var l=a[1];var u=a[2];var h=a[3];var top=a[4]
		if cause=="timeout":b.limit=1
		check(b.move(u,top),"start "+cause)
		if cause=="cancel":
			b.hold(u,false)
			l.cancel()
			check(not b.move(u,top) and u.done and not u.mp and h.done and not l.progress,"no free action")
		b.finish()
		match cause:
			"loss":
				b.hurt(u.id,1100)
				check(l.remaining(b)==1 and u.p==l.foot,"loss shortens")
			"heal":
				b.hurt(u.id,1100)
				b.hurt(u.id,-350)
				check(l.remaining(b)==2,"heal increases")
			"wipe":b.hurt(u.id,3000)
			"rout":b.shift(u,-180)
			"hero":b.fallen(h)
			"guard":
				var guard=b.units[13]
				guard.p=b.at(8,6)
				check(b.move(guard,top),"enemy contests")
			"wall":
				var friend=b.units[6]
				friend.p=b.at(5,5)
				b.forts[top]=1
				b.phase=0
				friend.done=false
				friend.mp=2
				check(b.attack(friend,top) and not b.on_wall(top) and not l.present,"breach")
				b.phase=1
			"withdraw":
				b.lose(0,"主动撤退")
				check(l.climber<0 and Protocol.valid(b.spec,b.result()),"withdraw")
		b.finish()
		match cause:
			"loss":check(l.rider==u.id and u.p==l.foot and h.p==l.foot and b.army.count[u.id]==1900 and b.active(u),"survivors")
			"heal":check(u.p==l.foot and l.progress==2000,"updated survivors")
			"wipe","rout":
				check(l.climber<0 and not l.progress and h.bound<0 and l.raised,"interrupted")
				check(b.routed[0]==(3000 if cause=="rout" else 0),"ledger")
			"hero":
				b.finish()
				b.finish()
				check(l.aboard(u) and b.companion(u)<0,"lost commander")
			"guard":check(l.climber==u.id and l.progress==2000 and b.active(u),"contested")
			"wall","cancel":
				check(l.climber<0 and h.p==l.foot and u.p==l.foot and b.active(u),"no teleport")
			"timeout":check(b.winner==1 and l.climber<0 and Protocol.valid(b.spec,b.result()),"limit")
			"second":
				b.finish()
				b.finish()
				b.finish()
				b.finish()
				check(b.move(u,top) and b.move(u,b.at(9,5)),"clear top")
				var second=b.units[2]
				second.p=l.foot
				b.army.count[2]=1001
				check(b.move(second,top) and second.p==l.foot and l.progress==1000,"fresh progress")
				b.finish()
				b.finish()
				check(l.aboard(second) and b.occupant(top)<0,"next wave")

func autoplay():
	for side in 2:
		var a=army(3000,side)
		var b=a[0];var l=a[1];var u=a[2]
		b.spec.difficulty=2
		b.brain.step(b)
		check(l.climber==u.id and l.progress==1000,"AI started")
		for i in 2:
			b.finish()
			b.finish()
		check(l.aboard(u) and l.climber<0,"AI posted")

func _initialize():
	seed(5361)
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	for side in 2:
		for n in [1,999,1000,1001,1999,2000,2001,3000,3001,10000]:boundary(n,side,1)
		for k in [0,2,3]:boundary(3000,side,k)
	interruptions()
	autoplay()
	print("WAVES checks=",checks," failed=",failed)
	quit(int(failed>0))
