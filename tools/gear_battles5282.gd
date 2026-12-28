extends SceneTree
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	var ui=load("res://game/controls_test.gd").new()
	var s=g.sim
	for mode in ["六角战场","手动战斗","自动战斗"]:
		g.begin("shu")
		s.rng.seed=436
		var n=s.armies[0].names[0]
		var hero=s.heroes[n]
		for p in [["刀",0],["铁甲",1],["马",2],["兵书",1]]:
			var item=s.armory.create(s.state,p[0],p[1])
			s.state.vaults.shu.append(item)
			assert(s.armory.swap(s,n,s.armory.slot(item),item.id))
		var old=hero.loadout.duplicate(true)
		var bonus=s.armory.bonus(hero)
		var base=s.cities[s.by_id[s.cfg.starts.wei.capital]]
		var uid=s.spawn(base.p,[base.pool.pop_front()],160,"wei","普通步兵",200)
		s.contact(s.armies[0],base.p,uid)
		s.event.aids=[]
		await ui.draw(g)
		ui.hit_button(g,mode)
		if mode=="六角战场":
			var b=g.rts.b
			assert(b.spec.heroes[n].gear==bonus)
			for step in 2000:
				if b.winner>=0:break
				b.brain.step(b)
			assert(b.winner>=0)
			g.rts.command("完成")
		elif mode=="手动战斗":
			g.rts.model.finish(true)
			g.rts.close()
		assert(s.event.kind=="战报" and s.event.gear_result.broken.is_empty())
		assert(old==hero.loadout and s.armory.bonus(hero)==bonus)
		print("PASS ",mode," 4 items retained")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
