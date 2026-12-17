extends "res://game/controls_test.gd"

func drag_bar(g,start,end):
	var e=InputEventMouseButton.new()
	e.position=start
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._input(e)
	var move=InputEventMouseMotion.new()
	move.position=end
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	g._input(move)
	e.position=end
	e.pressed=false
	g._input(e)
	assert(g.slider_panel=="")

func check(g):
	g.begin("wu")
	var s=g.sim
	var c=s.cities[s.by_id.xk]
	var uid=s.dispatch(c,[c.pool.front()],1000,"普通步兵")
	var a=s.armies[uid]
	assert(c.pool.is_empty() and s.command(a,c.p,false,"入城"))
	g.open_city(c.p)
	await draw(g)
	assert(g.team_tab and g.hud.buttons.any(func(b):return b[1]=="调配/"+str(uid)))
	click(g,Vector2(735,150))
	await draw(g)
	assert(not g.team_tab and not g.prison)
	click(g,Vector2(601,150))
	await draw(g)
	hit_button(g,"调配/"+str(uid))
	await draw(g)
	assert(g.panel=="驻城调配")
	var limits=g.transfer.bounds(s,g.draft,true)
	drag_bar(g,Vector2(774,511),Vector2(1370,511))
	assert(g.transfer.soldiers==limits[1] and a.men==1000)
	drag_bar(g,Vector2(774,511),Vector2(410,511))
	assert(g.transfer.soldiers==limits[0])
	await draw(g)
	click(g,Vector2(1140,655))
	await draw(g)
	assert(g.panel=="城池" and g.team_tab and a.men==limits[0])
	g.begin("wu")
	c=s.cities[s.home()]
	g.open_city(c.p)
	g.action("出征")
	g.draft=c.pool.slice(0,3)
	await draw(g)
	var cap=s.heroes[g.draft[0]].command+s.heroes[g.draft[1]].command+s.heroes[g.draft[2]].command
	drag_bar(g,Vector2(215,476),Vector2(510,476))
	assert(g.troops==mini(cap,c.guard) and s.capacity(g.draft)==cap)
	drag_bar(g,Vector2(215,476),Vector2(70,476))
	assert(g.troops==100)
	print("PASS citytabs")
	g.begin("wu")
	gather(s)
	s.economy.rules.ai.active=false
	c=s.cities[s.home()]
	a=s.armies[0]
	var b=s.armies[1]
	assert(s.command(a,c.p,false,"入城"))
	b.camp=true
	b.grain=0
	var stock=b.men
	var n=c.pool.front()
	for h in [n,a.names[0],b.names[0]]:
		s.heroes[h].energy=30
		s.heroes[h].injury=3
		s.heroes[h].status="负伤"
	s.reinforce(b)
	assert(b.men==stock)
	s.daily()
	s.economy.rules.ai.active=true
	for h in [n,a.names[0]]:
		assert(s.heroes[h].energy==42 and s.heroes[h].injury==2)
	assert(s.heroes[b.names[0]].energy==30 and s.heroes[b.names[0]].injury==3 and b.men==stock)
	b.camp=false
	s.daily()
	assert(s.heroes[b.names[0]].energy==30 and s.heroes[b.names[0]].injury==3)
	print("PASS rest")
	g.begin("wei")
