extends SceneTree

var checks=0
var errors=0
func check(ok,what):
	checks+=1
	if not ok:
		errors+=1
		push_error(what)

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.battles.themes.path=""
	for raw in [0,1,2,3]:
		g.difficulty=raw
		g.romance_choice=50
		check(g.battles.open(g,"hex",true),"trial")
		var ui=g.rts
		for item in ui.samples:check(item.difficulty==raw,"sample")
		ui.command("计策一")
		var b=ui.b
		check(b.brain.level(b)==mini(raw,2),"trial difficulty")
		ui.select(15)
		ui.command("将技")
		var h=b.units[15]
		var target=b.units[7].p
		for skin in 2:
			ui.pointer=ui.point(target)
			g.hud.queue_redraw()
			await process_frame
			await process_frame
			var preview=ui.display_state(h,target,true)
			check(preview.combat and "格" in preview.label and "燃烧" in preview.hint and "识破" in preview.risk,"forecast")
			check(ui.b==b and not h.used and ui.b.brain.level(b)==mini(raw,2),"theme continuity")
			ui.command("战场换肤")
		ui.command("退出")
		await process_frame
	g.difficulty=3
	g.begin("wei","228")
	var s=g.sim
	g.difficulty=0
	var city=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	s.contact(s.armies[0],city.p,-1,true)
	check(g.battles.open(g,"hex"),"campaign siege")
	var board=g.rts.b
	check(board.spec.difficulty==3 and board.brain.level(board)==2,"saved level overrides menu")
	for i in 1450:
		if board.winner>=0:break
		board.brain.step(board)
	check(board.winner>=0,"campaign end")
	var result=board.result()
	g.rts.command("完成")
	check(not g.rts and s.event.kind=="战报" and not s.encounter.accept(s,result),"settle once")
	g.queue_free()
	await process_frame
	print("UI checks=",checks," failures=",errors)
	quit(1 if errors else 0)
