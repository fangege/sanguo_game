extends "res://game/controls_test.gd"
func send(g,pos,press=true):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=press
	e.position=pos
	g._input(e)
func fight(c):
	c.model.command(c.model.own(),"attack",Vector2(44,0))
	for i in 7202:
		c.model.step(1./30.)
		if c.model.result:break
	assert(c.model.result and c.model.elapsed<240)
	c.state="done"
func enemy_group(s,count):
	var base=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var who=base.pool.slice(0,2)
	for n in who:base.pool.erase(n)
	return s.spawn(base.p,who,count,"wei","普通步兵",200)
func check(g):
	g.panel="选国"
	var s=g.sim
	var day=s.state.day
	key(g,KEY_F8)
	var c=g.rts
	var m=c.model
	assert(m.units.size()==76 and c.field.bodies.size()==76 and c.paused)
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	var p=c.field.screen(m.units[0].p,.94)
	click(g,p)
	assert(c.selection==[m.units[0]])
	send(g,p-Vector2(9,8))
	send(g,p+Vector2(9,57),false)
	assert(c.selection.size()>1 and c.selection.size()<38)
	var subset=c.selection.duplicate()
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.ctrl_pressed=true
	ev.keycode=KEY_2
	g._input(ev)
	key(g,KEY_TAB)
	assert(c.selection.size()==38)
	key(g,KEY_2)
	assert(c.selection==subset)
	click(g,c.field.screen(Vector2.ZERO),MOUSE_BUTTON_RIGHT)
	click(g,c.field.screen(Vector2(2,0)),MOUSE_BUTTON_RIGHT,true)
	assert(subset[0].mode=="move" and subset[0].orders.size()==1)
	c.advance(g,.1)
	assert(m.elapsed==0.)
	key(g,KEY_P)
	var old=subset[0].p
	c.advance(g,.2)
	assert(m.elapsed>0 and old.distance_to(subset[0].p)>.1)
	key(g,KEY_S)
	assert(not subset[0].orders and subset[0].mode=="guard")
	key(g,KEY_H)
	assert(subset[0].mode=="hold")
	key(g,KEY_G)
	click(g,c.field.screen(Vector2(5,1)))
	assert(subset[0].mode=="patrol")
	key(g,KEY_T)
	assert(c.pace==2)
	key(g,KEY_A)
	click(g,c.field.screen(Vector2(8,0)))
	assert(subset[0].mode=="attack")
	var foe=m.units[38]
	click(g,c.field.screen(foe.p,.95),MOUSE_BUTTON_RIGHT)
	assert(subset[0].focus==foe.id)
	key(g,KEY_F1)
	var u=c.hero()
	assert(u.hero=="赵云")
	foe.p=u.p+Vector2(5,0)
	key(g,KEY_Q)
	assert(u.cool[0]>0)
	var energy=u.mana
	key(g,KEY_Q)
	assert(u.mana==energy)
	key(g,KEY_ESCAPE)
	key(g,KEY_ESCAPE)
	assert(c.state=="play")
	fight(c)
	assert(m.result.kill>0 and m.result.lost>0)
	key(g,KEY_ENTER)
	assert(g.rts==null and g.world.visible and s.state.day==day and g.panel=="选国")
	print("PASS realtime 76 actors, select, box, groups, queue, focus, hero, cooldown, pause and exit")
	g.begin("shu")
	var uid=enemy_group(s,160)
	s.contact(s.armies[0],s.armies[uid].p,uid)
	s.event.aids=[] # Isolate a single detachment for the forced-odds check.
	s.event.chance=0
	await draw(g)
	click(g,Vector2(244,584))
	c=g.rts
	assert(c and not c.trial)
	fight(c)
	assert(c.model.result.win)
	key(g,KEY_ENTER)
	assert(s.event.win and s.event.kind=="战报" and not s.armies.has(uid) and s.event.lost==c.model.result.lost)
	g.action("返回地图")
	assert(not s.event)
	g.begin("shu")
	var city=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	city.guard=10000
	s.contact(s.armies[0],city.p)
	g.action("手动战斗")
	assert(g.rts.model.men[1]==10000)
	key(g,KEY_ESCAPE)
	key(g,KEY_ENTER)
	key(g,KEY_ENTER)
	assert(not s.event.win and s.event.manual.withdraw and city.guard==10000 and city.side=="wei")
	g.begin("shu")
	city=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	city.guard=120
	s.contact(s.armies[0],city.p)
	g.action("手动战斗")
	fight(g.rts)
	key(g,KEY_ENTER)
	assert(s.event.win and city.side=="shu" and city.guard==0 and s.event.kill==120)
	print("PASS manual field, campaign report, siege capture, reserves, withdrawal")
	g.begin("shu")
	city=s.cities[s.home()]
	uid=enemy_group(s,120)
	assert(s.regent.offer(s,s.armies[uid],city.p))
	g.action("手动战斗")
	fight(g.rts)
	key(g,KEY_ENTER)
	assert(s.event.win and s.event.manual.win and city.side=="shu" and not s.armies.has(uid))
	g.begin("shu")
	var post=s.state.fords.keys()[0]
	s.state.fords[post].side="shu"
	uid=enemy_group(s,1200)
	assert(s.regent.offer(s,s.armies[uid],post))
	g.action("手动战斗")
	key(g,KEY_ESCAPE)
	key(g,KEY_ENTER)
	key(g,KEY_ENTER)
	assert(s.event.manual.withdraw and not s.event.win and s.state.fords[post].side=="wei")
	g.begin("shu")
	post=s.state.fords.keys()[0]
	s.state.fords[post].side="wei"
	s.river.contest(s,s.armies[0],post)
	g.action("手动战斗")
	fight(g.rts)
	key(g,KEY_ENTER)
	assert(s.event.win and s.state.fords[post].side=="shu")
	print("PASS defenses hold city, concede ferry and take ferry")
	g.begin("shu")
