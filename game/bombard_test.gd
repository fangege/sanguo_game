extends "res://game/controls_test.gd"
func check(g):
	g.panel="选国"
	key(g,KEY_F6)
	var c=g.rts
	var m=c.model
	var a=c.selection.filter(func(u):return u.branch==6).front()
	var foot=c.selection.front()
	var initial=foot.mode
	await draw(g)
	assert(m.walls.size()==6 and c.field.segments.size()==6)
	for id in m.walls:assert(m.health(id)==2*m.gate_max)
	# Start with a damaged wall so one load covers both queued targets.
	m.impact(-1,m.gate_max*1.35)
	var hp=m.health(-1)
	var p=m.structure(-1)
	key(g,KEY_A)
	click(g,c.field.screen(p,3.))
	assert(a.mode=="bombard" and a.focus==-1 and foot.mode==initial)
	assert(m.gate==m.gate_max)
	m.act(a,1./30.)
	assert(a.moving and not m.missiles)
	a.p=p-Vector2(11,0)
	for u in m.live:
		if u!=a:u.mode="hold";u.reach=0.
	m.step(1./30.)
	assert(not m.missiles.is_empty() and m.health(-1)==hp)
	await draw(g)
	for i in 36:m.step(1./30.)
	assert(m.health(-1)<hp and m.health(1)==2*m.gate_max and m.gate==m.gate_max)
	key(g,KEY_A)
	click(g,c.field.screen(m.structure(0),2.),MOUSE_BUTTON_LEFT,true)
	assert(a.orders.size()==1 and a.orders.front()[2]==0)
	for i in 2400:
		m.step(1./30.)
		if m.health(-1)==0:break
	c.field.refresh()
	assert(not c.field.segments[-1].visible and c.field.door.visible and m.gate==m.gate_max)
	assert(not m.solid(p.y) and m.solid(0.) and m.solid(-p.y))
	foot.p=p-Vector2(5,0)
	m.command([foot],"move",p+Vector2(5,0))
	for i in 200:m.act(foot,1./30.)
	assert(foot.p.x>m.barrier+4 and m.gate>0)
	for i in 1600:
		m.step(1./30.)
		if not m.gate:break
	assert(m.gate==0 and m.health(-2)==m.gate_max*2)
	c.close(g)
	print("PASS bombard A click, flight, 2x wall, independent breach, path and queued gate")
