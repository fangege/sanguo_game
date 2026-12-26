extends SceneTree
# Load the embedded Windows pack with a fresh XDG_DATA_HOME.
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

func gate_rules(trial,level):
	var req=s.encounter.build(s,trial)
	req.city_level=level
	var b=Board.new(req)
	var side=1-b.army.attacker
	b.phase=side
	b.begin()
	var u=b.units[7*side+1]
	var top=b.units[7*side+6]
	var enemy=b.units[7*b.army.attacker+4]
	top.p=b.gate
	var mouth=b.inner_door()
	var hp=b.forts.duplicate()
	for p in b.door_exits(mouth):
		u.mp=1
		verify(p not in b.reach(u),"cannot pass with one point")
		u.mp=2
		verify(b.reach(u).get(p)==2 and b.gate not in b.reach(u),"floor traversal")
		verify(p not in b.movement(u,{},true),"charge must not use door")
		verify(b.move(u,p) and u.mp==0 and b.prev[p]==mouth,"exit")
		u.mp=2
		verify(b.move(u,mouth) and u.mp==0,"reentry")
		verify(b.occupant(b.gate)==top.id and b.forts==hp and not b.breached(),"top isolated")
	var outside=b.at(7,4)
	enemy.p=outside
	u.mp=4
	verify(outside not in b.reach(u),"occupied exit")
	b.phase=b.army.attacker
	b.begin()
	u.p=b.at(11,8)
	verify(mouth not in b.reach(enemy) and b.gate not in b.reach(enemy),"attackers denied")
	verify(b.target(enemy,b.gate)=="破墙","normal siege target")
	b.phase=side
	b.begin()
	enemy.p=b.at(3,3)
	u.p=mouth
	var h=b.units[15+3*side]
	h.p=u.p
	b.bind_at(h)
	verify(b.move(u,outside) and h.p==outside and b.companion(u)==h.id,"escort travels with player")
	b.forts[b.gate]=0
	b.land[b.gate]="缺口"
	u.mp=2
	verify(mouth not in b.reach(u),"occupied broken doorway")
	top.p=b.at(b.WALL_X,6)
	verify(b.reach(u).get(mouth)==2 and b.prev[mouth]==b.gate,"breach uses ground")
	b.phase=b.army.attacker
	b.begin()
	enemy.p=b.at(7,3)
	verify(b.gate in b.reach(enemy),"attackers can use real breach")

func arrow_rules():
	var b=Board.new(s.encounter.build(s,3))
	b.phase=1
	b.begin()
	var ar=b.units[10]
	var v=b.units[1]
	ar.p=b.at(9,3)
	v.p=b.at(7,3)
	var before=b.forts.duplicate()
	verify(b.screened(ar.p,v.p) and b.bow_cover(ar,v.p)==30,"outgoing penalty")
	var row=b.preview(ar,v.p)
	verify(row and row[0]=="攻击" and row[2]==0,"outgoing bow")
	var engine=b.units[13]
	engine.p=b.at(9,2)
	verify(not b.target(engine,v.p),"no through-wall stone")
	var target=b.units[15]
	target.p=v.p
	v.p=b.at(3,4)
	verify(not b.target(ar,target.p),"no sheltered officer exploit")
	v.p=target.p
	var p=b.at(8,3)
	b.forts[p]=0
	b.land[p]="缺口"
	verify(b.bow_cover(ar,v.p)==0 and b.preview(ar,v.p)[1]>row[1],"no penalty via breach")
	b.forts=before.duplicate()
	b.land[p]="城墙"
	verify(b.attack(ar,v.p) and b.forts==before,"no structural damage")
	b.phase=0
	b.begin()
	var bow=b.units[3]
	bow.p=b.at(7,2)
	verify(b.bow_cover(bow,ar.p)==50,"incoming cover")
	ar.p=b.at(b.WALL_X,2)
	verify(b.bow_cover(bow,ar.p)==30 and b.bow_cover(ar,bow.p)==0,"wall top")

func play_case(tier,kind,level=3,trial=3,y=4,x=7):
	seed(5253)
	var req=s.encounter.build(s,trial)
	req.difficulty=tier
	req.city_level=level
	var home=1 if trial==3 else 0
	var away=1-home
	if kind!="ranged":
		req.groups[home].mix[3]=0
		req.groups[home].mix[6]=0
	if kind=="last":req.groups[home].mix=[0,900,0,0,0,0,0]
	var b=Board.new(req)
	var k=6 if kind=="artillery" else 3
	var u=b.units[away*7+k]
	u.p=b.at(x,y)
	if kind=="ambush":b.units[away*7+2].p=b.at(7,3)
	if kind=="breach":
		var gap=b.at(8,5)
		b.forts[gap]=0
		b.land[gap]="缺口"
	var shots=0
	var back=0
	var steps=0
	var first=b.army.total(home)
	var risk=false
	var dispatched={}
	var reserve_ok=true
	while b.winner<0 and b.turn<=5 and steps<400:
		steps+=1
		if b.phase==away:
			if u.id in b.units:
				var value=0
				var goal=b.VOID
				for v in b.units.values():
					if v.s!=home or v.k>=7:continue
					var row=b.preview(u,v.p)
					if row and row[0]=="攻击" and row[1]>value:
						value=row[1]
						goal=v.p
				if kind=="artillery" and value==0:
					goal=b.at(8,2)
					value=1
				if value and b.attack(u,goal):shots+=1
			b.finish()
		else:
			var old=b.army.count[u.id]
			b.brain.step(b)
			if old>b.army.count[u.id]:back+=1
			var outside=0
			for v in b.units.values():
				if v.s!=home or b.column(v.p)>=b.WALL_X:continue
				if v.k==7:risk=true
				if v.k<7:
					dispatched[v.id]=true
					outside+=1
			if outside>1 or (outside and b.brain.orders.reserve_count(b,home)<1):reserve_ok=false
	var left=b.army.count[u.id]
	print("CASE ",x,",",y," ",tier," ",kind," lv=",level," home=",home," shots=",shots," losses=",first-b.army.total(home)," left=",left," reply=",back," raids=",dispatched.keys())
	verify(steps<400 and reserve_ok and not risk,"reserve and officer safety")
	if kind=="flank":verify(left<800,"unanswered flank")
	elif kind=="isolated":
		verify(left<800 and back>0,"counter idle archers")
		verify(dispatched.has(home*7+4) or dispatched.has(home*7+5),"cavalry intercept")
	elif kind=="ranged":verify(left<800 and not dispatched,"ranged reply first")
	elif kind=="artillery":verify(shots>0 and left<100,"counter isolated catapult")
	elif kind=="ambush" or kind=="last":
		verify(not dispatched and shots<=2,"avoid trap or protect last guard")
	elif kind=="breach":verify(not dispatched,"keep reserve after breach")
	if kind!="breach":verify(not b.breached(),"exit does not breach")

func withdrawal(tier):
	var b=Board.new(s.encounter.build(s,3))
	b.phase=1
	b.begin()
	var u=b.units[11]
	u.p=b.at(7,3)
	b.units[8].p=b.at(11,4)
	b.units[3].p=b.at(7,4)
	b.units[2].p=b.at(7,2)
	b.units[1].p=b.at(7,5)
	verify(b.brain.orders.recall(b,tier) and b.column(u.p)>b.WALL_X,"recall ambush")
	verify(not b.brain.orders.sortie(b,tier),"no second sortie")

func door_input(theme):
	var ui=UI.new()
	root.add_child(ui.field)
	ui.themes.current=theme
	ui.start(s.encounter.build(s,4),Vector2.ZERO)
	var b=ui.b
	b.phase=0
	b.begin()
	var u=b.units[1]
	b.units[3].p=b.gate
	ui.select(u.id)
	var p=b.at(7,4)
	verify(p in ui.area and "出城" in ui.display_state(u,p,true).hint,"UI exit hint")
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.pressed=true
	e.position=ui.point(p)
	ui.input(e,[])
	verify(u.p==p and ui.scene.cells==[b.inner_door(),b.gate,p],"UI route "+theme)
	if u.p==p:
		var st=ui.scene.stage
		verify(st.travel_point(ui.scene,1,b.forts).is_equal_approx(st.terrain.place(b.gate)),"ground gate animation")
		ui.scene.age=ui.scene.duration*.5
		st.update_units(ui.scene)
		verify(st.bodies[3][0].position.y>st.bodies[1][0].position.y+1.,"stack heights")
	ui.field.free()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("shu","228")
	s=g.sim
	arrow_rules()
	for trial in [3,4]:
		for level in range(1,6):gate_rules(trial,level)
	for tier in 3:
		for kind in ["ranged","artillery","ambush","last","breach"]:play_case(tier,kind)
		for trial in [3,4]:
			for level in range(1,6):play_case(tier,"isolated",level,trial)
		for y in 9:
			for x in [6,7]:play_case(tier,"flank",3,3,y,x)
		withdrawal(tier)
	for theme in ["jade","ink","hero"]:
		door_input(theme)
		await process_frame
	print("CHECKS ",checks-failed,"/",checks)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
