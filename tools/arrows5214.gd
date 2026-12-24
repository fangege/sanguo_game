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
			ignite(request)
		for tier in 3:auto_fire(request,tier)
		for kind in ["port","gate"]:
			request.city_kind=kind
			var other=Board.new(request)
			check(other.units.values().all(func(u):return "火箭" not in u.plans),"legacy sites")
	var plain=Board.new(ui.samples[0])
	check(plain.units.values().all(func(u):return "火箭" not in u.plans),"field")
	controls(ui)
	print("ARROWS5214 checks=",checks," failures=",failures)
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

func ignite(request):
	var b=Board.new(request)
	var a=b.army.attacker
	var bow=b.units[7*a+3]
	var u=b.units[17+3*a]
	check("火箭" in u.plans and u.plans.size()<=3,"learn")
	for v in b.units.values():
		if v.k==7 and v.s!=a:
			check("火箭" not in v.plans,"defenders")
			v.wit=110
	bow.p=b.at(7,4)
	u.skill="火箭"
	var seed_before=b.arts.rng.state
	check(not b.attack(u,b.gate) and not b.attack(u,b.units[7*a].p) and u.used.is_empty(),"invalid")
	bow.done=true
	check(not b.attack(u,bow.p) and u.used.is_empty(),"already acted")
	bow.done=false
	u.wit=94
	check(b.arts.forecast(b,u,bow.p).duration==2,"two turns")
	u.wit=95
	var pred=b.arts.forecast(b,u,bow.p,true)
	check(pred.duration==3 and not pred.blocked and pred.reader==null and pred.odds==0.,"immune")
	check(b.attack(u,bow.p) and u.done and "火箭" in u.used and not bow.done,"cost")
	check(b.arts.rng.state==seed_before and not b.arts.last.blocked,"no counter roll")
	var other=b.units[15+3*a]
	other.plans=["火箭"]
	other.skill="火箭"
	check(not b.attack(other,bow.p) and other.used.is_empty(),"no stacking")
	check(not b.attack(bow,b.at(8,3)),"still no normal wall")
	var base=b.forts.duplicate()
	var hit=b.preview(bow,b.gate)
	check(hit and hit[0]=="破墙" and hit[1]>0,"gate preview")
	check(b.attack(bow,b.gate) and b.forts[b.gate]==base[b.gate]-hit[1],"gate loss")
	for p in base:
		if p!=b.gate:check(b.forts[p]==base[p],"no splash")
	for left in [2,1,0]:
		b.arts.tick(b,a)
		b.arts.tick(b,1-a)
		check(bow.effects.get("火箭",{}).get("left",0)==left,"own phases")
	b.begin()
	u.skill="火箭"
	check(not b.attack(u,bow.p) and not b.attack(bow,b.gate),"expires, no recast")
	other.skill="火箭"
	check(b.attack(other,bow.p),"independent charges")
	b.forts[b.gate]=1
	check(b.attack(bow,b.gate) and b.breached() and b.land[b.gate]=="缺口","open gate")

func auto_fire(source,tier):
	var req=source.duplicate(true)
	req.difficulty=tier
	var b=Board.new(req)
	var a=b.army.attacker
	var bow=b.units[7*a+3]
	var caster=b.units[17+3*a]
	bow.p=b.at(7,4)
	for v in b.units.values():
		if v.s==a and v!=bow and v!=caster:v.done=true
	caster.plans=["火箭"]
	var prev=b.wall_hp(b.gate)
	for i in 5:
		if bow.done:break
		b.brain.step(b)
	check("火箭" in caster.used and b.wall_hp(b.gate)<prev,"AI fire "+str([a,tier]))

func controls(ui):
	ui.start(ui.samples[2],Vector2.ZERO)
	var b=ui.b
	var caster=b.units[17]
	var bow=b.units[3]
	ui.select(17)
	check(caster.plans==["东风","迷阵","火箭"],"original plans")
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_T
	ui.input(e,[])
	check(caster.skill=="火箭" and ui.area.keys()==[bow.p],"T key")
	var info=ui.display_state(caster,bow.p,true)
	check(info.combat and info.risk=="不会被识破","counter hint")
	e.keycode=KEY_ESCAPE
	ui.input(e,[])
	check(caster.skill=="" and caster.used.is_empty(),"cancel")
	for style in 3:
		var r=ui.style.plan_rect(caster,2)
		check(r.end.x<=840 and r.position.x>=ui.style.plan_rect(caster,1).end.x,"button layout")
		ui.command("战场换肤")
	ui.command("火箭")
	check(b.attack(caster,bow.p),"cast")
	bow.p=b.at(7,4)
	ui.select(bow.id)
	check("火箭破门" in ui.display_state(bow,b.gate,true).hint,"gate hint")
	check("50%" in ui.display_state(bow,b.at(9,4),true).label,"inside hint")
	bow.p=b.at(7,2)
	check("30%" in ui.display_state(bow,b.platforms[0],true).label,"battery hint")
