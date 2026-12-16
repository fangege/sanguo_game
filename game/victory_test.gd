extends RefCounted
const Arena=preload("res://game/battle/skirmish.gd")
func check(g):
	var s=g.sim
	var m=Arena.new()
	m.setup(s.encounter.build(s,3))
	var gun=m.own().filter(func(u):return u.branch==6).front()
	assert(gun.ammo==20)
	gun.p=Vector2(14,0)
	var enemy=m.units[38]
	enemy.p=Vector2(18,0)
	m.command([gun],"focus",enemy.p,enemy.id)
	m.act(gun,.03)
	assert(gun.ammo==19 and m.missiles.size()==1)
	m.act(gun,.03)
	assert(gun.ammo==19)
	for i in 18:
		gun.reload=0
		m.breach(gun)
	assert(gun.ammo==1)
	m.bombard([gun],1)
	gun.p=Vector2(14,m.middle(1))
	gun.reload=0
	m.act(gun,.03)
	assert(gun.ammo==0 and m.missiles.size()==20)
	assert(not m.bombard([gun],0))
	m.launch(gun,0)
	m.command([gun],"focus",enemy.p,enemy.id)
	gun.reload=0
	m.act(gun,.03)
	assert(m.missiles.size()==20 and gun.mode=="guard")
	var at=gun.p
	m.command([gun],"move",Vector2(0,0))
	m.act(gun,.03)
	assert(gun.p!=at)
	print("PASS ammunition shared limit, cooldown, empty, movement")
	for side in 2:
		m=Arena.new()
		m.setup(s.encounter.build(s,2))
		for i in 120:m.step(1./30.)
		assert(m.commanders==[3,3])
		var generals=m.live.filter(func(u):return u.side==side and u.hero and u.source<0)
		var help=m.live.filter(func(u):return u.side==side and u.hero and u.source>=0).front()
		for u in generals:
			assert(not m.result)
			m.hurt(u,10000)
		assert(m.result.win==(side==1) and m.result.reason and m.alive[side]>0 and help.hp>0)
		var time=m.elapsed
		m.step(1.)
		assert(m.elapsed==time)
	print("PASS commandloss both sides, immediate finish despite live reinforcements")
