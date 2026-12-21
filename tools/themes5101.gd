extends SceneTree
const Catalog=preload("res://game/hex/themes/catalog.gd")
const PREF="user://theme5101.test"
var controls=preload("res://game/controls_test.gd").new()

func _initialize():
	call_deferred("run")

func redraw(g):
	g.hud.queue_redraw()
	await process_frame
	await process_frame

func check_hits(ui):
	for p in ui.b.land:
		ui.pointer=ui.point(p)
		assert(ui.pick()==p,str(p)+" "+str(ui.pointer))

func run():
	if FileAccess.file_exists(PREF):DirAccess.remove_absolute(PREF)
	var themes=Catalog.new(PREF)
	assert(themes.current=="classic")
	var cfg=ConfigFile.new()
	cfg.set_value("battle","theme","old_skin")
	cfg.save(PREF)
	assert(Catalog.new(PREF).current=="classic")
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.battles.themes=themes
	g.begin("wei","228")
	var strategy=g.styles.current
	var skin=g.hud.menu.art.choice
	g.action("菜单设置")
	await redraw(g)
	controls.hit_button(g,"战场主题/jade")
	assert(themes.current=="jade" and Catalog.new(PREF).current=="jade")
	assert(g.styles.current==strategy and skin==g.hud.menu.art.choice)
	await redraw(g)
	controls.click(g,Vector2(720,625))
	assert(g.panel=="")
	print("PASS defaults, unknown preference, menu, persistence, map and menu independence")
	g.panel="选国"
	controls.key(g,KEY_F3)
	var ui=g.rts
	var b=ui.b
	await redraw(g)
	assert(ui.style.region.size.x==1440)
	check_hits(ui)
	var unit=b.units[4]
	controls.click(g,ui.point(unit.p))
	assert(ui.selected==4)
	var reach=ui.area.duplicate()
	var path=ui.paths.duplicate()
	controls.hit_button(g,"战场换肤")
	assert(ui.b==b and ui.selected==4 and ui.style.region.size.x==1140)
	assert(ui.area==reach and ui.paths==path)
	check_hits(ui)
	var dest=b.at(4,1)
	assert(dest in reach)
	var mp=unit.mp
	controls.click(g,ui.point(dest),MOUSE_BUTTON_RIGHT)
	assert(unit.p==dest and unit.mp==mp-reach[dest] and ui.scene.active())
	var wait_time=ui.timer
	controls.key(g,KEY_F8)
	assert(themes.current=="jade" and ui.scene.active() and ui.timer==wait_time)
	assert(unit.p==dest and ui.selected==4 and ui.b==b)
	ui.advance(3.,Vector2.ZERO)
	controls.key(g,KEY_V)
	controls.key(g,KEY_P)
	controls.key(g,KEY_G)
	var old=ui.scene.stage.shift
	var lens=ui.scene.stage.zoom
	controls.key(g,KEY_F8)
	assert(ui.scene.stage.cinematic and ui.scene.stage.shift==old and ui.scene.stage.zoom==lens)
	assert(ui.paused and not ui.grid and ui.selected==4)
	controls.key(g,KEY_HOME)
	controls.key(g,KEY_P)
	await redraw(g)
	controls.hit_button(g,"结束")
	assert(b.phase==1)
	controls.key(g,KEY_F8)
	assert(ui.b==b and b.phase==1 and b.turn==1)
	print("PASS 117 cells per theme, click, F8, cavalry move, animation, zoom, pause, grid, end turn")
	ui.command("野战")
	b=ui.b
	var hero=b.units[15]
	var cav=b.units[4]
	controls.click(g,ui.point(hero.p))
	controls.click(g,ui.point(cav.p),MOUSE_BUTTON_RIGHT)
	ui.advance(3.,Vector2.ZERO)
	assert(hero.bound==4 and b.aura(cav)>0 and b.aura(b.units[3])==0)
	controls.key(g,KEY_F8)
	assert(ui.scene.stage.aura_fx[4].visible and not ui.scene.stage.aura_fx[3].visible)
	controls.click(g,ui.point(cav.p))
	assert(ui.selected==4)
	controls.click(g,ui.point(b.at(2,2)),MOUSE_BUTTON_RIGHT)
	ui.advance(3.,Vector2.ZERO)
	controls.key(g,KEY_F8)
	assert(hero.p==cav.p and hero.p==b.at(2,2) and hero.bound==4)
	controls.click(g,ui.point(hero.p))
	assert(ui.selected==15)
	controls.click(g,ui.point(b.at(1,2)),MOUSE_BUTTON_RIGHT)
	ui.advance(3.,Vector2.ZERO)
	assert(hero.bound==-1 and b.aura(cav)==0 and not ui.scene.stage.aura_fx[4].visible)
	print("PASS bind, local buff, travel, detach and aura visibility across switches")
	for ground in 4:
		var request=ui.samples[0].duplicate(true)
		request.ground=ground
		request.ground_seed=5101
		ui.start(request,Vector2.ZERO)
		check_hits(ui)
		var land=ui.b.land.duplicate()
		ui.select(4)
		var costs=ui.area.duplicate()
		controls.key(g,KEY_F8)
		check_hits(ui)
		assert(ui.b.land==land and ui.area==costs)
		await redraw(g)
	print("PASS plain, hills, mountain, marsh projections and movement costs")
	for i in 4:
		var runs=[]
		for id in ["classic","jade"]:
			themes.choose(id)
			seed(5101+i)
			ui.start(ui.samples[i].duplicate(true),Vector2.ZERO)
			check_hits(ui)
			b=ui.b
			var trace=[]
			for step in 2500:
				if b.winner>=0:break
				b.brain.step(b)
				trace.append([b.turn,b.phase,b.army.count.duplicate(),b.forts.duplicate(),b.note])
			assert(b.winner>=0)
			runs.append([trace,b.result()])
			controls.key(g,KEY_F8)
			assert(themes.current==id)
		assert(runs[0]==runs[1])
		print("PASS ",ui.TRIALS[i]," actions=",runs[0][0].size()," turns=",b.turn," winner=",b.winner)
	ui.command("完成")
	assert(g.rts==null)
	g.queue_free()
	DirAccess.remove_absolute(PREF)
	await process_frame
	quit()
