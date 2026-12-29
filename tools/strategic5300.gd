extends SceneTree
# Run with Godot 4.8 --main-pack <release> --script <absolute path to this file>.
# Use a fresh XDG_DATA_HOME. Checks remain active in release mode.
var g
var s
var checks=0
var failures=0
func _initialize():run.call_deferred()
func expect(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func city(name):
	for c in s.cities.values():
		if c.title==name:return c
	return null
func draw():
	g.camera(2.)
	g.world.update(.3,g.cam.position)
	g.hud.queue_redraw()
	await process_frame
	await process_frame
func run():
	seed(5292)
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("shu","228")
	var sides=0
	var count=0
	for year in ["190","196","228"]:
		for side in s.eras.campaigns[year].starts.keys():
			s.reset(side,year)
			sides+=1
			for a in s.my_units():
				count+=1
				expect(a.mix[0]==a.men and s.corps.field_label(a)=="民兵",a.names[0])
	expect(sides==29 and count==58,"all starts")
	var mix={men=90,mix=[10,0,0,80,0,0,0]}
	expect(s.corps.field_label(mix)=="弓箭兵为主" and mix.mix[3]==80,"primary")
	expect(s.corps.field_label({men=0})=="仅武将","officer")
	expect(s.corps.field_label({men=3,kind="盾兵"})=="盾兵","legacy")
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	var ctl=load("res://game/controls_test.gd").new()
	var prefs="user://test5300-%d.cfg"%Time.get_ticks_usec()
	g.Insignia.restore(prefs)
	expect(g.Insignia.independent,"new profile")
	g.Insignia.preset(false)
	g.Insignia.save(prefs)
	g.Insignia.preset(true)
	g.Insignia.restore(prefs)
	expect(not g.Insignia.independent and g.Insignia.fixed_red,"red persisted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs))
	g.Insignia.preset(true)
	g.begin("shu","228")
	s=g.sim
	var h=g.hud
	h.s=s
	s.timer=0
	g.mouse=Vector2(3,42)
	var a=s.armies[0]
	var gate=city("阳平关")
	await draw()
	expect(g.labels.is_empty(),"names do not steal hits")
	expect(g.pick(g.unit_xy(a))==a.id,"unit hit")
	expect(g.pick(g.city_xy(s.cities[a.p]))==10000+a.p,"city hit")
	expect(g.zoom==116,"opening zoom")
	g.toggle_map()
	g.mouse=h.chart(s.point(city("长安").p))
	await draw()
	print("ATLAS ",h.last_march)
	expect(g.labels.size()==77 and h.last_march.contains("111 / 64") and h.last_march.contains("2 回合"),"atlas")
	g.leave_map()
	g.camera(2.)
	ctl.click(g,Vector2(711,84),MOUSE_BUTTON_RIGHT)
	expect(not a.path and not a.voyage,"ribbon blocks")
	s.arrival(a.p,"测试抵达",a.id)
	g.mouse=g.city_xy(gate)
	await draw()
	print("FIELD ",h.last_march)
	expect(h.last_march.contains("62 / 64") and h.last_march.contains("余 2"),"route")
	expect(h.march_rect.has_area() and not h.march_rect.intersects(h.ARRIVAL),"arrival collision")
	ctl.click(g,Vector2(160,172),MOUSE_BUTTON_RIGHT)
	expect(not a.path,"arrival blocks")
	ctl.hit_button(g,"收起抵达")
	expect(not s.arrivals(),"dismiss")
	h.news_rect=Rect2(16,413,355,135)
	h.menu.news_until=g.t-1.
	g.mouse=g.city_xy(gate)
	await draw()
	expect(not h.news_rect.has_area(),"expired report")
	ctl.click(g,g.mouse,MOUSE_BUTTON_RIGHT)
	for j in 30:g.turns.advance(g,.2)
	expect(a.p==gate.p and s.points(a)==2 and s.stationed(a),"arrival and AP")
	g.begin("shu","228")
	s=g.sim
	a=s.armies[0]
	g.camera(2.)
	for j in 14:
		g.zoom_in(.83)
		g.camera(2.)
		var ring=h.selection_ring(g.location(a))
		var bottom=0.
		for pt in ring:bottom=maxf(bottom,pt.y)
		print("ZOOM ",g.distance," bottom ",bottom)
		expect(bottom<650,"selection ring above footer")
	expect(Rect2(0,112,1440,540).has_point(g.unit_xy(a)),"wheel keeps unit visible")
	var c=city("天水")
	var from_city=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var q=s.links[c.p].filter(func(p):return s.war.land_edge(s,p,c.p) and p not in s.cities and not s.armies.values().any(func(b):return b.p==p))[0]
	var ai=s.armies[s.spawn(q,[from_city.pool.pop_back()],4000,"wei","普通步兵",90000)]
	ai.mix=[4000,0,0,0,0,0,0]
	ai.objective=c.p
	ai.path=[c.p]
	c.guard=500
	c.wall=60
	c.grain=50000
	s.corps.sync(c)
	s.interactive_step=true
	s.regent.move(s,ai,.125,false)
	if s.event.get("kind")=="宣战":s.answer_conflict(true)
	s.interactive_step=false
	g.turns.focus_at(g,c.p)
	g.mouse=Vector2(2,400)
	expect(g.turns.offer_defense(g),"offer")
	await draw()
	var row=g.turns.defenses[0]
	print("ALERT ",row)
	expect(row.days==2 and row.supply_days==10,"food and siege")
	expect(row.relief.size()==2 and row.relief[0].days==2 and row.relief[1].days==4,"travel")
	s.sight.enabled=true
	s.sight.lit.clear()
	expect(not g.turns.relief_options(s,c),"invisible enemy")
	s.sight.lit[ai.p]=true
	var uncertain=g.turns.relief_options(s,c)
	expect(uncertain and uncertain[0].uncertain,"fog route")
	s.sight.enabled=false
	a.queue=[c.p]
	expect(not g.turns.relief_options(s,c).any(func(x):return x.id==a.id),"queued orders")
	a.queue=[]
	ctl.hit_button(g,"援军/%d/%d"%[c.p,a.id])
	expect(g.before_map and not g.panel and g.selected==[a.id] and not a.path,"select without moving")
	await draw()
	expect(c.p in h.pinned and h.map_pick(h.pinned[c.p].get_center())==c.p,"pin")
	s.war.clear(s,ai)
	await draw()
	expect(not h.pinned and not g.turns.relief_options(s,c),"siege lifted")
	ctl.key(g,KEY_M)
	expect(not g.before_map and g.focus.distance_to(s.point(c.p))<1,"M returns to city")
	g.selected=[]
	await draw()
	expect(h.open_ground(Vector2(580,680)) and not h.open_ground(Vector2(580,750)),"footer")
	print("STRATEGIC checks=",checks," failed=",failures)
	quit(int(failures>0))
