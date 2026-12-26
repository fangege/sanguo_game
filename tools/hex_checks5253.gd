extends SceneTree
# Run with Godot 4.8 --headless --main-pack <exe> --script <absolute path>.
const Board=preload("res://game/hex/board.gd")
const UI=preload("res://game/hex/ui.gd")
var s
var checks=0
var failed=0
func verify(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func _initialize():run.call_deferred()

func field():
	var b=Board.new(s.encounter.build(s,1))
	for p in b.land:b.land[p]="平原"
	return b

func contact(k):
	for defender in 7:
		var b=field()
		var u=b.units[k]
		var v=b.units[7+defender]
		var m=b.units[0]
		u.p=b.at(5,4)
		v.p=b.at(6,4)
		m.p=b.at(7,4)
		b.army.count[m.id]=b.army.count[k]
		var row=b.preview(u,v.p)
		verify(row.size()==3 and row[1]==b.preview(m,v.p)[1],"militia parity %d/%d"%[k,defender])
		var before=b.army.count.duplicate()
		verify(b.attack(u,v.p),"execute close attack")
		verify(before[v.id]-b.army.count[v.id]==row[1] and before[k]-b.army.count[k]==row[2],"losses")
		verify(u.done and u.k==k and b.weapon(u,v.p)=="短兵","identity")
	var b=field()
	var u=b.units[k]
	u.p=b.at(3,4)
	var v=b.units[8]
	var r=3 if k==3 else 4
	v.p=b.at(3+r,4)
	verify(b.radius(u)==r and b.target(u,v.p)=="攻击" and b.preview(u,v.p)[2]==0,"field boundary")
	v.p+=Vector2i.RIGHT
	verify(not b.target(u,v.p),"out of range")
	u.effects["迷阵"]={"range_loss":1}
	verify(b.radius(u)==r-1,"range debuff")
	u.effects.clear()
	v.p=b.at(6,4)
	b.land[b.at(5,4)]="树林"
	verify((b.target(u,v.p)!="")==(k==6),"blocked line")
	b.land[b.at(5,4)]="平原"
	verify(b.move(u,b.at(4,4)),"walk")
	verify((b.target(u,v.p)!="")==(k==3),"moving engine cannot launch")
	v.p=b.at(5,4)
	verify(b.target(u,v.p)=="攻击","contact after move")
	v.p=b.at(10,4)
	b.units[18].p=b.at(5,4)
	verify(b.target(u,b.at(5,4))=="伤将" and b.weapon(u,b.at(5,4))=="短兵","officer contact")
	verify(b.radius(b.units[15])==2,"officer range unchanged")

func platforms(trial,level,k):
	var req=s.encounter.build(s,trial)
	req.city_level=level
	var b=Board.new(req)
	var side=1-b.army.attacker
	b.phase=side
	b.begin()
	var u=b.units[side*7+k]
	var p=u.p
	var base=3 if k==3 else 4
	var enemy=b.units[b.army.attacker*7]
	enemy.p=p-Vector2i(base+1,0)
	verify(b.high_bow(u) and b.radius(u)==base+1 and b.target(u,enemy.p)=="攻击","deck boundary")
	enemy.p-=Vector2i.RIGHT
	verify(not b.target(u,enemy.p),"outside deck reach")
	var q=p+Vector2i.RIGHT
	verify(q in b.reach(u) and not b.move(u,p-Vector2i.RIGHT),"no outside exit")
	verify(b.move(u,q) and b.radius(u)==base and u.mp==1,"descend")
	verify(b.move(u,q+Vector2i.RIGHT) and u.mp==0,"interior step")
	var h=b.units[15+side*3+(0 if k==3 else 2)]
	verify(b.companion(u)==h.id,"joined officer")
	b.begin()
	verify(p in b.reach(u) and b.move(u,p) and b.prev[p]==q,"two step ascent")
	verify(b.companion(u)==h.id and h.p==p and b.radius(u)==base+1,"attached officer")
	b.begin()
	verify(not b.move(h,p-Vector2i.RIGHT) and not b.charge_origin(h),"wall restrictions")
	verify(b.move(u,q) and h.p==q and b.move(u,p) and u.mp==0,"round trip")
	b.forts[p]=0
	b.land[p]="缺口"
	verify(b.radius(u)==base and not b.high_bow(u),"broken platform")
	b=Board.new(req)
	b.phase=side
	b.begin()
	u=b.units[side*7+k]
	u.p=q
	var ally=b.units[side*7+1]
	ally.p=p+Vector2i(1,-1)
	verify(not b.can_enter(ally,p) and not b.can_enter(u,b.gate),"wrong unit or non-adjacent gate")
	var other=b.units[side*7+(6 if k==3 else 3)]
	other.p=p
	verify(p not in b.reach(u) and b.move(u,p) and other.p==q,"friendly exchange")
	verify(b.radius(u)==base+1 and b.radius(other)==(4 if k==3 else 3),"swap bonus")
	b.phase=1-side
	b.begin()
	var invader=b.units[b.phase*7+k]
	invader.p=p-Vector2i.RIGHT
	verify(not b.can_enter(invader,p) and p not in b.reach(invader),"no scaling")
	invader.p=q
	verify(not b.can_enter(invader,p),"no captured intact platform")

func attack_view(theme,k,d):
	var ui=UI.new()
	root.add_child(ui.field)
	ui.themes.current=theme
	ui.start(s.encounter.build(s,1),Vector2.ZERO)
	var b=ui.b
	var u=b.units[k]
	var v=b.units[8]
	u.p=b.at(4,4)
	v.p=b.at(4+d,4)
	for p in b.land:b.land[p]="平原"
	ui.sound.level=2
	var saved=ui.scene.snapshot()
	verify(b.attack(u,v.p),"attack "+theme)
	ui.animate_order(saved)
	var sc=ui.scene
	var expected="短兵" if d==1 else ("投石" if k==6 else "射箭")
	verify(sc.action==expected,"action "+theme)
	if d==1:
		verify(is_equal_approx(sc.duration,.8) and is_equal_approx(sc.impact,.48),"timing")
		verify(ui.sound.cues.any(func(x):return x[1]==7) and not ui.sound.cues.any(func(x):return x[1] in [3,10,11,14]),"contact cue")
	var st=sc.stage
	for f in [.12,.34,.48,.72,1.1]:
		sc.age=sc.duration*f
		st.update_units(sc)
		if d==1:
			verify(not st.shots.any(func(x):return x.visible),"no missiles "+theme)
			if k in st.medium:
				verify(k in st.crews and st.crews[k].visible==sc.active() and st.medium[k].visible!=sc.active(),"crew pose "+theme)
		elif f==.34:verify(st.shots.any(func(x):return x.visible),"missile "+theme)
	ui.field.free()

func wall_hits(k):
	var b=Board.new(s.encounter.build(s,3))
	var u=b.units[k]
	var hero=b.units[17]
	var p=b.gate
	hero.p=p-Vector2i.RIGHT
	u.p=hero.p
	b.bind_at(hero)
	verify(b.fire_support(u) and b.target(u,p)=="破墙","fire passive")
	var scene=load("res://game/hex/scene.gd").new()
	scene.reset(b)
	b.forts[p]=1
	var before=scene.snapshot()
	verify(b.attack(u,p) and b.wall_hp(p)==0,"gate break")
	scene.animate(before)
	verify(scene.action==("投石" if k==6 else "射箭"),"contact must not replace siege weapon")
	var req=s.encounter.build(s,3)
	req.city_kind="gate"
	b=Board.new(req)
	verify(b.radius(b.units[14])==2,"fort range unchanged")

func click(ui,pos,button):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.position=pos
	e.pressed=true
	ui.input(e,[])
	ui.scene.tick(2.)
	ui.scene.stage.update_units(ui.scene)

func wall_input(theme):
	var ui=UI.new()
	root.add_child(ui.field)
	ui.themes.current=theme
	ui.start(s.encounter.build(s,4),Vector2.ZERO)
	var b=ui.b
	b.phase=0
	b.begin()
	var stage=ui.scene.stage
	for k in [3,6]:
		var u=b.units[k]
		var p=u.p
		var q=p+Vector2i.RIGHT
		var face=stage.canvas(stage.terrain.project(stage.terrain.place(p)+stage.deck(p)+Vector3.UP*1.1))
		click(ui,face,MOUSE_BUTTON_LEFT)
		verify(ui.selected==k and q in ui.area,"select wall "+theme+str(k))
		verify("下城" in ui.display_state(u,q,true).hint,"exit hint")
		click(ui,ui.point(q),MOUSE_BUTTON_RIGHT)
		verify(u.p==q and p in ui.area,"right click exit "+theme+str(k))
		verify("登墙" in ui.display_state(u,p,true).hint,"entry hint")
		click(ui,face,MOUSE_BUTTON_RIGHT)
		verify(u.p==p and u.mp==0,"right click return "+theme+str(k))
	ui.field.free()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("shu","228")
	s=g.sim
	seed(5253)
	for k in [3,6]:
		contact(k)
		wall_hits(k)
		for trial in [3,4]:
			for level in range(1,6):platforms(trial,level,k)
		for theme in ["jade","ink","hero"]:
			for d in [1,2]:attack_view(theme,k,d)
			await process_frame
	for theme in ["jade","ink","hero"]:wall_input(theme)
	print("CHECKS ",checks-failed,"/",checks)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
