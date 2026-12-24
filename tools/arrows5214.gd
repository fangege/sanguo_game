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
	for index in [2,3]:
		var request=ui.samples[index].duplicate(true)
		for rank_no in range(1,6):
			request.city_level=rank_no
			cover(request)
			passive(request)
		for tier in 3:auto_fire(request,tier)
		for tier in 3:
			for with_engine in [true,false]:watch_support(request,tier,with_engine)
		for kind in ["port","gate"]:
			request.city_kind=kind
			var other=Board.new(request)
			check(other.units.values().all(func(u):return "火箭" not in u.plans and not other.fire_adviser(u)),"legacy sites")
	var plain=Board.new(ui.samples[0])
	check(plain.units.values().all(func(u):return "火箭" not in u.plans and not plain.fire_adviser(u)),"field")
	controls(ui)
	print("ARROWS5215 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))

func cover(request):
	var b=Board.new(request)
	var a=b.army.attacker
	var bow=b.units[a*7+3]
	var tower=b.units[(1-a)*7+3]
	var shield=b.units[(1-a)*7+1]
	bow.p=b.at(7,4)
	check(b.radius(bow)==2 and b.radius(tower)==3,"range")
	check(not b.attack(bow,b.gate) and not b.attack(bow,b.at(8,3)),"no ordinary siege")
	var hp=b.forts.duplicate()
	var row=b.preview(bow,shield.p)
	check(row and row[0]=="攻击" and b.bow_cover(bow,shield.p)==50,"protected interior")
	var side=b.at(8,1)
	b.forts[side]=0
	check(b.preview(bow,shield.p)==row,"other opening")
	b.forts[b.gate]=0
	b.land[b.gate]="缺口"
	var direct=b.preview(bow,shield.p)
	check(b.bow_cover(bow,shield.p)==0 and abs(row[1]-.5*direct[1])<=1,"gate opening")
	b.forts=hp.duplicate()
	b.land[b.gate]="城门"
	var n=b.army.count[shield.id]
	check(b.attack(bow,shield.p) and b.army.count[shield.id]==n-row[1] and b.forts==hp,"inside resolution")
	b.begin()
	bow.p=b.at(7,2)
	for top in b.platforms:
		bow.p=b.at(7,top.y)
		var resident=b.units[b.occupant(top)]
		n=b.army.count[resident.id]
		row=b.preview(bow,top)
		check(row and row[0]=="攻击" and b.bow_cover(bow,top)==30,"battery")
		# The small catapult stack can cap both forecasts at its remaining headcount.
		# Compare uncapped damage first, then apply the original shot to the real stack.
		b.army.count[resident.id]=3000
		var guarded=b.preview(bow,top)
		b.forts[top]=0
		direct=b.preview(bow,top)
		check(abs(guarded[1]-.7*direct[1])<=1,"deck cover")
		b.army.count[resident.id]=n
		check(row[1]==mini(n,guarded[1]),"cap losses after cover")
		if request.city_level==1:print("deck ",resident.title," ",direct[1]," -> ",guarded[1]," actual ",row[1]," of ",n)
		b.forts[top]=hp[top]
		check(b.attack(bow,top) and b.army.count[resident.id]==n-row[1] and b.forts==hp,"resident only")
		b.begin()
	bow.p=b.at(5,2)
	b.phase=1-a
	b.begin()
	check(b.dist(tower.p,bow.p)==3 and b.target(tower,bow.p)=="攻击","third tile")
	tower.effects["迷阵"]={left=1,range_loss=1}
	check(b.radius(tower)==2 and not b.target(tower,bow.p),"range debuff")
	tower.effects.clear()
	b.forts[tower.p]=0
	check(b.radius(tower)==2 and not b.target(tower,bow.p),"collapse")
	tower.p=b.at(9,2)
	check(b.radius(tower)==2,"move off tower")

func passive(request):
	var b=Board.new(request)
	var a=b.army.attacker
	var bow=b.units[7*a+3]
	var gun=b.units[7*a+6]
	var u=b.units[17+3*a]
	check(b.units.values().all(func(v):return "火箭" not in v.plans),"not a spell")
	for v in b.units.values():
		if v.k==7 and v.s!=a:
			v.wit=110
			check(not b.fire_adviser(v),"defender")
	var seed_before=b.arts.rng.state
	u.types=[]
	u.wit=80
	u.p=b.at(5,4)
	bow.p=b.at(6,4)
	check(not b.fire_support(bow) and not b.target(bow,b.gate),"adjacent")
	check(b.move(u,bow.p) and b.fire_support(bow) and not b.fire_support(gun),"auto join")
	check(b.move(bow,b.at(7,4)) and u.p==bow.p and b.fire_support(bow),"follow")
	u.wit=79
	check(not b.fire_support(bow) and not b.target(bow,b.gate),"below threshold")
	u.wit=80
	u.done=true
	check(not b.attack(bow,b.at(8,3)),"no ordinary wall")
	var base=b.forts.duplicate()
	var hit=b.preview(bow,b.gate)
	check(hit and hit[0]=="破墙" and hit[1]>0,"passive gate shot")
	check(b.attack(bow,b.gate) and b.forts[b.gate]==base[b.gate]-hit[1],"gate loss")
	for p in base:
		if p!=b.gate:check(b.forts[p]==base[p],"no splash")
	for i in 5:
		b.arts.tick(b,a)
		b.arts.tick(b,1-a)
		b.begin()
		check(b.fire_support(bow) and b.target(bow,b.gate)=="破墙","no expiry")
	check(b.arts.rng.state==seed_before and u.used.is_empty() and bow.effects.is_empty(),"no cast or counter")
	gun.p=b.at(6,4)
	check(b.move(u,gun.p) and b.fire_support(gun) and not b.fire_support(bow),"transfer")
	check(not b.target(bow,b.gate),"former escort")
	var target=b.units[(1-a)*7+1]
	target.p=b.at(7,3)
	var regular=b.preview(gun,target.p)
	u.wit=79
	check(regular and regular[0]=="攻击" and b.preview(gun,target.p)==regular,"no anti-personnel bonus")
	target.p=b.at(9,4)
	b.army.count[gun.id]=50
	for p in [b.gate,b.at(8,3),b.platforms[0]]:
		b.begin()
		u.wit=79
		var low=b.preview(gun,p)
		u.wit=80
		var high=b.preview(gun,p)
		check(low and high and abs(high[1]-low[1]*1.30)<1.4,"engine x1.30")
		var hp=b.wall_hp(p)
		check(b.attack(gun,p) and hp-b.wall_hp(p)==high[1],"engine forecast")
		if a==0 and request.city_level==1:print("engine 50 ",b.land[p]," ",low[1]," -> ",high[1])
	b.begin()
	gun.moved=true
	check(not b.target(gun,b.gate),"no move and shoot")
	gun.moved=false
	u.hp=0
	check(not b.fire_support(gun),"fallen")
	u.hp=100
	check(b.move(u,bow.p) and not b.fire_support(gun) and b.fire_support(bow),"return")
	b.forts[b.gate]=1
	check(b.attack(bow,b.gate) and b.breached() and b.land[b.gate]=="缺口","open gate")
	b.units.erase(u.id)
	check(not b.fire_support(bow),"officer removed")

func auto_fire(source,tier):
	for k in [3,6]:
		var req=source.duplicate(true)
		req.difficulty=tier
		var b=Board.new(req)
		var a=b.army.attacker
		var troop=b.units[7*a+k]
		var hero=b.units[17+3*a]
		b.units.erase(7*a+9-k)
		for v in b.units.values():
			if v.s==a and v!=troop and v!=hero:v.done=true
		b.brain.step(b)
		check(b.fire_support(troop) and hero.used.is_empty(),"AI escort "+str([a,tier,k]))

		# With the escort already in position, leave the shot to the AI.
		var goal=b.gate if k==3 else b.brain.orders.gun_goal(b,tier)
		troop.p=b.at(6 if k==3 else 5,goal.y)
		hero.p=troop.p
		hero.done=true
		var expected=b.preview(troop,goal)
		var hp=b.wall_hp(goal)
		b.brain.step(b)
		check(troop.done and expected and hp-b.wall_hp(goal)==expected[1],"AI shot "+str([a,tier,k]))

func controls(ui):
	ui.start(ui.samples[2],Vector2.ZERO)
	var b=ui.b
	var caster=b.units[17]
	var bow=b.units[3]
	caster.p=b.at(6,4)
	bow.p=b.at(7,4)
	ui.select(17)
	check(caster.plans==["东风","迷阵"],"original plans")
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_T
	ui.input(e,[])
	check(not caster.skill and caster.used.is_empty(),"no T key")
	check("火箭" in ui.display_state(caster,bow.p,true).hint,"hover")
	check(b.move(caster,bow.p),"move onto archer")
	ui.select(bow.id)
	check("火箭破门" in ui.display_state(bow,b.gate,true).hint,"gate hint")
	check("50%" in ui.display_state(bow,b.at(9,4),true).label,"inside hint")
	bow.p=b.at(7,2)
	caster.p=bow.p
	check("30%" in ui.display_state(bow,b.platforms[0],true).label,"battery hint")

# Observe natural deployments without changing evaluation or forcing an order.
func watch_support(source,tier,with_engine):
	var req=source.duplicate(true)
	req.difficulty=tier
	req.city_level=4
	var b=Board.new(req)
	var a=b.army.attacker
	if not with_engine:
		b.units.erase(a*7+6)
		b.army.count[a*7+6]=0
	var hits={3:0,6:0}
	var assigned=false
	for i in 600:
		if b.winner>=0 or b.turn>10:break
		var armed={}
		for k in [3,6]:
			var id=a*7+k
			if b.fire_support(b.units.get(id)):armed[id]=k
		assigned=assigned or not armed.is_empty()
		var hp=b.forts.duplicate()
		b.brain.step(b)
		if b.trace_actor in armed and b.trace and hp.get(b.trace[-1],0)>b.forts.get(b.trace[-1],0):
			hits[armed[b.trace_actor]]+=1
	print("SUPPORT attacker=",a," tier=",tier," engine=",with_engine," assigned=",assigned," bow=",hits[3]," stone=",hits[6])
