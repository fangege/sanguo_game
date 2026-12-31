extends SceneTree

const Board=preload("res://game/hex/board.gd")
const Formation=preload("res://game/battle/formation.gd")
const SAVE="user://siege5911.test"
var controls=preload("res://game/controls_test.gd").new()

func _initialize():
	call_deferred("run")

func limits(s):
	for mode in [1,3,4]:
		var req=s.encounter.build(s,mode)
		for test in [["city",1,20],["city",2,24],["city",3,28],["city",4,32],["city",5,36],["port",5,20],["gate",1,28]]:
			req.city_kind=test[0]
			req.city_level=test[1]
			var board=Board.new(req)
			assert(board.limit==(test[2] if req.siege else 40))
			for i in board.limit:
				assert(board.turn==i+1 and board.winner==-1)
				board.finish()
				assert(board.turn==i+1 and board.winner==-1)
				board.finish()
			assert(board.winner==1-board.army.attacker and board.reason.contains("限期已到"))
			if not req.siege:break
		var m=Formation.new(req)
		for i in 60:
			assert(m.round_no==i+1 and m.winner==-1 and m.queue)
			m.queue.clear()
			m.next_actor()
		assert(m.winner==1-m.attacker and m.reason.contains("60 回合"))
	print("PASS hex deadlines, final defense, port, gate, all levels, formation 60")

func siege(s,id=0,home=false):
	var target=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var c=s.cities[s.home()] if home else target
	if id:
		c=s.cities.values().filter(func(site):return site.side==target.side and site.type=="city" and site.p!=target.p)[0]
	var p=s.links[c.p].filter(func(q):return s.legal(q) and q not in s.cities)[0]
	var a=s.armies[id]
	if home:a=s.armies[s.spawn(p,[target.pool.pop_back()],4000,target.side,"普通步兵",50000)]
	a.p=p
	a.pos=s.point(p)
	a.men=4000
	a.grain=50000
	a.mix=[4000,0,0,0,0,0,0]
	c.guard=1500
	s.corps.sync(c)
	s.economy.grain[c.side]=200000
	s.war.start(s,a,c)
	assert(a.block==c.p and s.war.current(s,c)==a)
	return a

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var s=g.sim
	s.save_path=SAVE
	limits(s)
	var w=s.war
	var a=siege(s)
	var p=a.block
	for i in a.need-1:
		w.tick(s)
		assert(not w.notices(s))
	assert(g.save_campaign(SAVE) and g.restore_campaign(SAVE))
	s.economy.rules.ai.active=false
	g.turns.auto_focus=false
	var view=[g.focus,g.zoom,g.pitch,g.yaw]
	g.turns.start(g,true)
	for i in 200:
		if not g.turns.active or s.event:break
		g.turns.advance(g,.2)
	assert(s.state.day==1 and not g.turns.active and not s.event and not g.archives.auto_error)
	assert(g.panel=="围城就绪" and g.selected==[0] and [g.focus,g.zoom,g.pitch,g.yaw]==view)
	assert(g.restore_campaign(SAVE+".auto"))
	g.turns.advance(g,0.)
	assert(g.panel=="围城就绪" and not g.turns.auto_focus)
	var art=g.hud.menu.art
	art.choice="follow"
	for skin in g.styles.themes:
		g.styles.apply(skin,false)
		await controls.draw(g)
		assert(g.hud.buttons.size()==2)
		controls.click(g,Vector2(40,40))
		controls.key(g,KEY_ENTER)
		assert(g.panel=="围城就绪" and g.selected==[0] and not g.turns.active)
	art.choice="hero"
	g.styles.apply("classic",false)
	await controls.draw(g)
	assert(art.current=="hero" and g.styles.current=="classic")
	var icons=art.icons
	var frame=art.frame
	art.icons=null
	art.frame=null
	await controls.draw(g)
	assert(g.hud.buttons.size()==2)
	controls.hit_button(g,"继续围困")
	art.icons=icons
	art.frame=frame
	art.choice="follow"
	assert(not g.panel and not s.event and s.state.day==1 and not w.notices(s))
	w.tick(s)
	a=s.armies[0]
	assert(a.elapsed>a.need and a.block==p and not w.notices(s))
	assert(g.save_campaign(SAVE) and g.restore_campaign(SAVE))
	g.turns.advance(g,0.)
	assert(not g.panel and not w.notices(s))
	print("PASS stop multi-turn, autofocus off, autosave pending, modal input, continue and reload past minimum")
	g.begin("wei","228")
	a=siege(s)
	var b=siege(s,1)
	for unit in [a,b]:unit.elapsed=unit.need-1
	w.tick(s)
	assert(w.notices(s).size()==2)
	g.turns.advance(g,0.)
	assert(g.panel=="围城就绪")
	var first=g.turns.siege_id
	controls.key(g,KEY_ESCAPE)
	assert(g.panel=="围城就绪" and g.turns.siege_id!=first)
	var second=g.turns.siege_id
	await controls.draw(g)
	controls.hit_button(g,"立即攻城")
	assert(not g.panel and s.event.kind=="提示" and s.event.id==second and s.encounter.build(s).siege)
	assert(s.armies[first].has("block") and not s.armies[second].has("block") and not w.notices(s))
	print("PASS simultaneous sieges, Esc, assault confirmation for correct army")
	for mode in ["cancel","forced","sortie","ai","weak"]:
		g.begin("wei","228")
		a=siege(s,0,mode=="ai")
		a.elapsed=a.need-1
		if mode=="forced":a.grain=0
		if mode=="sortie":s.cities[a.block].siege_food=1
		if mode=="weak":a.men=100
		w.tick(s)
		if mode=="cancel":w.cancel(s,a)
		if mode=="forced":assert(s.event.get("forced_assault",false))
		if mode=="sortie":assert(s.event.get("sortie",false))
		if mode!="sortie":assert(not w.notices(s))
		g.turns.advance(g,0.)
		assert(not g.panel)
	print("PASS canceled, forced assault, sortie priority, AI and insufficient troops")
	for file in [SAVE,SAVE+".auto"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	g.queue_free()
	await process_frame
	quit()
