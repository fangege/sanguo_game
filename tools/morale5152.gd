extends SceneTree

# Check the presentation layer on real exercise boards without changing any saved game.
var checks=0
var failures=0

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.battles.themes.path=""
	g.romance_choice=100
	check(g.battles.open(g,"hex",true),"open trial")
	var ui=g.rts
	var font=g.hud.font
	for label in ["攻+38%","防+37%","攻+0%","防+0%"]:
		check(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=65,"stat fits")
	check(font.get_string_size("我方士气",HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=80,"title fits")
	check(font.get_string_size("AI 困难  ·  演绎 100%",HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<177,"AI fits")
	for key in ["野战","攻城","守城"]:
		ui.command(key)
		var b=ui.b
		b.arts.wind=[2,2]
		var left=1 if key=="守城" else 0
		for skin in 2:
			g.hud.queue_redraw()
			await process_frame
			await process_frame
			var sides=ui.morale_state().sides
			for i in 2:
				var item=sides[i]
				var expected=left if i==0 else 1-left
				check(item.side==expected,"attacker left")
				check(item.title==("我方士气" if expected==0 else "敌方士气"),"perspective")
				check(item.bonus==([Vector2i(20,28),Vector2i(12,10)][expected]),"starting team")
				check(not item.rect.intersects(ui.AI_TAG) and item.rect.end.y<88 and item.rect.position.y>=50,"banner clearance")
				ui.pointer=item.rect.get_center()
				check(not ui.on_map(ui.pointer) and ui.pick()==b.VOID,"no orders through morale")
			check(not ui.on_map(ui.AI_TAG.get_center()),"no orders through AI tag")
			for cell in b.land:
				var spot=ui.point(cell)
				check(not ui.MORALE[0].has_point(spot) and not ui.MORALE[1].has_point(spot),"overview cell center")
			ui.command("战场换肤")
			check(ui.b==b and ui.morale_state().sides==sides,"theme continuity")
		var sc=ui.scene
		sc.before=b.units.duplicate(true)
		sc.actor=18
		sc.action="斩将"
		sc.duration=1.
		sc.impact=.48
		sc.age=.2
		b.units.erase(16)
		check(ui.morale_state().sides[left].bonus==Vector2i(20,28),"before Zhang Fei leaves")
		sc.age=.5
		check(ui.morale_state().sides[left].bonus==Vector2i(15,26),"after Zhang Fei leaves")
		check(ui.morale_state().sides[1-left].bonus==Vector2i(12,10),"other side unchanged")
		sc.actor=-1
		b.units.erase(15)
		b.units.erase(17)
		check(ui.morale_state().sides[left].bonus==Vector2i.ZERO,"no officers")
	ui.command("退出")
	g.queue_free()
	await process_frame
	print("Morale HUD checks=",checks," failures=",failures)
	quit(1 if failures else 0)
