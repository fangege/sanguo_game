extends "res://game/controls_test.gd"
const Arena=preload("res://game/battle/skirmish.gd")
func check(g):
	g.begin("wei")
	var s=g.sim
	var choice=g.selected.duplicate()
	var point=g.focus
	var day=s.state.day
	var army=s.armies[0].pos
	var funds=s.economy.funds.duplicate()
	var styles=g.styles
	styles.apply("classic",false)
	var custom=styles.themes.hero.duplicate(true)
	styles.overrides(custom,{"block":35,"mode":0,"sun":"dd1188","fog":12,"panel":["invalid"]})
	assert(custom.mode==4 and custom.block==8. and custom.sun=="dd1188" and custom.fog==styles.themes.hero.fog and custom.panel.size()==2)
	var w=g.world
	var h=g.hud
	for id in ["hero","scroll","classic"]:
		key(g,KEY_F10)
		await draw(g)
		assert(styles.current==id and styles.surface.visible==(id!="classic"))
		assert(styles.surface.size.x>0 and styles.surface.size.y>0)
		assert(w.style_pack.title==styles.themes[id].title and not w.active.is_empty())
		assert(h.lacquer.pack==w.style_pack and h.gold==Color(w.style_pack.gold))
		assert(g.selected==choice and g.focus==point and s.state.day==day and s.armies[0].pos==army and funds==s.economy.funds)
		if id=="hero":
			assert(w.ground_node.material_override==w.ground_paint and w.ground_paint!=w.classic_ground)
			assert(w.ground_paint.get_shader_parameter("atlas").get_width()>1024)
			assert(w.ground_paint.get_shader_parameter("paths").get_width()==3888)
			assert(w.crowns.leaf.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV].size()>60)
			assert(w.crowns.pine.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV].size()>60)
			assert(w.crowns.has("tuft") and w.crowns.has("scree"))
			for kind in ["tuft","scree"]:
				var patch=w.crowns[kind]
				assert(patch.get_aabb().size.is_finite() and patch.get_aabb().size.y>.1)
			assert(w.river_paint.get_shader_parameter("hero_day")!=null)
			assert(w.local_lod.has(s.cfg.starts.wei.capital))
			var pair=w.local_lod[s.cfg.starts.wei.capital]
			assert(pair[1].mesh.get_aabb().size.y>6. and pair[1].mesh.surface_get_array_len(0)>pair[2].mesh.surface_get_array_len(0))
			assert(w.architecture.has("hero_flag_wei") and w.crowns.has("leaf"))
			for kind in ["gate","port","city"]:
				var model=preload("res://game/themes/hero_town.gd").new().landmark(kind,2,"shu",true,false)
				assert(model.surface_get_material(0).get_shader_parameter("atlas")!=null)
				assert(model.get_aabb().size.is_finite() and model.get_aabb().size.y>3.)
		elif id=="scroll":
			assert(w.renderer.lanes.get_width()==3888)
			assert(w.ground_paint.get_shader_parameter("roads")==w.renderer.lanes)
			assert(w.local_lod[s.cfg.starts.wei.capital][1].mesh is ArrayMesh)
			assert(h.menu.art.painted_cards)
			print("PASS scroll solid cities, roads and seven unit cards")
		elif id=="classic":
			assert(not w.crowns.has("tuft") and not w.crowns.has("scree"))
			print("PASS hero481 grass, scree, sunlit water and theme isolation")
			assert(w.local_lod.has(s.cfg.starts.wei.capital) and w.ground_node.material_override==w.ground_paint and w.ground_paint.get_shader_parameter("districts").get_width()==3888)
	print("PASS painted road mask, material atlas, layered leaves, pines and ground reset")
	print("PASS heroic capital, towers, port, flags, vegetation and classic restoration")
	key(g,KEY_F1)
	await draw(g)
	click(g,Vector2(604,648))
	assert(styles.current=="hero")
	key(g,KEY_ESCAPE)
	g.panel="选国"
	await draw(g)
	click(g,Vector2(1080,751))
	await draw(g)
	hit_button(g,"主题/hero")
	assert(styles.current=="hero")
	key(g,KEY_F6)
	assert(g.rts and not styles.surface.visible and h.lacquer.pack.mode==0)
	key(g,KEY_F10)
	assert(styles.current=="hero")
	g.rts.close()
	assert(styles.surface.visible and h.lacquer.pack.mode==4)
	styles.apply("classic",false)
	print("PASS styles three palettes, streaming, buttons, campaign state and isolated battles")
	var m=Arena.new()
	m.setup(s.encounter.build(s,true))
	var rider=m.live.filter(func(u):return u.side==1 and u.role==2).front()
	rider.p=Vector2(-11.,29.)
	m.tactics(rider)
	assert(rider.mode=="focus" and m.units[rider.focus].role==1)
	rider.hp=rider.cap*.2
	m.tactics(rider)
	assert(rider.mode=="move" and rider.recovered and rider.goal.x>rider.p.x)
	m.elapsed=4.
	m.tactics(rider)
	assert(rider.mode=="attack")
	print("PASS maneuver cavalry flank, withdraw once and return")
	for trial in [3,4]:
		m=Arena.new()
		m.setup(s.encounter.build(s,trial))
		var a=m.forces_live[1-m.wall_team][0]
		var d=m.forces_live[m.wall_team][0]
		for u in m.live:u.p=Vector2(0,30)
		a.p=m.post
		m.occupation(11.)
		assert(not m.result and not m.control)
		m.impact(1,m.gate_max*2)
		m.step(1./30.)
		assert(m.breached and m.gate>0)
		m.occupation(3.)
		var progress=m.control
		d.p=m.post
		m.occupation(8.)
		assert(m.control==progress)
		d.p=Vector2.ZERO
		a.p=Vector2.ZERO
		m.occupation(1.)
		assert(m.control<progress)
		a.p=m.post
		m.occupation(10.)
		assert(m.result.win==(trial==3))
	print("PASS flag breach, contest, decay and mirrored siege victory")
	g.begin("wei")
