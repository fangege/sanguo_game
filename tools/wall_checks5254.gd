extends SceneTree
# Run on the exported game using an isolated save directory.
const Board=preload("res://game/hex/board.gd")
const UI=preload("res://game/hex/ui.gd")
var checks=0
var failed=0
var s
func verify(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func _initialize():run.call_deferred()

func walkway(level,trial,k):
	var req=s.encounter.build(s,trial)
	req.city_level=level
	var b=Board.new(req)
	var side=1-b.army.attacker
	b.phase=side
	b.begin()
	var u=b.units[side*7+k]
	var other=b.units[side*7+(6 if k==3 else 3)]
	other.p=b.at(12,8)
	var hero=b.units[15+side*3]
	var start=b.at(8,0)
	u.p=start+Vector2i.RIGHT
	hero.p=u.p
	b.bind_at(hero)
	verify(b.move(u,start) and b.companion(u)==hero.id,"enter from interior")
	verify(not b.can_enter(hero,b.at(8,1)),"no solo officer")
	for i in [2,4,6,8]:
		b.begin()
		var p=b.at(8,i)
		verify(b.move(u,p) and u.mp==0 and b.prev.get(p)==b.at(8,i-1),"continuous walk "+str(i))
		verify(hero.p==p and b.companion(u)==hero.id and b.radius(u)==(4 if k==3 else 5),"escort/range")
		verify(not b.can_enter(u,p-Vector2i.RIGHT),"no jumping out")
	b.begin()
	verify(b.move(u,u.p+Vector2i.RIGHT) and hero.p==u.p and not b.high_bow(u),"descend to city")
	for p in b.forts:
		var outer=p-Vector2i.RIGHT
		var inner=p+Vector2i.RIGHT
		verify(not b.can_enter(u,p,outer) and b.can_enter(u,p,inner),"one way access")
		verify(b.can_enter(u,inner,p) and not b.can_enter(u,outer,p),"exit inward only")
		for idx in [0,1,2,4,5]:
			verify(not b.can_enter(b.units[7*side+idx],p,inner),"no melee access")
		for idx in [3,6]:
			var attacker=b.units[b.army.attacker*7+idx]
			verify(not b.can_enter(attacker,p,outer) and not b.can_enter(attacker,p,inner),"no attacker")
	# An occupied wall tile can be swapped with a legal neighbour, not crossed.
	var p=b.at(8,3)
	var q=b.gate
	u.p=p
	hero.p=p
	other.p=q
	b.begin()
	verify(q not in b.reach(u) and b.at(8,5) not in b.reach(u),"no passing through")
	verify(b.move(u,q) and other.p==p and hero.p==q and other.mp==1,"wall exchange")
	b.begin()
	other.p=q-Vector2i.RIGHT
	verify(not b.swap_plan(u,other.p).has("other"),"no exterior swap")
	other.p=b.at(12,8)
	u.p=p
	hero.p=p
	b.forts[q]=0
	b.land[q]="缺口"
	verify(not b.can_enter(u,q,p) and not b.can_enter(u,p,q),"gap not stair")
	verify(q not in b.reach(u) and b.at(8,5) not in b.reach(u),"gap breaks route")
	u.p=q
	hero.p=q
	b.begin()
	verify(not b.high_bow(u) and not b.can_enter(u,p),"no bonus in gap")
	# A wall can only be regained by first reaching an interior cell.
	var reachable=b.reach(u)
	for dest in reachable:
		if b.on_wall(dest):verify(b.column(b.prev[dest])>b.WALL_X,"no step from breach")
	var foe=b.units[7*b.army.attacker+3]
	foe.p=b.at(6,3)
	u.p=p
	hero.p=p
	b.phase=b.army.attacker
	b.begin()
	verify(b.bow_cover(foe,p)==30 and b.target(foe,p)=="攻击","archer suppression")
	var stone=b.units[7*b.army.attacker+6]
	stone.p=b.at(5,3)
	b.forts[p]=1
	verify(b.target(stone,p)=="破墙" and b.attack(stone,p),"siege weapon hits wall")
	verify(not b.on_wall(p) and b.land[p]=="缺口" and not b.high_bow(u) and hero.p==p,"collapse")

func flank(tier,k):
	seed(5253)
	var req=s.encounter.build(s,3)
	req.difficulty=tier
	req.groups[1].mix[6 if k==3 else 3]=0
	var b=Board.new(req)
	var u=b.units[7+k]
	# Isolate the flank target. A second in-range catapult otherwise draws
	# counter-battery fire from the hard AI before it shoots the shield unit.
	if k==6:b.units[6].p=b.at(0,4)
	var inv=b.units[1]
	var y=8 if k==3 else 0
	inv.p=b.at(7,y)
	var wall=b.at(8,y)
	var origin=u.p
	var shots=0
	var moves=0
	var strikes=0
	var first=0
	for i in 200:
		if b.turn>3 or b.winner>=0:break
		if b.phase==0:
			if inv.id in b.units and b.attack(inv,wall):strikes+=1
			b.finish()
		else:
			var old=u.p
			b.trace_actor=-1
			b.brain.step(b)
			if u.p!=old:moves+=1
			if b.trace_actor==u.id and b.trace and b.trace[-1]==inv.p:
				if not first:first=b.turn
				shots+=1
	print("FLANK tier=",tier," type=",k," strikes=",strikes," moves=",moves," shots=",shots," first=",first," from=",origin," to=",u.p)
	verify(strikes>0 and moves>0 and shots>0 and b.on_wall(u.p),"redeploy "+str(tier)+"/"+str(k))
	verify(first==(1 if k==3 else 2),"no catapult launch after moving")

func ui_test(theme,level):
	var ui=UI.new()
	root.add_child(ui.field)
	ui.themes.current=theme
	var req=s.encounter.build(s,4)
	req.city_level=level
	ui.start(req,Vector2.ZERO)
	var b=ui.b
	b.phase=0
	b.begin()
	var stage=ui.scene.stage
	var u=b.units[3]
	for p in b.forts:
		ui.pointer=stage.canvas(ui.path_point(p))
		verify(ui.siege_pick(stage)==p,"pick "+theme+" "+str(level)+" "+str(p))
	ui.select(u.id)
	var p=b.gate
	verify(p in ui.area and "沿墙" in ui.display_state(u,p,true).hint,"along wall hint")
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.pressed=true
	e.position=stage.canvas(ui.path_point(p))
	ui.input(e,[])
	verify(u.p==p and ui.scene.action=="行军" and ui.scene.cells.size()==3,"mouse to gate "+theme)
	if u.p==p:
		for f in [.1,.25,.5,.75,.9,1.1]:
			ui.scene.age=ui.scene.duration*f
			stage.update_units(ui.scene)
			var pos=stage.bodies[3][0].position
			verify(pos.y>=stage.deck(p).y-.05,"no dip through wall")
		verify(stage.bodies[3][0].position.distance_to(stage.walk_point(p,b.forts))<.05,"gate arrival")
		stage.close_up(stage.walk_point(p,b.forts))
		ui.pointer=stage.canvas(ui.path_point(p))
		verify(ui.siege_pick(stage)==p,"close-up pick")
	ui.field.free()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("shu","228")
	s=g.sim
	for k in [3,6]:
		for t in [3,4]:
			for level in range(1,6):walkway(level,t,k)
		for tier in 3:flank(tier,k)
	for theme in ["jade","hero","ink"]:
		for level in range(1,6):
			ui_test(theme,level)
			await process_frame
	print("CHECKS ",checks-failed,"/",checks)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
