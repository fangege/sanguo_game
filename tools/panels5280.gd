extends SceneTree
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	var controls=load("res://game/controls_test.gd").new()
	var s=g.sim
	var pair=s.my_units()
	var a=pair[0]
	var b=pair[1]
	for unit in [a,b]:
		unit.p=s.home()
		unit.pos=s.point(unit.p)
		unit.station=unit.p
		unit.men=500
	a.mix=[0,0,0,500,0,0,0]
	b.mix=[0,0,0,0,0,0,500]
	g.exchange.open(g,a.id,b.id)
	await controls.draw(g)
	assert(g.panel=="队间互调")
	controls.click(g,Vector2(804,278+3*39+29))
	controls.click(g,Vector2(636,278+6*39+29))
	assert(g.exchange.d.left[3]==0 and g.exchange.d.left[6]==500)
	assert(g.exchange.rules.commit(s,g.exchange.d))
	assert(a.mix[6]==500 and b.mix[3]==500)
	g.open_city(s.home())
	g.hero=a.names[0]
	g.layout.begin(g,"将才")
	await controls.draw(g)
	g.layout.action(g,"返回")
	g.freight_panel.open_panel(g,"物资运输")
	await controls.draw(g)
	controls.click(g,Vector2(248,464))
	assert(g.freight_panel.branch==0)
	g.panel="选国"
	assert(g.battles.open(g,"hex",3))
	g.rts.select(17)
	await controls.draw(g)
	assert(g.rts.command_info(g.rts.b.units[17]).names==["民C","盾C","枪C","弓S","轻D","重D","投S"])
	g.battles.close(g,{})
	await process_frame
	await process_frame
	print("PANELS OK exchange / talent / cargo / hex")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
