extends "res://game/controls_test.gd"
const Arena=preload("res://game/skirmish.gd")
func check(g):
	g.begin("wei")
	var s=g.sim
	var choice=g.selected.duplicate()
	var point=g.focus
	var day=s.state.day
	var army=s.armies[0].pos
	var funds=s.economy.funds.duplicate()
	var styles=g.styles
	var custom=styles.themes.ink.duplicate(true)
	styles.overrides(custom,{"block":35,"mode":0,"sun":"dd1188","fog":12,"panel":["invalid"]})
	assert(custom.mode==1 and custom.block==8. and custom.sun=="dd1188" and custom.fog==styles.themes.ink.fog and custom.panel.size()==2)
	var w=g.world
	var h=g.hud
	for id in ["ink","dark","pixel","classic"]:
		key(g,KEY_F10)
		await draw(g)
		assert(styles.current==id and styles.surface.visible==(id!="classic"))
		assert(styles.surface.size.x>0 and styles.surface.size.y>0)
		assert(w.style_pack.title==styles.themes[id].title and not w.active.is_empty())
		assert(h.lacquer.pack==w.style_pack and h.gold==Color(w.style_pack.gold))
		assert(g.selected==choice and g.focus==point and s.state.day==day and s.armies[0].pos==army and funds==s.economy.funds)
	key(g,KEY_F1)
	await draw(g)
	click(g,Vector2(604,648))
	assert(styles.current=="ink")
	key(g,KEY_ESCAPE)
	g.panel="选国"
	await draw(g)
	click(g,Vector2(950,751))
	assert(styles.current=="pixel")
	key(g,KEY_F6)
	assert(g.rts and not styles.surface.visible and h.lacquer.pack.mode==0)
	key(g,KEY_F10)
	assert(styles.current=="pixel")
	g.rts.close(g)
	assert(styles.surface.visible and h.lacquer.pack.mode==3)
	styles.apply(g,"classic",false)
	print("PASS styles four palettes, streaming, buttons, campaign state and isolated battles")
	var m=Arena.new()
	m.setup(s,true)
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
		m.setup(s,trial)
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
