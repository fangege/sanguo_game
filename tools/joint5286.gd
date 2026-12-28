extends SceneTree
const Board=preload("res://game/hex/board.gd")
var s
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		failures+=1

func setup(kind=1,distance=1,side=0,mode=1):
	var b=Board.new(s.encounter.build(s,mode))
	b.phase=side
	b.begin()
	var u=b.units[side*7+kind]
	var h=b.units.values().filter(func(a):return a.s==side and a.k==7)[0]
	var v=b.units[(1-side)*7+1]
	u.p=b.at(4,4)
	h.p=u.p
	v.p=b.at(4+distance,4)
	b.army.count[v.id]=4000
	b.bind_at(h)
	return [b,u,h,v]

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var ui=load("res://game/hex/ui.gd").new()
	for side in 2:
		for kind in 7:
			for d in [1,3] if kind in [3,6] else [1]:
				var f=setup(kind,d,side)
				var b=f[0];var u=f[1];var h=f[2];var v=f[3]
				ui.b=b
				var solo=b.damage(u,v)
				var support=b.damage(h,v)
				var expected=solo+support
				var before=b.army.count.duplicate()
				var row=b.preview(u,v.p)
				check(row[1]==expected and row==b.preview(u,v.p) and before==b.army.count and not h.done,"pure preview")
				check("合击" in ui.display_state(u,v.p,true).hint,"hover")
				check(b.brain.attacks(b,1).any(func(a):return a.id==u.id and a.p==v.p and a.hit==expected),"AI")
				check(b.attack(u,v.p) and h.done and not h.mp and u.done and h.bound==u.id,"spent once")
				check(before[v.id]-b.army.count[v.id]==expected and before[u.id]-b.army.count[u.id]==row[2],"damage and counter")
				check(not b.attack(h,v.p) and not b.attack(u,v.p),"no repeat")
				b.finish()
				b.finish()
				check(b.active(h) and h.mp>0 and b.joint_officer(u,"攻击")==h,"refresh")
				if not side and kind==1:print("SHIELD ",solo," + ",support," = ",expected," back ",row[2])
	ui.field.free()
	for state in ["spent","zero","unbound","away","hero_first","invalid","lethal","skill","exposed","wall","cover","moved"]:
		var f=setup(6 if state=="wall" else 3 if state=="cover" else 1,1,0,3 if state in ["wall","cover"] else 1)
		var b=f[0];var u=f[1];var h=f[2];var v=f[3]
		match state:
			"spent":b.hold(h,false)
			"zero":h.mp=0
			"unbound":h.bound=-1
			"away":h.p=b.at(3,4)
			"hero_first":check(b.attack(h,v.p),"hero first")
			"invalid":check(not b.attack(u,u.p) and b.active(h) and b.active(u),"invalid")
			"lethal":
				b.army.count[v.id]=b.damage(u,v)+1
				var row=b.preview(u,v.p)
				check(row[1]==b.army.count[v.id] and row[2]==0 and b.attack(u,v.p) and v.id not in b.units,"combined KO")
			"skill":
				var expected=b.damage(u,v)+b.damage(h,v)
				h.skill="斩将"
				check(b.preview(u,v.p)[1]==expected and b.attack(u,v.p) and not h.skill and not h.used,"no skill")
			"exposed":
				var enemy=b.units.values().filter(func(a):return a.k==7 and a.s==1)[0]
				enemy.p=b.at(4,3)
				var hit=b.officer_hit(u,enemy)+b.officer_hit(h,enemy)
				check(b.attack(u,enemy.p) and enemy.hp==100-hit and h.done,"exposed hero")
			"wall":
				v.p=b.at(9,4)
				check(b.attack(u,b.gate) and b.active(h) and h.mp>0,"structure")
			"cover":
				u.p=b.at(6,2);h.p=u.p
				var arch=b.units[10]
				arch.p=b.at(8,2)
				check(b.bow_cover(u,arch.p)==30 and b.preview(u,arch.p)[1]==b.damage(u,arch)+b.damage(h,arch,30),"cover")
			"moved":
				h.p=b.at(3,4);h.bound=-1
				check(b.move(h,u.p) and h.mp>0 and b.attack(u,v.p) and h.done,"move and join")
		if state in ["spent","zero","unbound","away","hero_first"]:
			check(b.preview(u,v.p)[1]==b.damage(u,v) and b.attack(u,v.p),state)
	print("JOINT checks=",checks," failed=",failures)
	quit(1 if failures else 0)
