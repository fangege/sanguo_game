extends "res://game/controls_test.gd"
const Arena=preload("res://game/battle/skirmish.gd")
func check(g):
	g.begin("shu")
	var s=g.sim
	var lib=preload("res://game/shared/talents.gd").new()
	var elite=0
	for n in s.heroes:
		var u=Arena.Fighter.new()
		u.hero=n
		lib.init(s.encounter.officer(s,u.hero),u)
		if u.labels.size()==4:elite+=1
		for effect in u.effects:assert(effect in lib.DESC)
		assert(u.skills==[1,0,0,0])
		lib.gain(u,99999)
		assert(u.skills==[3,3,3,3 if n in s.economy.rules.renowned else 0])
	assert(elite==34)
	var builds=[]
	for i in 50:
		var last=[0,0,0,0]
		for lv in 31:
			var v=lib.ranks(lv,true,i)
			assert(v[3]==mini(3,lv/6))
			for k in 4:assert(v[k]>=last[k] and v[k]<=3)
			if lv==5 and not builds.has(v):builds.append(v)
			last=v
	assert(builds.size()>1)
	print("PASS talents all officers, 34 ultimates, randomized stable paths, milestones")
	g.panel="选国"
	key(g,KEY_F6)
	var c=g.rts
	var m=c.model
	assert(m.siege and not m.defending and c.field.door.visible)
	key(g,KEY_F3)
	var h=c.hero()
	assert(h.hero=="诸葛亮")
	var v=m.units[38]
	v.p=Vector2(25,0)
	h.p=Vector2(19,0)
	key(g,KEY_R)
	assert(h.mana==100)
	h.p=Vector2(28,0)
	key(g,KEY_R)
	assert(h.cool[3]>0 and v.rooted>0)
	key(g,KEY_W)
	assert(v.burn>0)
	await draw(g)
	click(g,Vector2(260,704),MOUSE_BUTTON_RIGHT)
	assert(h.auto[0])
	h.p=Vector2(-37,0)
	key(g,KEY_TAB)
	c.give(Vector2(23,0),null,false)
	assert(c.selection[0].mode=="attack" and c.selection[0].goal.x>m.barrier)
	for i in 1800:
		m.step(1./30.)
		if m.gate==0:break
		for unit in m.live:assert(unit.p.x>23. if unit.side else unit.p.x<23.)
	c.field.refresh()
	assert(m.gate==0 and not c.field.door.visible)
	c.close()
	key(g,KEY_F5)
	assert(g.rts.model.siege and g.rts.model.defending and g.rts.model.barrier<0)
	g.rts.close()
	print("PASS gates mirrored walls, gate attack, blocked cast, W R and auto")
	var field=Arena.new()
	field.setup(s.encounter.build(s,true))
	var a=field.units[0]
	a.p=Vector2(-18,16)
	field.command([a],"move",Vector2(18,16))
	for i in 900:
		field.act(a,1./30.)
		if absf(a.p.x)<field.width:assert(absf(a.p.y-field.lane(a.p))<=field.gap)
	assert(a.p.x>17.)
	print("PASS ford navigation around deep water")
	g.begin("shu")
