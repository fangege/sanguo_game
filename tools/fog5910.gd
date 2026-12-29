extends SceneTree

const PATH="user://fog5910.test"
var input=preload("res://game/controls_test.gd").new()

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var s=g.sim
	var h=g.hud
	var w=g.world
	var fog=s.sight
	assert(not g.fog_choice and not fog.enabled)
	g.panel="选国"
	g.era_pick="228"
	await input.draw(g)
	input.hit_button(g,"战争迷雾")
	assert(g.fog_choice)
	await input.draw(g)
	input.hit_button(g,"诸侯/3")
	await input.draw(g)
	input.hit_button(g,"起兵出征")
	assert(s.player=="liao" and fog.enabled)
	await input.draw(g)
	assert(w.fog_map.veil.visible and w.fog_map.texture and w.fog_map.veil.mesh.get_surface_count()==1)
	var old=fog.revision
	fog.refresh(s)
	assert(old==fog.revision)
	var c=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var far=c.p
	assert(not fog.seen(far))
	g.focus=s.point(far)
	g.smooth=g.focus
	await input.draw(g)
	assert(w.site_nodes.has(far) and not w.site_nodes[far].visible)
	assert(g.pick(g.city_xy(c))!=10000+far)
	g.action("查城/"+str(far))
	assert(g.panel=="")
	g.action("势力定位/shu")
	assert(h.menu.city!=far)
	h.ranks.field="pop"
	assert(not h.ranks.rows(h,false).any(func(r):return r.p==far))
	h.ranks.field="level"
	assert(not h.ranks.rows(h,true).any(func(r):return r.name==c.gov))
	assert(h.ranks.totals(s).shu.sites==0)
	g.toggle_map()
	await input.draw(g)
	assert(not h.seals.has(far) and not g.labels.has(10000+far))
	g.leave_map()
	for panel in ["全国城池","全国武将","势力地图","战局","外交"]:
		g.action(panel)
		await input.draw(g)
		g.panel=""
	var p=s.links[far].filter(func(k):return s.legal(k))[0]
	var id=s.spawn(p,[c.gov],2100,"wu","骑兵",2000)
	var enemy=s.armies[id]
	enemy.objective=s.home()
	enemy.origin=far
	assert(not fog.army(s,enemy))
	g.turns.observe(s)
	g.turns.publish(g)
	assert(not g.turns.latest(s) and not g.turns.threats(s))
	g.turns.open_agenda(g,3)
	assert(not g.turns.agenda)
	g.panel=""
	await input.draw(g)
	assert(not w.mounts.has(id))
	s.alliance.ratify(s,s.player,"shu")
	assert(fog.seen(far) and fog.army(s,enemy))
	await input.draw(g)
	assert(w.site_nodes[far].visible and w.mounts.has(id))
	assert(g.turns.contacts(s).any(func(r):return r.id==id))
	assert(h.ranks.totals(s).shu.sites==s.total("shu"))
	g.open_city(far)
	assert(g.panel=="城池")
	g.panel=""
	s.alliance.end(s,s.player,"shu")
	await input.draw(g)
	assert(not fog.seen(far) and not w.mounts.has(id) and not w.site_nodes[far].visible)
	assert(not g.turns.threats(s))
	print("PASS opening toggle, streamed cities, flags, army, list, selection, spy, atlas, scouting, alliance")
	var a=s.armies[0]
	var home=a.p
	a.p=p
	a.pos=s.point(p)
	fog.refresh(s)
	assert(fog.seen(far) and fog.army(s,enemy))
	assert(fog.seen(p+3) and not fog.seen(p+4))
	a.p=home
	a.pos=s.point(home)
	fog.refresh(s)
	assert(not fog.army(s,enemy))
	a.target=id
	a.mode="追击"
	a.path=[p]
	s.run(.125,"player")
	assert(a.target==-1 and not a.path)
	enemy.port=p
	enemy.pos=s.point(home)
	await input.draw(g)
	assert(w.vessels.has(id))
	var water=-1
	for k in fog.lit:
		if s.cells[k]=="~" and not s.graph.has_point(k):
			water=k
			break
	assert(water>=0)
	enemy.pos=s.point(water)
	assert(g.turns.contacts(s).any(func(r):return r.id==id and r.p==water))
	enemy.pos=s.point(far)
	await input.draw(g)
	assert(not w.vessels.has(id))
	s.armies.erase(id)
	c.side=s.player
	fog.refresh(s)
	assert(fog.seen(far) and fog.seen(far+4) and not fog.seen(far+5))
	c.side="shu"
	fog.refresh(s)
	assert(not fog.seen(far))
	s.alliance.ratify(s,s.player,"shu")
	assert(s.save_game(PATH))
	g.fog_choice=false
	g.begin("wei","228")
	await input.draw(g)
	assert(not fog.enabled and not w.fog_map.veil.visible and fog.seen(far))
	assert(g.restore_campaign(PATH))
	assert(fog.enabled and "shu" in fog.allies and fog.seen(far))
	s.alliance.end(s,s.player,"shu")
	assert(not fog.seen(far))
	s.state.erase("fog")
	assert(s.save_game(PATH) and s.load_game(PATH) and not fog.enabled)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS movement, chase break, vessels, capture/loss, alliance save, legacy and no-fog mode")
	var count=0
	for year in s.eras.YEARS:
		for side in s.eras.campaigns[year].starts:
			s.reset(side,year,false,true)
			var stats=h.ranks.totals(s)
			assert(stats[side].sites==s.total(side))
			for town in s.cities.values():
				if town.side==side:assert(fog.seen(town.p))
			for unit in s.my_units():assert(fog.army(s,unit))
			assert(fog.lit.size()<s.cells.size())
			count+=1
	assert(count==29)
	print("PASS 29 openings")
	g.queue_free()
	await process_frame
	quit()
