extends SceneTree
var checks=0
var failures=0
var g
var controls
var Board=load("res://game/hex/board.gd")
var Works=load("res://game/strategy/construction.gd")
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func press(key):
	await controls.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			controls.click(g,row[0].get_center())
			return
	check(false,"missing "+key+" in "+g.panel)

func exercise(s):
	for mode in [3,4]:
		var req=s.encounter.build(s,mode)
		var base=Board.new(req)
		check(not base.tower_ready(),"unbuilt")
		for tier in range(1,4):
			req.tower_level=tier
			var b=Board.new(req)
			var id=b.army.attacker*7
			var engine=b.units[(1-b.army.attacker)*7+6]
			check(b.tower_range()==b.radius(engine) and b.tower_range()==5,"engine range")
			check(b.radius(engine,b.at(10,6))==4,"ground engine")
			for v in b.units.values():
				if v.s==b.army.attacker:v.p=b.at(0,v.k)
			b.units[id].p=b.at(2,3)
			b.finish()
			check(not b.volley,"six cells out")
			b.finish()
			b.units[id].p=b.at(3,3)
			var n=b.army.count[id]
			b.finish()
			var hit=n-b.army.count[id]
			print("mode=",mode," tier=",tier," hit=",hit)
			check(hit>0 and b.volley.id==id and b.volley.hit==hit,"5 cells fire")
			b.finish()
			check(n-b.army.count[id]==hit,"no second shot")
			b.forts[b.gate]=0
			b.finish()
			check(n-b.army.count[id]==2*hit,"independent wall")
			b.finish()
			b.forts[b.tower]=0
			b.finish()
			check(not b.tower_ready() and n-b.army.count[id]==2*hit,"breach silences")
		var siege=Board.new(req)
		var stone=siege.units[siege.army.attacker*7+6]
		stone.p=siege.at(5,3)
		siege.forts[siege.tower]=1
		check(siege.brain.orders.gun_goal(siege,1)==siege.tower,"AI target damaged tower")
		check(siege.attack(stone,siege.tower) and siege.land[siege.tower]=="缺口","stone breaks active tower")
		siege.finish()
		check(not siege.volley and not siege.tower_ready(),"destroyed before firing")
		var walk=Board.new(req)
		var archer=walk.units[(1-walk.army.attacker)*7+3]
		walk.finish()
		check(walk.tower in walk.movement(archer,{}),"walkable battery")
		for kind in ["port","gate"]:
			req.city_kind=kind
			check(not Board.new(req).tower_ready(),kind)
		req.city_kind="city"
		req.gate_hp=0
		check(not Board.new(req).tower_ready(),"zero hp")
		req.siege=false
		check(not Board.new(req).tower_ready(),"field")

func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	controls=load("res://game/controls_test.gd").new()
	var s=g.sim
	var h=s.home()
	var c=s.cities[h]
	var e=s.economy
	var side=s.player
	e.funds[side]=90000
	check(Works.rank(c)>=3,"capital supports upgrades")
	var caps=s.corps.depot(c)
	var y=s.corps.output(c)
	var line=e.line(s,c).power
	g.open_city(h)
	await press("城市建设")
	await controls.draw(g)
	var cards=[]
	for row in g.hud.buttons:
		if str(row[1]).begins_with("建筑/"):
			check(row[0].end.y<662,"above message")
			for old in cards:check(not old.intersects(row[0]),"card fit")
			cards.append(row[0])
	check(cards.size()==11,"eleven cards")
	for k in ["铁匠铺","弩塔"]:
		await press("建筑/"+k)
		for lv in [1,2,3]:
			await press("确认工程")
			check(c.has("project") and Works.valid(c),"valid project")
			if not c.has("project"):quit(1);return
			check(Works.level(c,k)==lv-1,"not before completion")
			for day in c.project.days:Works.tick(s)
			check(Works.level(c,k)==lv and Works.valid(c),"complete "+k)
			if k=="铁匠铺":
				var cap=s.corps.depot(c)
				var gain=s.corps.output(c)
				print(k,lv," ",caps," -> ",cap," ",y," -> ",gain)
				check(abs(cap[1]-caps[1]*(1.+lv*.2))<=1,"capacity")
				check(abs(gain[1]-y[1]*(1.+lv*.2))<=1,"production")
				for j in [0,2]:check(gain[j]==y[j] and cap[j]==caps[j],"local iron only")
			else:check(is_equal_approx(e.line(s,c).power,line*(1.+lv*.05)),"abstract strength")
		check(Works.quote(s,c,k).error!="","limit")
	await press("关闭")
	check(s.save_game("user://build.sav") and s.load_game("user://build.sav"),"save/load")
	c=s.cities[h]
	check(Works.level(c,"弩塔")==3 and Works.level(c,"铁匠铺")==3,"persistence")
	c.material[1]=s.corps.depot(c)[1]
	var old=c.material[1]
	check(Works.order(s,c,side,"","铁匠铺") and c.material[1]==old and s.corps.depot(c)==caps,"remove overfull")
	check(Works.order(s,c,side,"铁匠铺","弩塔") and not Works.level(c,"弩塔"),"convert")
	for i in c.project.days:Works.tick(s)
	check(Works.level(c,"铁匠铺")==1,"rebuilt")
	exercise(s)
	planner(s)
	await battle(s)
	print("BUILDINGS checks=",checks," failed=",failures)
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	quit(1 if failures else 0)

func battle(s):
	s.reset("wei","228")
	var w=s.war
	var c=s.cities[s.home()]
	var base=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var p=s.links[c.p].filter(func(q):return s.legal(q) and q not in s.cities)[0]
	var a=s.armies[s.spawn(p,[base.pool.pop_back()],8000,base.side,"普通步兵",90000)]
	a.mix=[8000,0,0,0,0,0,0]
	c.structures={"弩塔":2}
	c.guard=500
	c.grain=50000
	s.corps.sync(c)
	w.start(s,a,c)
	for i in a.need+1:w.tick(s)
	check(s.event.get("protect",false),"siege prompt")
	check(g.battles.open(g,"hex"),"enter live battle")
	var ui=g.rts
	if not ui:return
	var b=ui.b
	check(b.tower_ready() and b.tower_level==2,"city tower delivered")
	var group=b.spec.groups[0]
	check(is_equal_approx(group.hex_power,group.power/s.officer_factor(group.names)/1.10),"avoid double counting")
	var id=b.army.attacker*7
	b.units[id].p=b.at(3,3)
	b.finish()
	ui.show_shot()
	check(ui.shot_time>0 and not ui.ready(),"animation lock")
	ui.pointer=ui.scene.stage.canvas(ui.tower_point(ui.scene.stage)+Vector2(0,-10))
	check(ui.pick()==b.tower,"badge selectable")
	await controls.draw(g)
	ui.advance(1.,Vector2.ZERO)
	check(ui.ready() and ui.display_state(null,b.tower,false).hint.contains("5 格"),"range hint")
	await controls.draw(g)
	var actions=0
	while b.winner<0 and actions<1800:
		b.brain.step(b)
		actions+=1
	check(b.winner>=0 and not s.encounter.checked_result(b.spec,b.result(),"hex").is_empty(),"settlement")
	if b.winner>=0:
		g.close_field(b.result())
		check(not s.encounter.pending,"accepted")
	await process_frame

func planner(s):
	for purpose in ["铁匠铺","弩塔"]:
		s.reset("wei","228")
		var c=s.cities[s.home()]
		s.economy.funds[c.side]=90000
		c.steward=true
		c.grain=10000
		c.material[1]=0
		var data=s.corps.db.cities[c.id]
		var stars=data.iron
		data.iron=5
		if purpose=="弩塔":
			var base=s.cities[s.by_id[s.cfg.starts.shu.capital]]
			var p=s.links[c.p].filter(func(q):return s.legal(q) and q not in s.cities)[0]
			var a=s.armies[s.spawn(p,[base.pool.pop_back()],8000,base.side,"普通步兵",90000)]
			s.declare(base.side,p,true)
			a.path=[c.p]
			s.sight.refresh(s)
		var books=s.economy.accounts(s)
		for k in books:
			books[k].gold=500
			books[k].food=500
		Works.automate(s,books)
		print("planner ",purpose," ",c.get("project",{}))
		check(c.get("project",{}).get("kind")==purpose,"planner "+purpose)
		data.iron=stars
