extends RefCounted
func click(g,pos,button=MOUSE_BUTTON_LEFT,shift=false,ctrl=false):
	var ev=InputEventMouseButton.new()
	ev.button_index=button
	ev.position=pos
	ev.shift_pressed=shift
	ev.ctrl_pressed=ctrl
	ev.pressed=true
	g._input(ev)
	ev.pressed=false
	g._input(ev)
func key(g,k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)
func draw(g):
	g.camera(1.)
	g.world.update(0,g.cam.position)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
# Large-garrison fixtures exercise disbanding and multi-page lists after the army returns.
func gather(s):
	s.cities[s.home()].guard=2000
	for a in s.my_units():
		a.p=s.home()
		a.pos=s.point(a.p)
func check_bars(hud):
	var old=hud.s
	var sim=preload("res://game/strategy/campaign.gd").new()
	sim.reset("wu")
	gather(sim)
	hud.s=sim
	var a=sim.armies[0]
	var c=sim.cities[a.p]
	var n=a.names[1]
	var h=sim.heroes[n]
	assert(hud.officer_places(false)[n]==a.names[0]+"队")
	assert(hud.health(h)==100 and hud.strength(a)[1]==100)
	h.injury=3
	h.status="负伤"
	h.energy=40
	assert(hud.health(h)==25 and hud.strength(a)[1]==80)
	var cap=hud.strength(a)[0]
	a.men-=350
	assert(hud.strength(a)[0]==cap)
	a.mode="入城"
	sim.arrive(a)
	assert(sim.stationed(a) and hud.officer_places(false)[n]==a.names[0]+"队")
	assert(sim.disband(a.id))
	assert(hud.officer_places(false)[n]==c.title)
	sim.daily()
	assert(hud.health(h)==50 and hud.stamina(h)==52)
	c.pool.erase(n)
	c.captives.append(n)
	h.status="被俘"
	assert(hud.officer_places(false)[n]==c.title+" · 囚")
	c.captives.erase(n)
	h.status="阵亡"
	sim.state.fallen.append(n)
	assert(hud.health(h)==0 and hud.stamina(h)==0 and hud.officer_places(false)[n]=="—")
	hud.s=old
	print("PASS gauges health, recovery, energy, army, city, captive and fallen")
func draft_checks(g):
	g.begin("wu")
	var s=g.sim
	var c=s.cities[s.home()]
	gather(s)
	for a in s.my_units():a.men=3500
	for id in [0,1]:
		var a=s.armies[id]
		a.mode="入城"
		s.arrive(a)
		assert(s.disband(id))
	assert(c.pool.size()>8)
	var injured=c.pool[1]
	s.heroes[injured].injury=3
	s.heroes[injured].status="负伤"
	g.open_city(c.p)
	await draw(g)
	click(g,Vector2(1150,591))
	await draw(g)
	assert(g.panel=="出征" and g.page==0 and not g.draft)
	click(g,Vector2(635,302))
	assert(not g.draft)
	var lead=c.pool[0]
	var second=c.pool[2]
	var third=c.pool[8]
	click(g,Vector2(635,251))
	await draw(g)
	click(g,Vector2(635,348))
	await draw(g)
	click(g,Vector2(858,656))
	await draw(g)
	assert(g.page==1 and g.draft==[lead,second])
	click(g,Vector2(635,251))
	await draw(g)
	click(g,Vector2(635,303))
	assert(g.draft==[lead,second,third])
	click(g,Vector2(247,550))
	await draw(g)
	assert(g.troops==0 and g.draft==[lead,second,third])
	click(g,Vector2(330,550))
	await draw(g)
	assert(g.troops==mini(c.guard,g.draft_limit()))
	click(g,Vector2(344,251))
	await draw(g)
	assert(g.draft==[second,third] and g.troops==mini(c.guard,g.draft_limit()))
	click(g,Vector2(558,658))
	await draw(g)
	assert(g.page==0 and g.draft==[second,third])
	click(g,Vector2(635,251))
	await draw(g)
	click(g,Vector2(220,420))
	await draw(g)
	assert(g.layout.mode=="分兵")
	g.layout.action(g,"推荐")
	g.layout.action(g,"应用")
	assert(not g.layout.mode and g.layout.saved)
	await draw(g)
	var before=c.guard
	var food=s.economy.grain[c.side]
	click(g,Vector2(1110,657))
	await draw(g)
	assert(not g.panel and g.selected.size()==1)
	var unit=s.armies[g.selected[0]]
	assert(unit.names==[second,third,lead] and unit.mix==g.layout.saved)
	assert(before==c.guard+unit.men and food==s.economy.grain[c.side]+unit.grain)
	assert(injured in c.pool and third not in c.pool)
	print("PASS draft wounded, multi-page selection, cap, leader change and dispatch")
	g.action("重新出征")
func roster_checks(g):
	g.begin("wu")
	var s=g.sim
	var c=s.cities[s.home()]
	var enemy=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	gather(s)
	for other in s.cities.values():
		while other.side==enemy.side and other!=enemy and other.pool.size()>1:
			enemy.pool.append(other.pool.pop_back())
	var unit=s.armies[1]
	unit.mode="入城"
	s.arrive(unit)
	assert(s.disband(unit.id))
	g.open_city(c.p)
	await draw(g)
	click(g,Vector2(741,153))
	await draw(g)
	click(g,Vector2(845,654))
	await draw(g)
	assert(g.pool_page==1)
	click(g,Vector2(566,252))
	await draw(g)
	assert(g.chosen==c.pool[6])
	click(g,Vector2(496,598))
	assert(c.gov==c.pool[6])
	for i in 2:
		var n=enemy.pool.pop_back()
		c.captives.append(n)
		s.heroes[n].status="被俘"
	await draw(g)
	click(g,Vector2(860,153))
	await draw(g)
	assert(g.prison and g.pool_page==0 and g.chosen=="")
	var target=c.captives[1]
	var gold=s.economy.funds[c.side]
	click(g,Vector2(612,300))
	await draw(g)
	assert(g.chosen==target)
	var other=c.captives[0]
	var loyalty=s.heroes[target].loyal
	click(g,Vector2(930,593))
	await draw(g)
	assert(other in c.captives and s.economy.funds[c.side]==gold-200)
	assert(target in c.pool or s.heroes[target].loyal==loyalty-8)
	g.open_city(s.by_id[s.cfg.starts.wu.port])
	await draw(g)
	assert(not g.prison and g.hud.buttons.any(func(b):return b[1]=="启航"))
	g.open_city(enemy.p)
	await draw(g)
	assert(not g.hud.buttons.any(func(b):return b[1] in ["出征","任命","劝降"]))
	g.panel=""
	s.contact(s.armies[0],enemy.p)
	await draw(g)
	assert(s.event.right.size()==3 and s.event.left.size()+s.event.right.size()+s.event.bench.size()>8)
	click(g,Vector2(844,657))
	await draw(g)
	assert(s.event.list_page==1)
	click(g,Vector2(245,527))
	await draw(g)
	assert(s.event.kind=="战报" and s.event.list_page==0)
	click(g,Vector2(844,657))
	await draw(g)
	assert(s.event.list_page==1)
	g.action("返回地图")
	g.action("重新出征")
	print("PASS roster city, governor, captive target, port, enemy, contact and report pages")
func guide_checks(g):
	g.begin("wu")
	var s=g.sim
	var h=g.hud
	for key in h.lacquer.GLYPHS:
		var glyph=Image.new()
		assert(glyph.load_svg_from_string(h.lacquer.source(key,32,32))==OK and glyph.get_used_rect().has_area())
		assert(h.lacquer.get_skin(key,32,32)==h.lacquer.get_skin(key,32,32))
	g.mouse=Vector2(1190,24)
	await draw(g)
	assert(h.heat.get("1132-8-结束回合",0)>0 and h.hint!="")
	print("PASS interface glyphs, texture cache and turn button hover")
	var c=s.cities[s.home()]
	g.mouse=Vector2(1390,25)
	await draw(g)
	assert("快捷键" in h.hint and h.hint_box.end.x<=1440)
	g.open_city(c.p)
	g.action("驻将")
	g.mouse=Vector2(470,598)
	await draw(g)
	assert("先在驻将" in h.hint)
	var gov=c.gov
	click(g,g.mouse)
	assert(c.gov==gov)
	g.mouse=Vector2(1390,25)
	await draw(g)
	assert(h.hint.is_empty())
	var pool=c.pool.duplicate()
	click(g,Vector2(815,210))
	await draw(g)
	assert(h.sorts.city==["智力",true] and h.hint_box.end.y<231)
	var sorted=h.sorted_names(pool,"city")
	for i in range(1,pool.size()):assert(s.heroes[sorted[i-1]].wit>=s.heroes[sorted[i]].wit)
	click(g,Vector2(550,250))
	assert(g.chosen==sorted[0] and c.pool==pool)
	g.action("出征")
	await draw(g)
	click(g,Vector2(550,250))
	await draw(g)
	click(g,Vector2(711,209))
	await draw(g)
	assert(g.draft==[pool[0]] and h.sorts.draft==["武力",true] and c.pool==pool)
	key(g,KEY_ESCAPE)
	key(g,KEY_TAB)
	await draw(g)
	var names=h.officer_places(false).keys()
	assert(names.size()>8)
	var last=names.back()
	s.heroes[last].war=110
	s.heroes[last].energy=2
	g.page=1
	click(g,Vector2(711,210))
	await draw(g)
	assert(g.page==0 and g.hero==last)
	click(g,Vector2(711,210))
	await draw(g)
	assert(h.sorted_names(names,"book").back()==last)
	click(g,Vector2(711,210))
	await draw(g)
	assert(h.sorted_names(names,"book")==names and not h.sorts.has("book"))
	for x in [567,644,711,763,815,867,919,971,1047,1172,463]:
		click(g,Vector2(x,209))
		await draw(g)
		assert(h.sorts.has("book") and h.hint!="")
		if x==644:
			assert(h.sorted_names(names,"book").back()==last)
			click(g,Vector2(644,209))
			await draw(g)
			assert(g.hero==last)
	key(g,KEY_ESCAPE)
	s.contact(s.armies[0],s.by_id[s.cfg.starts.wei.capital])
	var original=s.event.left.duplicate()
	await draw(g)
	click(g,Vector2(815,209))
	await draw(g)
	assert(h.sorts.battle==["智力",true] and s.event.left==original)
	g.mouse=Vector2(225,586)
	await draw(g)
	assert("亲自指挥" in h.hint and h.buttons.any(func(b):return b[1]=="手动战斗"))
	s.event={}
	g.action("重新出征")
	print("PASS guidance hover, disabled controls, boundaries, stable cross-page sorts, draft, city and combat")
func run(g):
	await growth_checks(g)
	await guide_checks(g)
	check_bars(g.hud)
	await roster_checks(g)
	await draft_checks(g)
	var s=g.sim
	var index=0
	for side in ["wei","shu","wu"]:
		await draw(g)
		assert(g.panel=="选国")
		click(g,Vector2(1100,574))
		await draw(g)
		key(g,KEY_ENTER)
		await draw(g)
		assert(g.era_pick=="228")
		hit_button(g,"诸侯/"+str(index))
		key(g,KEY_ENTER)
		index+=1
		assert(s.player==side and g.panel=="" and s.armies[0].side==side)
		await draw(g)
		assert(g.focus==s.armies[0].pos)
		g.mouse=Vector2(720,10)
		await draw(g)
		assert(g.labels.is_empty())
		key(g,KEY_HOME)
		await draw(g)
		g.mouse=g.city_xy(s.cities[s.home()])
		await draw(g)
		assert(g.labels.has(10000+s.home()) and g.labels.size()==1)
		click(g,g.mouse)
		assert(g.panel=="城池" and g.city_id==s.home())
		key(g,KEY_ESCAPE)
		await draw(g)
		g.focus=g.location(s.armies[0])
		await draw(g)
		g.mouse=g.unit_xy(s.armies[0])
		await draw(g)
		assert(g.labels.has(0) and g.labels.size()==1)
		click(g,g.mouse)
		await draw(g)
		assert(g.selected==[0] and g.hud.menu.city<0 and not g.panel)
		var slots=[]
		for n in s.heroes.keys()+s.state.pending_debuts.keys():
			if not g.hud.portraits.has(n):continue
			var slot=g.hud.portraits[n]
			assert(slot not in slots and int(slot[1])<(4 if slot[0]==3 else 36))
			slots.append(slot)
		assert(slots.size()==110)
		hit_button(g,"画像/"+s.armies[0].names[1])
		await draw(g)
		assert(g.panel=="武将" and g.hero==s.armies[0].names[1])
		click(g,Vector2(610,252))
		await draw(g)
		assert(g.hero==s.armies[0].names[0])
		click(g,Vector2(850,657))
		await draw(g)
		assert(g.page==1 and g.hero not in s.armies[0].names)
		click(g,Vector2(565,657))
		await draw(g)
		assert(g.page==0 and g.hero==s.armies[0].names[0])
		key(g,KEY_ESCAPE)
		await draw(g)
		key(g,KEY_TAB)
		await draw(g)
		assert(g.panel=="武将" and g.page==0)
		key(g,KEY_ESCAPE)
		await draw(g)
		print("PASS portraits ",side," 110 unique slots, roster, team and footer clicks")
		key(g,KEY_HOME)
		for z in [25,90]:
			g.distance=z
			g.zoom=z
			await draw(g)
			var capital=s.cfg.starts[side].capital
			var nodes=g.world.landmarks.get(capital,g.world.local_lod.get(capital))
			assert(nodes!=null)
			assert(nodes[1].visible==(z==25) and nodes[2].visible==(z==90))
		key(g,KEY_B)
		assert(g.panel=="全国城池")
		key(g,KEY_ESCAPE)
		key(g,KEY_M)
		await draw(g)
		assert(g.before_map and not g.hud.national)
		for view in 2:
			if view:
				key(g,KEY_G)
				await draw(g)
				assert(g.hud.national and g.hud.domains.size()==77)
			for c in s.cities.values():
				assert(g.hud.map_pick(g.labels[10000+c.p].get_center())==c.p,c.title)
		click(g,g.labels[10000+s.home()].get_center())
		assert(not g.before_map and g.focus==s.point(s.home()))
		key(g,KEY_M)
		await draw(g)
		click(g,Vector2(1365,770))
		assert(not g.before_map)
		key(g,KEY_T)
		assert(g.panel=="战局")
		await draw(g)
		click(g,Vector2(630,600))
		await draw(g)
		var dest=s.nearest(g.focus)
		assert(g.panel=="" and s.hostile(dest))
		g.mouse=g.city_xy(s.cities[dest])
		await draw(g)
		click(g,g.labels[10000+dest].get_center(),MOUSE_BUTTON_RIGHT)
		assert(s.armies[0].path.back()==dest and g.follow)
		key(g,KEY_M)
		await draw(g)
		click(g,g.labels[10000+dest].get_center(),MOUSE_BUTTON_RIGHT)
		assert(not g.before_map and s.armies[0].path.back()==dest)
		key(g,KEY_S)
		var base=s.cities[s.home()]
		var total=base.guard+s.armies[0].men
		g.action("补给")
		assert(s.armies[0].men==6800 and base.guard+s.armies[0].men==total)
		key(g,KEY_F5)
		g.action("重新出征")
		key(g,KEY_F9)
		assert(s.player==side and g.selected==[0] and g.panel=="")
		g.action("重新出征")
	print("PASS controls three starts, LOD, hover details and 77 atlas labels, exit, save/load")
	if FileAccess.file_exists("res://build/cities/models.json"):
		g.world.external_catalog(ProjectSettings.globalize_path("res://build/cities"))
		for side in s.cfg.starts:
			g.begin(side)
			await draw(g)
			var id=s.cfg.starts[side].capital
			assert(not g.world.catalog[id].model.begins_with("res://"))
			for model in g.world.landmarks[id].slice(1):
				var inst=model as MeshInstance3D
				if not inst:inst=model.find_child("*",true,false) as MeshInstance3D
				assert(inst and inst.mesh and inst.mesh.get_surface_count()>=10)
		print("PASS external all capitals")
func rounds(g):
	g.begin("wei")
	var s=g.sim
	var turn=g.turns
	await draw(g)
	key(g,KEY_SPACE)
	assert(g.selected==[1])
	key(g,KEY_SPACE)
	assert(g.selected==[0])
	key(g,KEY_X)
	assert(s.hostile(s.nearest(g.focus)))
	var dest=s.by_id.n20
	var a=s.armies[0]
	g.turns.focus_at(g,a.p)
	g.selected=[]
	await draw(g)
	g.mouse=g.unit_xy(a)
	await draw(g)
	assert(g.labels.size()==1 and g.labels.has(0))
	click(g,g.mouse)
	assert(g.selected==[0])
	var initial=a.pos
	var other=s.armies[1]
	var reserve=other.pos
	var target=s.links[a.p].filter(func(i):return s.legal(i) and not s.hostile(i) and i not in s.cities and s.point(i).x>initial.x and g.screen(g.world.place(i)).y<640).front()
	var mouse=g.screen(g.world.place(target))
	click(g,mouse,MOUSE_BUTTON_RIGHT)
	assert(a.path and a.path.back()==target)
	turn.advance(g,.1)
	assert(a.pos!=initial and s.points(a)<64 and other.pos==reserve and s.points(other)==64)
	for i in 15:turn.advance(g,.1)
	assert(a.p==target and not a.path and s.state.day==0 and s.state.clock==0.)
	var left=s.points(a)
	assert(left>0 and left<64)
	key(g,KEY_M)
	await draw(g)
	click(g,g.labels[10000+dest].get_center(),MOUSE_BUTTON_RIGHT)
	assert(not g.before_map and a.path.back()==dest)
	turn.advance(g,.1)
	assert(s.points(a)<left)
	key(g,KEY_S)
	var stopped=a.pos
	for j in 5:turn.advance(g,.2)
	assert(a.pos==stopped)
	assert(s.travel([0],dest))
	for j in 40:turn.advance(g,.2)
	assert(s.state.day==0 and a.pos!=initial and not s.state.ai_orders and s.points(a)==0 and a.path)
	var still=a.pos
	key(g,KEY_F5)
	key(g,KEY_F9)
	turn=g.turns
	a=s.armies[0]
	for j in 10:turn.advance(g,.2)
	assert(s.points(a)==0 and a.pos==still and a.path.back()==dest)
	await draw(g)
	click(g,Vector2(1210,27))
	assert(turn.active)
	key(g,KEY_S)
	assert(a.path)
	for i in 8:turn.advance(g,.2)
	assert(not turn.active and s.state.day==1 and a.pos==still and s.points(a)==64)
	if turn.threats(s):assert(s.nearest(g.focus) in turn.threats(s))
	else:assert(g.selected==[1])
	turn.advance(g,.1)
	assert(a.pos!=still and s.points(a)<64 and s.state.day==1)
	print("PASS immediate real mouse right click, second order, stop, per-army points, save, no double move, resume")
	g.begin("wu")
	turn=g.turns
	g.selected=[0,1]
	g.action("驻扎")
	g.action("连行")
	for j in 70:turn.advance(g,.2)
	assert(s.state.day==1 and not turn.active and turn.threats(s) and s.state.ai_orders==2)
	g.begin("wu")
	g.selected=[0,1]
	g.action("驻扎")
	s.economy.rules.ai.active=false
	g.action("连行")
	for j in 70:g.turns.advance(g,.2)
	s.economy.rules.ai.active=true
	assert(s.state.day==5 and not g.turns.active)
	g.begin("shu")
	turn=g.turns
	s.rng.seed=123
	a=s.armies[0]
	var city=s.cities.values().filter(func(c):return c.side!=s.player).front()
	city.guard=0
	a.p=s.links[city.p].filter(func(p):return s.legal(p)).front()
	a.pos=s.point(a.p)
	assert(s.command(a,city.p))
	turn.advance(g,.2)
	assert(s.event.kind=="宣战" and not s.event.incoming)
	await draw(g)
	g.action("确认宣战")
	assert(s.event.kind=="提示" and g.focus==s.point(city.p))
	await draw(g)
	var hold=s.state.clock
	turn.advance(g,.2)
	assert(s.state.clock==hold)
	g.action("自动战斗")
	await draw(g)
	g.action("返回地图")
	for j in 20:turn.advance(g,.2)
	assert(not turn.active and s.state.day==0 and turn.reports.size()==1)
	key(g,KEY_ENTER)
	for i in 15:turn.advance(g,.2)
	assert(s.state.day==1 and turn.reports.size()==1)
	key(g,KEY_F5)
	key(g,KEY_F9)
	key(g,KEY_J)
	assert(g.focus==s.point(city.p))
	g.begin("wei")
	g.action("连行")
	for j in 20:g.turns.advance(g,.2)
	assert(s.state.day==1 and not g.turns.active)
	print("PASS turns planning, routes, order lock, pending focus, AI, 5 turns, interrupt, report and save")
	g.begin("wei")
	s.state.day=5
	s.regent.plan(s)
	var rival=s.armies.values().filter(func(unit):return unit.side!=s.player).front()
	var old=rival.pos
	assert(s.travel([0,1],s.by_id.n5))
	for j in 3:g.turns.advance(g,.1)
	assert(rival.pos==old and s.state.day==5 and s.state.clock==0.)
	assert(s.points(s.armies[0])==s.points(s.armies[1]) and s.points(s.armies[0])<64)
	key(g,KEY_ENTER)
	for j in 35:
		if not g.turns.active or s.event:break
		g.turns.advance(g,.2)
	assert(rival.pos!=old or not s.armies.has(rival.id) or s.event)
	g.begin("wu")
	var port=s.cities[s.by_id.xk]
	var actor=port.pool.front()
	var uid=s.dispatch(port,[actor],1000,"普通步兵")
	assert(s.travel([uid],s.by_id.jp))
	g.turns.advance(g,.2)
	assert(s.armies[uid].pos!=s.point(port.p) and s.points(s.armies[uid])<64 and s.state.clock==0)
	g.begin("shu")
	var base=s.cities[s.home()]
	actor=base.pool.front()
	uid=s.dispatch(base,[actor],1000,"普通步兵")
	s.spend(s.armies[uid])
	assert(s.command(s.armies[uid],base.p,false,"入城"))
	assert(s.stationed(s.armies[uid]) and s.disband(uid))
	uid=s.dispatch(base,[actor],1000,"普通步兵")
	assert(s.points(s.armies[uid])==63)
	print("PASS phases frozen AI, group move, early end, instant voyage, preserved points on redispatch")

func check_intel(g):
	var s=g.sim
	g.begin("wei")
	s.rng.seed=228
	for i in 6:
		key(g,KEY_ENTER)
		for j in 150:
			if s.event:g.action("知悉" if s.event.kind=="宣战" else "自动战斗" if s.event.kind=="提示" else "返回地图")
			elif not g.turns.active:break
			else:g.turns.advance(g,.2)
		await draw(g)
		if g.panel=="外交" and s.alliance.pending(s):g.action("拒绝盟约")
		if g.panel=="处置俘将":key(g,KEY_ESCAPE)
		var rows=g.turns.latest(s)
		assert(not g.panel and not g.turns.active and rows.size()>=2)
		assert(s.state.scout_days.size()==mini(i+1,5))
		assert(s.state.scout_days[0].day==s.state.day)
		if i==0:
			var r=rows[0]
			assert(r.name=="张翼" and r.category=="告急" and r.distance==3 and r.city==s.by_id.xy)
			click(g,Vector2(118,478))
			assert(g.focus==s.point(r.city))
			key(g,KEY_K)
			await draw(g)
			assert(g.panel=="敌情")
			click(g,Vector2(1080,260))
			assert(not g.panel and g.focus==s.point(r.p))
			await draw(g)
			click(g,Vector2(330,433))
			await draw(g)
			assert(g.turns.folded)
		if i==1:
			assert(not g.turns.folded)
			assert(rows.all(func(r):return r.category!="邻近" or (r.city>=0 and r.distance<=5)))
			assert(rows.any(func(r):return r.category in ["邻近","告急","来袭"] or r.action!=""))
		if i==2:
			assert(rows.all(func(r):return r.category!="邻近" or (r.city>=0 and r.distance<=5)))
			assert(rows.any(func(r):return r.action!=""))
			key(g,KEY_K)
			await draw(g)
			click(g,Vector2(890,150))
			await draw(g)
			assert(g.turns.scout_day==1)
			key(g,KEY_I)
			assert(g.panel=="军务" and g.turns.tab==3)
			key(g,KEY_ESCAPE)
	var before=s.state.scout_days.duplicate(true)
	key(g,KEY_F5)
	key(g,KEY_F9)
	assert(s.state.scout_days==before)
	g.begin("wu")
	s.economy.rules.ai.active=false
	g.turns.start(g)
	for j in 12:g.turns.advance(g,.2)
	s.economy.rules.ai.active=true
	assert(s.state.scout_days.size()==1 and g.turns.latest(s).is_empty())
	print("PASS intelligence alerts, nearby vs targeting, siege outcome, nonmodal focus, history, save and quiet turn")
func enemy_phases(g):
	await check_intel(g)
	var s=g.sim
	for side in s.cfg.starts:
		g.begin(side)
		s.rng.seed=228
		var actors={}
		for i in 20:
			key(g,KEY_ENTER)
			for j in 80:
				if s.event:
					if s.event.kind=="宣战":g.action("知悉" if s.event.incoming else "确认宣战")
					elif s.event.kind=="提示":g.action("自动战斗")
					else:g.action("返回地图")
					continue
				if not g.turns.active:break
				g.turns.advance(g,.2)
			if g.panel=="外交" and s.alliance.pending(s):g.action("拒绝盟约")
			if g.panel=="处置俘将":key(g,KEY_ESCAPE)
			assert(not g.turns.active and not s.event and s.state.day==i+1 and s.state.ai_planned==i+1)
			for rival in s.cfg.starts:
				if rival==side:continue
				var group=s.armies.values().filter(func(a):return a.side==rival)
				assert(group.size()<=s.economy.rules.ai.maxArmies)
				if i==0:
					assert(group.size()==1 and group[0].p==group[0].origin and group[0].path)
					actors[group[0].id]=group[0].pos
			if i==0:
				assert(s.state.ai_orders==2)
				key(g,KEY_F5)
				key(g,KEY_F9)
				s.regent.plan(s)
				assert(s.state.ai_orders==2)
				key(g,KEY_I)
				await draw(g)
				assert(g.turns.tab==3 and g.turns.agenda.size()==2)
				var first=g.turns.agenda[0]
				click(g,Vector2(1050,275))
				assert(g.panel=="" and g.focus==s.point(first.p))
				for j in 10:g.turns.advance(g,.2)
				for id in actors:assert(s.armies[id].pos==actors[id])
			if i==1:
				for id in actors:assert(not s.armies.has(id) or s.armies[id].pos!=actors[id])
		assert(s.state.ai_battles>0 and s.state.ai_orders>10)
		print("PASS deployments ",side," 20 turns, orders=",s.state.ai_orders," sieges=",s.state.ai_battles)
	g.begin("wei")
	for c in s.cities.values():
		if c.side!="wei":s.economy.grain[c.side]=0
	s.state.day=1
	s.regent.plan(s)
	assert(not s.state.ai_orders)
	for c in s.cities.values():
		if c.side!="wei":s.economy.grain[c.side]=2500
	s.state.day+=1
	s.regent.plan(s)
	assert(s.state.ai_orders==2)
	print("PASS recovery after food shortage")

func growth_checks(g):
	g.begin("shu")
	var s=g.sim
	var sys=s.growth
	assert(s.heroes.size()==110 and sys.data.profiles.size()==110)
	for n in s.heroes:
		assert(n in sys.data.profiles and s.heroes[n].level==1 and s.heroes[n].command>0)
	var guan=s.heroes["关羽"]
	var zhou=s.heroes["周仓"]
	var a=s.armies[0]
	assert(s.capacity(["关羽","周仓","诸葛亮"])==11600)
	assert(s.capacity(a.names)==12500)
	sys.award(s,"关羽",900)
	sys.award(s,"周仓",900)
	assert(guan.level==10 and guan.war==107 and guan.lead==111 and guan.max_energy==127 and guan.command==6150)
	assert(zhou.level==10 and zhou.command==3120 and guan.war>zhou.war)
	g.action("画像/关羽")
	await draw(g)
	click(g,Vector2(270,580))
	await draw(g)
	assert(g.panel=="成长")
	var item=s.armory.create(s.state,"刀",1)
	s.state.vaults.shu.append(item)
	click(g,Vector2(1100,270))
	await draw(g)
	assert(g.panel=="宝库" and g.hud.vault.hero=="关羽")
	assert(not s.armory.swap(s,"曹操",0,item.id))
	click(g,Vector2(1190,270))
	await draw(g)
	assert(guan.loadout[0].id==item.id and guan.war==111 and s.state.vaults.shu.is_empty())
	assert(s.save_game() and s.load_game() and s.heroes["关羽"].war==111)
	s.growth.award(s,"关羽",99999)
	assert(s.heroes["关羽"].level==30 and s.heroes["关羽"].xp==0)
	g.begin("shu")
	var c=s.cities[s.home()]
	c.gov="庞统"
	s.economy.funds[c.side]=5000
	assert(s.economy.politics(s,c)>0)
	var names=["庞统","刘备","法正"]
	var limit=s.capacity(names)
	c.guard=limit+1000
	s.economy.grain[c.side]=20000
	assert(s.dispatch(c,names,limit+1,"普通步兵")==-1)
	var uid=s.dispatch(c,names,limit,"普通步兵")
	assert(uid>=0 and s.armies[uid].men==limit)
	a=s.armies[uid]
	a.names.erase("法正")
	c.pool.append("法正")
	sys.reconcile(s,a)
	assert(a.men==7600 and c.guard+a.men==limit+1000)
	s.contact(a,s.by_id[s.cfg.starts.wei.capital])
	assert(s.event.rank==3 and s.event.plan==3)
	var high=s.event.chance
	await draw(g)
	click(g,Vector2(1120,151))
	assert(s.event.plan==0 and s.event.chance<high)
	g.action("战术")
	g.action("战术")
	assert(s.event.plan==2 and sys.loss(2)==.8)
	s.resolve()
	assert(s.event.kind=="战报" and s.heroes["庞统"].xp==(46 if s.event.win else 22))
	g.begin("wu")
	for u in s.heroes.values():
		for k in ["level","xp","max_energy","command","kit"]:u.erase(k)
	s.armies[0].men=15000
	var front=s.armies[0].p
	var before=s.cities[front].guard
	assert(s.save_game() and s.load_game())
	assert(s.armies[0].men==12300 and s.cities[front].guard==before+2700)
	assert(s.heroes["孙策"].level==1 and s.heroes["孙策"].max_energy==100)
	print("PASS growth 110 profiles, additive capacity, level cap, loadout, defense, tactics, veteran save and legacy transfer")

func hit_button(g,action,button=MOUSE_BUTTON_LEFT):
	var found=g.hud.buttons.filter(func(b):return b[1]==action)
	assert(found.size()==1,action)
	if found:click(g,found[0][0].get_center(),button)
