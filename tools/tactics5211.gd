extends SceneTree
const Board=preload("res://game/hex/board.gd")
var checks=0
var failures=0

func _initialize():
	run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.difficulty=1
	g.battles.open(g,"hex",3)
	var ui=g.rts
	var b=ui.b
	var snapshot=b.units.duplicate(true)
	var rng=b.arts.rng.state
	for value in [2,0,1]:
		var event=InputEventMouseButton.new()
		event.position=ui.AI_TAG.get_center()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=true
		ui.input(event,[[ui.AI_TAG,"切换难度"]])
		check(b.brain.level(b)==value and ui.samples.all(func(s):return s.difficulty==value),"switch practice")
		check(ui.b==b and b.units==snapshot and b.arts.rng.state==rng and g.difficulty==1,"keep position and campaign")
		check(not b.brain.orders.description(b).is_empty(),"description")
	ui.trial=false
	ui.command("切换难度")
	check(b.brain.level(b)==1,"no campaign switch")
	ui.trial=true
	for index in [2,3]:siege(ui.samples[index].duplicate(true))
	field(ui.samples[0].duplicate(true))
	print("TACTICS5211 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))

func siege(req):
	req.difficulty=3
	var b=Board.new(req)
	var a=b.army.attacker
	var d=1-a
	var orders=b.brain.orders
	check(b.brain.level(b)==2,"fourth strategic level")
	var gun=b.units[7*a+6]
	var bow=b.units[7*d+3]
	var shield=b.units[7*a+1]
	var cavalry=b.units[7*a+4]
	check(orders.priority(b,cavalry,0)>orders.priority(b,shield,0),"cavalry leads")
	check(orders.priority(b,shield,1)>orders.priority(b,cavalry,1),"infantry leads")
	check(orders.gun_goal(b,1)==b.gate and orders.gun_goal(b,2)==b.gate,"coordinate with archers")
	var unsupported=Board.new(req)
	unsupported.units.erase(7*a+3)
	check(orders.gun_goal(unsupported,2)==bow.p,"suppress when archers unavailable")
	b.forts[b.gate]-=1
	check(orders.gun_goal(b,2)==b.gate,"complete damaged gate")
	shield.p=b.gate
	b.forts[b.gate]=0
	b.land[b.gate]="缺口"
	check(orders.reserve(b,1)<0 and orders.reserve(b,2)>=0,"release timing")
	var guard=b.units[7*d+1]
	check(orders.post(b,guard,1,b.gate)==b.at(9,4) and orders.post(b,guard,2,b.gate)==b.at(10,4),"defence depth")
	for id in b.units.keys():
		if id not in [shield.id,cavalry.id,gun.id]:b.units.erase(id)
	cavalry.p=b.at(7,4)
	b.army.count[shield.id]=10
	b.begin()
	cavalry.mp=0
	check(not orders.rotate(b),"swap requires MP")
	b.begin()
	check(orders.rotate(b) and cavalry.p==b.gate and shield.p==b.at(7,4),"relieve damaged front")
	check(not orders.rotate(b),"no instant reversal")
	cavalry.p=b.at(10,4)
	b.begin()
	b.brain.step(b)
	check(b.winner==a and b.reason=="占领主城","capture first")

func field(req):
	var b=Board.new(req)
	for id in b.units.keys():
		if id not in [1,4,8,10]:b.units.erase(id)
	for p in b.land:b.land[p]="平原"
	var horse=b.units[4]
	var shield=b.units[1]
	var bow=b.units[10]
	var foe=b.units[8]
	horse.p=b.at(3,4)
	shield.p=b.at(2,3)
	bow.p=b.at(7,2)
	foe.p=b.at(6,5)
	var orders=b.brain.orders
	check(orders.priority(b,horse,0)>orders.priority(b,shield,0),"field rush")
	check(orders.priority(b,horse,1)<orders.priority(b,shield,1),"field line")
	check(orders.flank(b,horse,b.reach(horse),foe.p)==bow.p,"open flank")
	horse.mp=0
	check(orders.flank(b,horse,b.reach(horse),foe.p)==foe.p,"inaccessible flank")
