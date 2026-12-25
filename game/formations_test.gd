extends "res://game/controls_test.gd"
const GalleryMount=preload("res://game/themes/medium_mount.gd")
const GalleryRank=preload("res://game/themes/medium.gd")
const Arena=preload("res://game/battle/skirmish.gd")
func check(g):
	g.begin("shu")
	for shape in 3:
		var m=Arena.new()
		m.setup(g.sim.encounter.build(g.sim,true))
		m.formation=shape
		for u in m.live:
			if u.side:
				u.mode="hold"
				u.mana=-10000.
				u.reach=0.
		var troops=m.own()
		var plan=m.slots(troops,Vector2(16,10))
		assert(plan.front()[0].branch==1 and plan.back()[0].branch==6)
		assert(m.best_passage(Vector2(-42,14),Vector2(9,31))==29.)
		var used={}
		for slot in m.slots(troops,m.LIMIT):
			assert(not used.has(slot[1]))
			used[slot[1]]=true
		m.command(troops,"move",Vector2(16,10))
		for i in 1500:
			m.step(1./30.)
			for u in troops:
				if absf(u.p.x)<m.width:assert(not m.solid(u.p.y))
			if troops.all(func(u):return u.mode=="guard"):break
		assert(troops.all(func(u):return u.mode=="guard" and u.hp>0 and u.p.x>m.width))
	print("PASS formations 38 units in three layouts, edge slots, crossing and arrival")
	g.panel="选国"
	key(g,KEY_F8)
	var c=g.rts
	var f=c.field
	var b=c.model
	await draw(g)
	click(g,Vector2(648,784))
	assert(b.formation==1)
	key(g,KEY_Z)
	assert(b.formation==2)
	key(g,KEY_V)
	assert(c.show_all)
	key(g,KEY_M)
	await draw(g)
	assert(c.pending=="移动")
	key(g,KEY_ESCAPE)
	var group=b.own()
	c.selection=[group[0]]
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=KEY_1
	ev.ctrl_pressed=true
	g._input(ev)
	ev.ctrl_pressed=false
	ev.shift_pressed=true
	c.selection=[group[1]]
	g._input(ev)
	key(g,KEY_1)
	assert(c.selection==[group[0],group[1]])
	print("PASS fieldhud formation control, preview, health mode and group expansion")
	for branch in 7:
		var u=group.filter(func(v):return v.branch==branch).front()
		f.center=u.p
		f.distance=20.
		u.swing=.18
		u.moving=true
		u.stride=.8
		f.refresh()
		var body=f.bodies[u.id]
		if body[1] is GalleryRank:
			assert(body[1].multimesh.visible_instance_count>0 and body[1].clip_phase>0.)
			f.distance=80.
			f.refresh()
			assert(body[1].multimesh.visible_instance_count==1)
			continue
		assert(body[4].mesh.get_aabb().size.length()>.32 and absf(body[4].rotation.x)>.1)
		assert(body[3].multimesh.visible_instance_count==8)
		assert(body[3].multimesh.get_instance_custom_data(0)!=body[3].multimesh.get_instance_custom_data(1) or DisplayServer.get_name()=="headless")
		f.distance=80.
		f.refresh()
		assert(body[3].multimesh.visible_instance_count==0)
	var officer=group.filter(func(v):return v.hero!="").front()
	officer.casting=.3
	f.refresh()
	var rider=f.bodies[officer.id][1]
	if rider is GalleryMount:
		assert(rider.rider.clip_name in ["号令","进击"])
	else:assert(absf(rider.skeleton.get_bone_pose_rotation(rider.hand.bone_idx).x)>.2)
	for skill in ["风暴","回春","火海","箭雨","破门","破阵"]:
		b.pulses=[[officer.p,0,.44,4.,skill,skill]]
		f.refresh()
		assert(f.sparks.used==36)
	b.hurt(group[0],50000)
	for i in 50:b.act(group[0],1./30.)
	f.refresh()
	assert(not f.bodies[group[0].id][0].visible)
	c.close()
	print("PASS fieldart seven rigs, zoom, hero casting, effects, collapse")
