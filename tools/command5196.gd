extends SceneTree
const Board=preload("res://game/hex/board.gd")
const Campaign=preload("res://game/strategy/campaign.gd")
var count=0
var failed=0
func check(ok,label):
	count+=1
	if not ok:
		failed+=1
		push_error(label)

func _initialize():run.call_deferred()

func route_checks():
	var s=Campaign.new()
	s.reset("ma","190")
	var c=s.cities[s.home()]
	var target=null
	for other in s.cities.values():
		if other.side==c.side and other.p!=c.p:
			target=other
			break
	var near=s.links[c.p].filter(func(p):return s.legal(p) and p not in s.cities and s.edge(c.p,p) not in s.crossings)[0]
	var route=[near,near,target.p]
	var d=s.regent.difficulty
	target.guard=400
	c.guard=5000
	check(d.exposed_route(s,"dong",target,route,1200),"strong garrison blocks little column")
	check(not d.exposed_route(s,"dong",target,route,4000),"same garrison counts only once")
	check(not d.exposed_route(s,"dong",target,[target.p],1200),"direct attack")
	c.guard=100
	check(not d.exposed_route(s,"dong",target,route,1200),"weak garrison allows raid")
	var unit=s.armies[0]
	unit.p=c.p
	unit.station=c.p
	unit.pos=s.point(c.p)
	check(d.exposed_route(s,"dong",target,route,1200),"posted troops counted")
	unit.erase("station")
	c.guard=5000
	var edge=s.edge(near,c.p)
	var adjacent=s.links[near]
	s.links[near]=[c.p]
	s.crossings[edge]=0
	check(not d.exposed_route(s,"dong",target,route,1200),"water barrier")
	s.links[near]=adjacent
	s.crossings.erase(edge)
	c.side="dong"
	check(not d.exposed_route(s,"dong",target,route,1200),"friendly base")

func charge(ui):
	var b=ui.b
	var hero=b.units[15]
	hero.title="黄忠"
	var foe=b.units[18]
	hero.p=b.at(4,4)
	b.bind_at(hero)
	foe.p=b.at(5,4)
	b.bind_at(foe)
	var start=hero.p
	var hp=foe.hp
	for terrain in ["主城","城市","军营","碉堡"]:
		b.land[start]=terrain
		ui.select(hero.id)
		ui.command("斩将")
		check(hero.skill=="" and "离开" in b.note,"button/shortcut "+terrain)
		check("无法斩将" in ui.unit_detail(hero),"hint "+terrain)
		hero.skill="斩将"
		check(not b.preview(hero,foe.p) and not b.attack(hero,foe.p),"blocked "+terrain)
		check(not hero.done and hero.mp==5 and foe.hp==hp,"no cost "+terrain)
		hero.skill="射将"
		check(b.target(hero,foe.p)=="射将","stationary shot "+terrain)
		hero.skill=""
		check(not b.brain.attacks(b,1).any(func(x):return x.id==hero.id and x.skill=="斩将"),"auto "+terrain)
	b.land[start]="平原"
	hero.skill="斩将"
	check(b.target(hero,foe.p)=="斩将","field allowed")
	for trial in [2,3]:
		var req=ui.samples[trial].duplicate(true)
		req.city_level=5
		var siege=Board.new(req)
		siege.phase=1-siege.army.attacker
		siege.begin()
		var guard=siege.units[15+siege.phase*3]
		var invader=siege.units[15+siege.army.attacker*3]
		guard.skill="斩将"
		for p in siege.structure_tiles():
			guard.p=p
			invader.p=siege.at(7,4)
			check(not siege.charge_origin(guard) and "离开" in siege.duel_block(guard,invader.p),"fort footprint")
			siege.forts[siege.wall_key(p)]=0
			check(not siege.charge_origin(guard),"broken fort")
		guard.p=siege.city
		siege.forts[siege.city]=100
		guard.skill=""
		check(not siege.brain.shelter(siege,guard) and guard.p==siege.city,"keep intact city cover")

func protection(req,tier):
	var b=Board.new(req.duplicate(true))
	b.spec.difficulty=tier
	for id in b.units.keys():
		if id not in [1,4,7,8,9,10,15,18]:b.units.erase(id)
	for p in b.land:b.land[p]="平原"
	var h=b.units[15]
	var foe=b.units[18]
	h.p=b.at(5,4)
	h.hp=28
	h.plans=["火攻"]
	h.types=[4]
	b.units[1].p=b.at(2,4)
	b.units[4].p=b.at(6,4)
	for i in 4:b.units[i+7].p=b.at(7,2+i)
	foe.p=b.units[8].p
	b.bind_at(h)
	b.bind_at(foe)
	b.brain.step(b)
	check(h.bound==1 and h.p==b.units[1].p and not h.used,"retreat before casting")
	var old=h.p
	b.brain.advance(b,b.units[1],tier)
	check(h.p==b.units[1].p and b.dist(h.p,foe.p)>=b.dist(old,foe.p),"no escort suicide")
	b=Board.new(req.duplicate(true))
	b.spec.difficulty=tier
	for id in b.units.keys():
		if id not in [1,7,15,18]:b.units.erase(id)
	h=b.units[15]
	h.p=b.at(1,4)
	h.plans=[]
	b.units[1].p=b.at(1,8)
	b.units[7].p=b.at(9,4)
	b.units[18].p=b.at(11,4)
	b.bind_at(h)
	for p in b.land:b.land[p]="平原"
	b.land[b.at(1,7)]="山峰"
	h.mp=2
	old=h.p
	b.brain.step(b)
	check(h.p==old and h.done,"no solo rush")
	b=Board.new(req.duplicate(true))
	h=b.units[15]
	foe=b.units[18]
	h.p=b.at(4,4)
	h.hp=40
	foe.p=b.at(5,4)
	b.units[8].p=foe.p
	b.bind_at(foe)
	check(not b.brain.attacks(b,tier).any(func(x):return x.id==h.id and x.skill=="斩将" and x.p==foe.p),"low HP avoids counter")

func run():
	route_checks()
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.battles.open(g,"hex",1)
	var ui=g.rts
	charge(ui)
	for tier in 3:protection(ui.samples[0],tier)
	print("COMMAND checks=",count," failures=",failed)
	g.queue_free()
	await process_frame
	quit(int(failed>0))
