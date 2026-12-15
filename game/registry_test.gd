extends "res://game/controls_test.gd"
func check(g):
	g.begin("wu")
	var h=g.hud
	var s=g.sim
	var ranks=h.ranks
	key(g,KEY_P)
	await draw(g)
	assert(g.panel=="全国武将" and ranks.rows(h,true).size()==110)
	click(g,Vector2(638,205))
	await draw(g)
	var data=ranks.rows(h,true)
	assert(ranks.field=="wit")
	for i in range(1,data.size()):assert(data[i-1].wit>=data[i].wit)
	click(g,Vector2(860,660))
	await draw(g)
	assert(g.page==1)
	click(g,Vector2(838,155))
	await draw(g)
	assert(g.page==0 and ranks.faction=="wei" and ranks.rows(h,true).all(func(r):return r.side=="wei"))
	click(g,Vector2(520,151))
	await draw(g)
	assert(g.panel=="全国城池" and ranks.rows(h,false).size()==s.total("wei"))
	click(g,Vector2(745,150))
	await draw(g)
	for col in ranks.CITIES:
		click(g,Vector2(col[2],202))
		await draw(g)
		assert(ranks.field==col[1])
		data=ranks.rows(h,false)
		assert(data.size()==74)
		for i in range(1,74):assert(data[i-1][col[1]]>=data[i][col[1]] if ranks.desc else data[i-1][col[1]]<=data[i][col[1]])
	click(g,Vector2(606,244))
	assert(g.panel=="城池" and g.city_id==data[0].p)
	key(g,KEY_ESCAPE)
	key(g,KEY_U)
	assert(g.panel=="全国城池")
	print("PASS registry 110 officers, 74 sites, headings, faction filter, pages, detail")
	check_water()
	g.begin("wei")

func check_water():
	var s=preload("res://game/campaign.gd").new()
	assert(s.crossings.size()==18 and "桥梁" not in s.state.buildings.values())
	for river in s.map.rivers:
		for pt in river:assert(not s.graph.has_point(s.idx(pt)))
	for p in s.graph.weights:
		for n in s.graph.get_point_connections(p):
			assert(n in s.links[p] or s.edge(p,n) in s.crossings)
	for w in s.piers:
		var banks=s.piers[w]
		assert(not s.legal(w) and s.graph.are_points_connected(banks[0],banks[1]))
		assert(banks[1] not in s.links[banks[0]])
	s.cities.clear()
	var a=s.armies[0]
	s.armies.erase(1)
	for w in s.piers:
		var b=s.piers[w]
		a.p=b[0]
		a.pos=s.point(a.p)
		assert(s.command(a,b[1]) and a.path==[b[1]])
		s.run(.125,"player")
		assert(a.voyage==[w,b[1]])
		for i in 50:
			if not a.voyage:break
			s.run(.125,"player")
		assert(a.p==b[1] and a.port<0)
		s.state.day+=1
	var water=s.piers.keys()[0]
	var pair=s.piers[water]
	var start=pair[1]
	var end=pair[0]
	a.p=start
	a.pos=s.point(start)
	var foe=s.armies[s.spawn(end,["曹操"],1200,"shu",a.kind,500)]
	assert(s.travel([a.id],water))
	for i in 50:s.run(.125,"player")
	assert(s.event.get("landing",false))
	s.retreat()
	for i in 50:s.run(.125,"player")
	assert(a.p==start and a.port<0 and a.pos.distance_to(s.point(start))<.01)
	s.armies.erase(a.id)
	foe.objective=start
	foe.path=[start,end]
	s.regent.move(s,foe,.125)
	assert(foe.voyage==[water,start])
	for i in 50:
		s.regent.move(s,foe,.125)
		if foe.p==start:break
	assert(foe.p==start and foe.port<0)
	s.reset()
	s.save_path="user://migration3161.test"
	a=s.armies[0]
	a.p=water
	a.pos=s.point(water)
	s.state.buildings[water]="桥梁"
	assert(s.save_game() and s.load_game())
	assert(s.legal(s.armies[0].p) and not s.state.buildings.has(water))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path))
	print("PASS ferries 18 crossings, river barriers, contested landing, return, AI and migration")
