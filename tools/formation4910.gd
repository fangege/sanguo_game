extends SceneTree
const Rules=preload("res://game/battle/formation.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var input=load("res://game/controls_test.gd").new()
	g.panel="选国"
	input.key(g,KEY_F4)
	var ui=g.rts
	var req=ui.samples[2]
	var m=Rules.new(req)
	assert(m.targets(3)==[7,8,9,10,11,12] and m.targets(6).has(13))
	assert(m.targets(10).has(6)==false and m.targets(13).has(6))
	assert(m.options(15,"冲击").is_empty() and m.options(15,"射箭").has(18))
	assert(not m.options(15,"射箭").has(13))
	for skill in ["水击","火攻"]:
		assert(not m.preview(17,skill,10).has(13))
	var before=m.damage(3,7)
	m.wall=0
	assert(abs(m.damage(3,7)-before*2)<=1)
	assert(m.options(15,"冲击")==[7,8,9])
	for j in [7,8,9]:m.count[j]=0
	assert(m.protected_gun(13) and m.options(15,"冲击")==[11,12])
	for j in [11,12]:m.count[j]=0
	assert(m.targets(3).has(13) and m.options(15,"冲击")==[10,13] and not m.options(15,"射箭").has(13))
	m.queue=[15,18,17]
	m.officers[18].hp=1
	m.order="射箭"
	assert(not m.act(13) and m.act(18) and m.queue[0]==17 and m.officers[18].hp==0)
	assert(18 not in m.options(17,"雷击") and 18 not in m.options(20,"回血"))
	m.officers[17].mp=0
	m.order="火攻"
	assert(not m.act(10))
	for k in Rules.COST:
		ui.command("演/0")
		m=ui.model
		var id=15 if k in ["射箭","冲击"] else 17
		if k in ["瘟疫","离间"]:m.officers[id].skills=["瘟疫","离间"]
		if k=="回血":m.officers[15].hp=1
		m.queue=[id,7,10,3]
		m.order=""
		await input.draw(g)
		var seen=false
		for btn in g.hud.buttons:
			if btn[1]=="技/"+k:
				input.click(g,btn[0].get_center())
				seen=true
				break
		assert(seen and m.order==k)
		input.key(g,KEY_ESCAPE)
		assert(m.order=="" and ui.ready())
		ui.command("技/"+k)
		var t=m.targets(id)[0]
		var dest=ui.point(t)
		var mp=m.officers[id].mp
		input.click(g,dest)
		assert(ui.inspect==t and m.queue[0]==id)
		input.click(g,dest,MOUSE_BUTTON_RIGHT)
		assert(m.last.skill==k and m.officers[id].mp==mp-Rules.COST[k])
		assert(not m.last.hits.has(13))
		ui.advance(.68,Vector2.ZERO)
		await input.draw(g)
		input.key(g,KEY_ENTER)
		assert(ui.timer==0)
		if k=="回血":assert(m.officers[t].hp>1)
		if k=="瘟疫":
			assert(m.sick[7].ticks==2)
			m.act(-1)
			assert(m.sick[7].ticks==1 and m.last.tick>0)
		if k in ["水击","离间"]:
			assert(m.weakened.has(7))
			m.act(-1)
			assert(not m.weakened.has(7))
	ui.command("演/2")
	m=ui.model
	m.queue=[6,0,7]
	m.wall=1
	for y in [165,364,571]:
		ui.pointer=Vector2(720,y)
		assert(ui.pick()==14)
	ui.launch(14)
	assert(m.wall==0 and m.queue[0]==0 and m.targets(0)==[7,8,9])
	ui.advance(1.35,Vector2.ZERO)
	assert(ui.field.door.scale.y<1.)
	ui.finish_animation()
	for node in ui.field.segments.values()+[ui.field.door,ui.field.get_node("RampartRoof")]:assert(not node.visible)
	assert(ui.field.stones[0][0].visible)
	for c in "回血冲击射箭瘟疫火攻水击离间雷击城墙掩护":
		assert(g.hud.font.has_char(c.unicode_at(0)))
	print("PASS formation4910 eight orders, protection, HP, MP, status, clicks, wall, debris, fonts")
	quit()
