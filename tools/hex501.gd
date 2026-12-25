extends SceneTree
func _initialize():
	call_deferred("run")

func check(value,why):
	if not value:
		printerr("FAIL ",why)
		quit(1)
		assert(false)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.panel="选国"
	check(g.battles.open(g,"hex",1),"register")
	var ui=g.rts
	var board=load("res://game/hex/board.gd")
	for i in 4:
		ui.command(ui.TRIALS[i])
		var b=ui.b
		check(b.phase==int(i==3),"attacker")
		check(b.units.size()==(21 if i>=2 else 20),"merged")
		g.hud.queue_redraw()
		await process_frame
		await process_frame
		print("buttons ",g.hud.buttons.size())
		if i==0:
			for button in [1,2]:
				var e=InputEventMouseButton.new()
				e.button_index=button
				e.pressed=true
				e.position=ui.point(b.at(1+button,4))
				ui.input(e,[])
			check(b.units[1].p==b.at(3,4),"mouse")
			ui.command("结束")
			check(b.phase==1 and b.turn==1 and b.units[1].mp==0,"end")
		var spec=ui.samples[i].duplicate(true)
		spec.practice=false
		spec.ticket=22
		for ratio in [0.7,1.,1.5,2.,3.]:
			var r=spec.duplicate(true)
			var mix=r.groups[int(r.defending)].mix
			for k in 7:mix[k]=roundi(mix[k]*ratio)
			b=board.new(r)
			for j in 1200:
				if b.winner>=0:break
				b.brain.step(b)
			check(b.winner>=0 and g.sim.encounter.checked_result(r,b.result(),"hex").size()>0,"valid result")
			print(i," x",ratio," winner ",b.winner," round ",b.turn," ",b.reason," ",b.army.total(0),"/",b.army.total(1)," wall ",b.forts.get(b.city,0))
	for level in range(1,6):
		var spec=ui.samples[2].duplicate(true)
		spec.city_level=level
		var b=board.new(spec)
		check(b.limit==16+level*4 and b.forts.size()==9 and b.wall_hp(b.gate)==683,"forts")
		for i in b.limit*2-1:b.finish()
		check(b.winner==-1,"last defense")
		b.finish()
		check(b.winner==1 and b.penalty==350,"timeout")
	var battle=board.new(ui.samples[2])
	var stone=battle.units[6]
	stone.p=battle.at(5,4)
	# Modern siege targets the curtain first. A general and morale can modify damage.
	var shot=battle.preview(stone,battle.gate)
	var expected=ceili(100*3.8*(1.+battle.command_bonus(stone)*.01)*(1.+battle.morale(stone.s).x*.01)*(1.3 if battle.fire_support(stone) else 1.))
	check(shot.size()==3 and shot[0]=="破墙" and shot[1]==expected,"stone range")
	check(battle.attack(stone,battle.gate) and not battle.attack(stone,battle.gate),"one attack")
	check(battle.forts[battle.gate]==683-expected,"wall")
	battle=board.new(ui.samples[0])
	check(battle.move(battle.units[6],battle.at(1,6)),"move artillery")
	battle.units[7].p=battle.at(2,6)
	check(not battle.attack(battle.units[6],battle.at(2,6)),"no mobile shot")
	battle.lose(0,"test")
	check(battle.penalty==175 and battle.army.total(0)==3325,"retreat")
	ui.command("退出")
	check(g.rts==null,"close")
	var s=g.sim
	for defend in [false,true]:
		g.begin("wei","228")
		var city=s.cities[s.home() if defend else s.by_id[s.cfg.starts.shu.capital]]
		var pop=city.pop
		if defend:
			var enemy=s.cities[s.by_id[s.cfg.starts.shu.capital]]
			var officer=enemy.pool.pop_front()
			var army=s.spawn(enemy.p,[officer],1600,"shu","普通步兵",4000)
			check(s.regent.offer(s,s.armies[army],city.p),"offer")
		else:s.contact(s.armies[0],city.p,-1,true)
		g.hud.queue_redraw()
		await process_frame
		await process_frame
		check(g.hud.buttons.any(func(z):return z[1]=="六角战场"),"campaign entrance")
		g.action("六角战场")
		check(g.rts!=null and not g.rts.trial,"campaign")
		ui=g.rts
		check(ui.b.spec.siege and ui.b.spec.defending==defend,"role")
		ui.command("托管")
		for i in 1200:
			ui.advance(1.,Vector2.ZERO)
			if ui.b.winner>=0:break
		var answer=ui.b.result()
		check(s.encounter.checked_result(s.encounter.pending,answer,"hex").size()>0,"ticket")
		ui.command("完成")
		check(s.event.kind=="战报" and s.event.win==answer.win and city.pop<=pop,"settlement")
		check(not s.encounter.accept(s,answer),"duplicate")
	print("HEX PASS")
	quit()
