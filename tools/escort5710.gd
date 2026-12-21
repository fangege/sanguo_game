extends SceneTree
const B=preload("res://game/hex/board.gd")
func _initialize():
	call_deferred("run")
func run():
	var s=preload("res://game/strategy/campaign.gd").new()
	s.reset("wei","190")
	var req=s.encounter.build(s,true)
	var b=B.new(req)
	var hero=null
	var troop=null
	for u in b.units.values():
		if u.s!=b.phase:continue
		if u.k==7:hero=u
		elif u.k==4:troop=u
	assert(hero!=null and troop!=null)
	for p in b.land:b.land[p]="平地"
	hero.p=B.at(4,4)
	troop.p=B.at(5,4)
	hero.types=[troop.k]
	hero.bound=-1
	assert(b.move(hero,troop.p) and hero.bound==troop.id)
	assert(b.command_bonus(troop)==hero.war and b.aura(troop)==hero.aura)
	var stage=preload("res://game/hex/stage.gd").new()
	root.add_child(stage)
	stage.setup(b)
	var scene=preload("res://game/hex/scene.gd").new()
	scene.stage=stage
	scene.reset(b)
	stage.update_units(scene)
	assert(stage.aura_fx[troop.id].visible and stage.command_fx[troop.id].visible)
	assert(stage.aura_fx[troop.id].mesh.get_surface_count()==1)
	# A second officer blocks a carrier, but cannot be overwritten.
	var other=null
	for v in b.units.values():
		if v.k==7 and v.s==hero.s and v.id!=hero.id:other=v
	var original=other.p
	other.p=B.at(6,4)
	assert(not b.reach(troop).has(other.p))
	other.p=original
	b.hold(hero,false)
	var saved=scene.snapshot()
	var dest=B.at(6,4)
	assert(b.move(troop,dest) and hero.p==dest and hero.done and hero.bound==troop.id)
	assert(b.trace_actor==troop.id and b.command_bonus(troop)==hero.war)
	assert(scene.animate(saved)>0 and scene.escort==hero.id and scene.actor==troop.id)
	scene.tick(.12)
	stage.update_units(scene)
	assert(stage.bodies[hero.id][0].position.distance_to(stage.bodies[troop.id][0].position)<4.)
	assert(stage.aura_fx[troop.id].position.distance_to(stage.bodies[troop.id][0].position)<.2)
	b.finish()
	b.finish()
	assert(hero.bound==troop.id and not hero.done)
	var former=troop.p
	assert(b.move(hero,B.at(6,5)) and hero.bound==-1 and troop.p==former)
	assert(b.command_bonus(troop)==0 and b.aura(troop)==0)
	scene.age=scene.duration
	stage.update_units(scene)
	assert(not stage.command_fx[troop.id].visible and not stage.aura_fx[troop.id].visible)
	assert(b.move(hero,former) and hero.bound==troop.id)
	hero.types=[]
	assert(b.command_bonus(troop)==0 and b.companion(troop)==hero.id)
	hero.types=[troop.k]
	b.hurt(troop.id,b.army.count[troop.id])
	assert(hero.bound==-1 and b.units.has(hero.id))
	stage.update_units(scene)
	assert(not stage.aura_fx[troop.id].visible and not stage.command_fx[troop.id].visible)
	stage.free()
	print("PASS bind, follow after action, animation, round reset, detach, rebind, destruction, effects")
	for year in ["190","196","228"]:
		s.reset("wei",year)
		req=s.encounter.build(s,true)
		for ground in 4:
			req.ground=ground
			req.ground_seed=177
			req.waterway=false
			b=B.new(req)
			var n=0
			while b.winner<0 and n<2000:
				b.brain.step(b)
				n+=1
				for u in b.units.values():
					if u.k==7 and u.bound>=0:
						assert(b.units.has(u.bound))
						assert(b.units[u.bound].p==u.p and b.companion(b.units[u.bound])==u.id)
			assert(b.winner>=0)
			print("PASS AI ",year," ground ",ground," rounds ",b.turn," steps ",n)
	for mode in [2,3,4]:
		req=s.encounter.build(s,mode)
		req.ground=1
		req.ground_seed=127
		b=B.new(req)
		var n=0
		while b.winner<0 and n<2500:
			b.brain.step(b)
			n+=1
			for u in b.units.values():
				if u.k==7 and u.bound>=0:assert(b.units.has(u.bound) and b.units[u.bound].p==u.p)
		assert(b.winner>=0)
		print("PASS practice mode ",mode," rounds ",b.turn," steps ",n)
	quit()
