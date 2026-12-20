extends SceneTree
const Board=preload("res://game/hex/board.gd")
const Formation=preload("res://game/battle/formation.gd")
const RTS=preload("res://game/battle/skirmish.gd")

func _initialize():
	call_deferred("run")

func run():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	for trial in [1,3,4]:
		var r=s.encounter.build(s,trial)
		var side=int(r.defending)
		var base=7*side
		var b=Board.new(r)
		var f=Formation.new(r)
		var rt=RTS.new()
		rt.setup(r)
		for k in [4,5]:
			var id=base+k
			var u=b.units[id]
			var expected=Formation.Protocol.FOOT[k] if r.siege else k
			assert(u.k==expected and f.role(id)==expected and u.mp==Board.MOVE[expected])
			assert(b.units[7-base+k].k==k and f.role(7-base+k)==k)
			for unit in rt.units:
				if unit.roster()==k:assert(unit.branch==(expected if unit.side==side else k))
			if not r.siege:continue
			assert(14 in f.targets(id) and f.damage(id,14)==roundi(f.count[id]*Formation.BREAK[expected]*.7*sqrt(f.power[side]/f.power[1-side])))
			u.p=b.at(10,3)
			assert(b.preview(u,b.city)[1]==ceili(f.count[id]*[0.,.15,.2][expected]*.7))
			u.p=b.at(2,1 if k==4 else 7)
		if not r.siege:continue
		var ui=load("res://game/hex/ui.gd").new()
		root.add_child(ui.field)
		ui.start(r,Vector2.ZERO)
		b=ui.b
		var heavy=b.units[base+5]
		var light=b.units[base+4]
		var outpost=b.at(9,3)
		light.p=b.at(8,3)
		b.forts[outpost]=1
		assert(b.attack(light,outpost) and light.k==2 and heavy.k==1)
		heavy.p=b.at(10,3)
		b.forts[b.city]=1
		var snap=ui.scene.snapshot()
		assert(b.attack(heavy,b.city))
		assert(heavy.k==5 and light.k==4 and heavy.done and not heavy.mp and not light.mp)
		ui.scene.animate(snap)
		for t in [.1,.55,.72,1.]:
			ui.scene.age=t*ui.scene.duration
			ui.scene.stage.update_units(ui.scene)
		assert(ui.scene.stage.bodies[base+5][0].get_meta("role")==5)
		b.finish()
		b.finish()
		assert(heavy.mp==4 and light.mp==5)
		ui.field.free()
		var field=load("res://game/battle/formation_field.gd").new()
		root.add_child(field)
		field.arrange(f)
		f.queue=[base+5,base+4]
		f.wall=1
		assert(f.act(14) and f.role(base+5)==5 and f.queue==[base+4])
		field.refresh()
		assert(field.bodies[base+5][0].get_meta("role")==5)
		field.free()
		var horses=rt.units.filter(func(u):return u.mount>=0)
		var horse=horses.front()
		horse.hp=horse.cap*.65
		horse.reload=.8
		horse.route=9.
		var live=load("res://game/battle/warfield.gd").new()
		root.add_child(live)
		live.start(rt)
		rt.impact(0 if side else 1,9999.)
		live.refresh()
		assert(rt.breached and horse.branch==4 and is_equal_approx(horse.hp/horse.cap,.65))
		assert(horse.route==0 and horse.reload==.8 and horses.all(func(u):return u.role==2))
		live.free()
		var early=RTS.new()
		early.setup(r)
		early.finish(false)
		assert(early.result.survivors[-1-side]==r.groups[side].mix)
		print("PASS mirrored attack ",side)
	print("PASS dismount548")
	quit()
