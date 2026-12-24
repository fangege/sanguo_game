extends SceneTree
const Board=preload("res://game/hex/board.gd")
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.battles.open(g,"hex",3)
	var ui=g.rts
	render_checks(ui)
	for index in [2,3]:
		var req=ui.samples[index].duplicate(true)
		for level in range(1,6):
			req.city_level=level
			req.ground=level%4
			req.ground_seed=5210
			req.waterway=true
			layout(req)
		req.erase("ground")
		req.city_level=4
		assault(req)
		flank(req)
		for tier in 3:
			autoplay(req,tier,1)
			autoplay(req,tier,4)
		for kind in ["port","gate"]:
			req.city_kind=kind
			var other=Board.new(req)
			check(not other.urban() and other.city in other.forts and not other.moat,"legacy outpost")
	check(not Board.new(ui.samples[0]).urban(),"field")
	print("SIEGE5210 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))

var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func layout(req):
	var b=Board.new(req)
	var a=b.army.attacker
	var d=1-a
	check(b.urban() and b.land.size()==117 and b.forts.size()==9 and b.platforms.size()==2,"layout")
	check(b.land.values().count("城内")==35 and b.land[b.city]=="主城","courtyard")
	check(b.land.values().count("护城河")==int(req.city_level>=4)*8,"moat level")
	for u in b.units.values():
		if u.s==a:check(b.column(u.p)<6,"outside spawn")
		elif u.k in [3,6]:check(u.p in b.platforms,"on platform")
		else:check(b.column(u.p)>8,"inside spawn")
		if u.title==req.governor:check(u.p==b.city,"governor")
	var unit=b.units[a*7+1]
	unit.p=b.at(5,4)
	unit.mp=100
	var reach=b.reach(unit)
	for p in reach:check(b.column(p)<8 and b.land[p]!="护城河","sealed line")
	if b.moat:
		check(b.at(6,4) in reach,"bridge")
		b.land[b.at(6,4)]="护城河"
		for p in b.reach(unit):check(b.column(p)<6,"no bypass")
		var hero=b.units[15+3*a]
		hero.mp=100
		for p in b.movement(hero,{},true):check(b.column(p)<6,"no charge bypass")
	b.phase=d
	b.begin()
	var bow=b.units[d*7+3]
	var top=bow.p
	check(b.move(bow,b.at(9,2)),"leave platform")
	var engine=b.units[d*7+6]
	engine.p=b.at(9,6)
	for u in b.units.values():
		if u.s==d:check(b.can_enter(u,top)==(u.k in [3,6]),"platform eligibility")
	check(b.move(bow,top),"remount")
	check(not b.can_enter(bow,b.at(7,2)),"no jumping off outer edge")
	var shield=b.units[7*d+1]
	shield.p=b.at(9,2)
	check(not b.move(shield,top),"no swap shortcut")
	var back=b.units[15+3*d]
	back.p=b.at(9,2)
	check(not b.can_enter(back,top),"no officer on deck")

func assault(req):
	var b=Board.new(req)
	var a=b.army.attacker
	var d=1-a
	var gun=b.units[a*7+6]
	gun.p=b.at(5,2)
	var top=b.platforms[0]
	var shield=b.units[a*7+1]
	var guard=b.units[d*7+3]
	var count=b.army.count[guard.id]
	var before=b.forts.duplicate()
	check(b.attack(gun,top),"precision bombardment")
	check(b.forts[top]<before[top] and b.army.count[guard.id]==count,"separate garrison")
	for p in before:
		if p!=top:check(b.forts[p]==before[p],"no splash")
	# A full gate is now cheaper than a single hit plus the detour to a tower.
	check(b.brain.entry(b)==b.gate,"prefer weak gate over shallow damage")
	b.begin()
	b.army.count[gun.id]=50
	check(b.attack(gun,top) and b.forts[top]>0,"second volley without a breach")
	check(b.brain.entry(b)==top,"focus damaged segment")
	gun.p=b.at(7,4)
	check(b.target(gun,b.at(9,4))=="","blocked line of fire")
	var hits=[]
	for k in 6:
		var u=b.units[a*7+k]
		var old=u.p
		u.p=b.at(7,4)
		b.army.count[u.id]=1000
		var row=b.preview(u,b.gate)
		hits.append(row[1] if row else 0)
		u.p=old
	check(hits[3]==0 and mini(hits[4],hits[5])>0 and hits.slice(0,3).min()>maxi(hits[4],hits[5]),"damage ratio")
	gun.p=b.at(5,2)
	b.begin()
	b.army.count[gun.id]=10000
	check(b.attack(gun,top) and b.breached() and b.wall_hp(b.gate)>0,"side breach")
	check(b.land[top]=="缺口" and not b.can_enter(shield,top),"occupied gap")
	b.hurt(guard.id,count)
	shield.p=b.at(7,2)
	check(b.move(shield,top) and b.move(shield,b.at(9,2)),"enter side gap")
	check(not b.can_enter(gun,b.city),"no gun capture")
	b.units[21].p=b.at(12,4)
	shield.p=b.at(10,4)
	b.begin()
	check(b.move(shield,b.city) and b.winner==a,"capture")
	var empty=Board.new(req)
	for id in empty.units.keys():
		if empty.units[id].s==d and empty.units[id].k==7:empty.units.erase(id)
	empty.check_rout(d)
	check(empty.winner<0,"officer loss still needs breach")
	empty.units[a*7+6].p=b.at(5,4)
	empty.army.count[a*7+6]=1000
	check(empty.attack(empty.units[a*7+6],empty.gate) and empty.winner==a and empty.surrendered,"surrender on breach")
	var zero=req.duplicate(true)
	zero.gate_hp=0
	var rubble=Board.new(zero)
	check(rubble.breached() and rubble.land.values().count("缺口")==9,"zero wall")

func autoplay(source,tier,multiplier):
	var req=source.duplicate(true)
	req.difficulty=tier
	req.practice=false
	req.ticket=5210
	var side=int(req.defending)
	for group in req.groups:
		if group.side==side:
			for k in 7:group.mix[k]*=multiplier
	var b=Board.new(req)
	b.arts.rng.seed=5210
	var first=0
	var crossing=false
	for i in 1600:
		if b.winner>=0:break
		b.brain.step(b)
		if first==0 and b.breached():first=b.turn
		for u in b.units.values():
			if b.land[u.p]=="护城河":check(false,"AI entered moat")
			if u.s==side and b.column(u.p)>=8:crossing=true
	check(b.winner>=0 and first>0,"AI breakthrough")
	check(b.army.Protocol.valid(req,b.result()),"strategic settlement")
	if multiplier==4:check(crossing and b.winner==side,"superior attacker")
	print("attacker=",side," tier=",tier," force=",multiplier," breach=",first," crossed=",crossing," turn=",b.turn," winner=",b.winner," ",b.reason)

func click(ui,p,button):
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=button
	e.position=ui.point(p)
	ui.input(e,[])

func render_checks(ui):
	var b=ui.b
	var gun=b.units[6]
	gun.p=b.at(5,4)
	b.army.count[6]=1000
	var wall=b.gate
	ui.scene.stage.update_units(ui.scene)
	click(ui,gun.p,MOUSE_BUTTON_LEFT)
	check(ui.selected==6,"select engine")
	ui.select(-1)
	ui.command("镜头")
	for p in [wall,b.at(8,3),b.at(8,5),b.at(6,4)]:
		ui.pointer=ui.point(p)
		check(ui.pick()==p,"perspective pick")
	ui.command("镜头")
	click(ui,gun.p,MOUSE_BUTTON_LEFT)
	click(ui,wall,MOUSE_BUTTON_RIGHT)
	check(b.breached() and ui.scene.action=="投石","order via mouse")
	ui.advance(.12,Vector2.ZERO)
	check(ui.scene.stage.forts[wall][0].visible,"impact delay")
	ui.advance(2.,Vector2.ZERO)
	for i in 3:
		var parts=ui.scene.stage.forts[wall]
		check(not parts[0].visible and parts[2].visible,"rubble")
		check(ui.scene.stage.forts[b.at(8,3)][0].visible,"adjacent fort still visible")
		ui.command("战场换肤")
		check(ui.b==b and b.wall_hp(wall)==0,"theme retains gap")

func flank(req):
	var b=Board.new(req)
	var a=b.army.attacker
	var gun=b.units[7*a+6]
	gun.p=b.at(5,1)
	var p=b.at(8,1)
	b.army.count[gun.id]=1000
	check(b.attack(gun,p) and b.forts[b.gate]>0 and b.brain.entry(b)==p,"flank aim")
	var shield=b.units[7*a+1]
	var path=b.brain.distances(b,b.city)
	check(path.has(b.at(5,4)),"bridge connects flank")
	for id in b.units.keys():
		if id!=shield.id:b.units.erase(id)
	for turn in 14:
		b.begin()
		b.brain.advance(b,shield,1)
		check(b.land[shield.p]!="护城河","legal flank steps")
		if b.winner>=0:break
	check(b.winner==a and b.forts[b.gate]>0,"AI takes side breach")
	var fresh=Board.new(req)
	var hero=fresh.units[15+3*a]
	hero.p=fresh.at(7,4)
	hero.plans=["雷击"]
	hero.skill="雷击"
	check(not fresh.attack(hero,fresh.at(9,4)) and hero.used.is_empty(),"no spells through wall")
	var machine=fresh.units[7*a+6]
	machine.p=fresh.at(7,4)
	check(not fresh.target(machine,fresh.at(9,4)),"no artillery through wall")
	machine.moved=true
	check(not fresh.target(machine,fresh.gate),"no moving shot")
