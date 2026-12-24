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

func check_legions(ui):
	var stage=ui.scene.stage
	var counts=[12,16,16,14,6,6,2]
	for side in 2:
		for k in 7:
			var rank=stage.bodies[side*7+k][1]
			assert(rank.size()==counts[k])
			var slots=[]
			for soldier in rank:
				var pivot=soldier[0].get_parent()
				assert(pivot.position not in slots)
				slots.append(pivot.position)
				for piece in [soldier[0],soldier[2]]:
					assert(piece.mesh.get_surface_count()==1)
					assert(piece.mesh.get_aabb().size.length()>0.)
			if k in [4,5]:
				var depths={}
				for spot in slots:depths[roundi(spot.z)]=depths.get(roundi(spot.z),0)+1
				assert(depths.size()==(3 if k==4 else 2))
	var skin=ui.style
	for key in ["brocade","pasture","scroll"]:
		var tex=preload("res://game/hex/themes/jade.gd").artwork(key)
		assert(tex!=null and tex.get_width()>1024)
	var bridge=stage.terrain.bridge()
	var spans=[]
	for row in [1,4,7]:
		var shape=skin.crossing(bridge,row)
		assert(shape.get_surface_count()==1 and shape not in spans)
		spans.append(shape)
	var a=ui.b.at(4,4)
	for i in 6:
		var v=ui.shape(a,47.95)
		var w=ui.shape(a+skin.ACROSS[i],47.95)
		assert(v[i].distance_to(w[(i+4)%6])<.4)
	print("PASS ",ui.themes.current," rank shapes, mesh data, and visuals")

func check_panels(g,ui):
	var buttons=g.hud.buttons
	for i in buttons.size():
		var rect=buttons[i][0]
		assert(Rect2(0,0,1440,810).encloses(rect))
		for j in i:assert(not rect.intersects(buttons[j][0]))
		for p in ui.b.land:assert(not rect.has_point(ui.point(p)))
	var stage=ui.scene.stage
	var painted=ui.themes.current=="ink"
	assert(stage.has_node("InkWash")==painted)
	assert((ui.style.wash_shader!=null)==painted)
	if painted:
		assert(stage.get_node("InkWash").mouse_filter==Control.MOUSE_FILTER_IGNORE)
		assert(stage.get_node("InkWash").size==Vector2(ui.view.size))
	check_legions(ui)
	var batches=0
	var trees=0
	for node in stage.get_children():
		if node is MultiMeshInstance3D and node!=stage.sparks:
			batches+=1
			trees+=node.multimesh.instance_count
	assert(batches>0 and trees>batches and stage.flags.size()==14)
	print("PASS terrain batches=",batches," instances=",trees)
	for y in 9:
		var v=stage.terrain.flat(ui.b.at(6,y))
		assert(absf(stage.terrain.water_center(v.y)-v.x)<.001)
		if y in [1,4,7]:
			assert(ui.b.land[ui.b.at(6,y)]=="桥梁")
			assert(stage.terrain.place(ui.b.at(6,y)).y>0.)
		for side in [-1,1]:
			assert(stage.terrain.level(v.x+side*4.6,v.y)>-.3)
	print("PASS ",ui.themes.current," toolbar bounds, standards, channel and crossings")

func run():
	if FileAccess.file_exists(PREF):DirAccess.remove_absolute(PREF)
	var themes=Catalog.new(PREF)
	assert(themes.current=="jade" and themes.PACKS.keys()==["jade","ink","hero"])
	assert(not ResourceLoader.exists("res://game/hex/themes/classic.gd"))
	var cfg=ConfigFile.new()
	for value in ["classic","old_skin",17,"jade","ink"]:
		cfg.set_value("battle","theme",value)
		assert(cfg.save(PREF)==OK)
		assert(Catalog.new(PREF).current==("ink" if value is String and value=="ink" else "jade"))
	themes.choose("classic")
	assert(themes.current=="jade" and Catalog.new(PREF).current=="jade")
	var jade_pic=themes.preview()
	assert(jade_pic.size()==2 and jade_pic[1].size.aspect()==3.)
	print("PASS fresh install, classic migration, missing and invalid themes")
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.battles.themes=themes
	g.begin("wei","228")
	var strategy=g.styles.current
	var skin=g.hud.menu.art.choice
	g.action("菜单设置")
	await redraw(g)
	controls.hit_button(g,"战场主题/ink")
	assert(themes.current=="ink" and Catalog.new(PREF).current=="ink")
	assert(themes.preview()[0]!=jade_pic[0])
	await redraw(g)
	controls.hit_button(g,"战场主题/hero")
	assert(themes.current=="hero" and Catalog.new(PREF).current=="hero")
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
	check_panels(g,ui)
	check_hits(ui)
	var unit=b.units[4]
	controls.click(g,ui.point(unit.p))
	assert(ui.selected==4)
	var reach=ui.area.duplicate()
	var path=ui.paths.duplicate()
	await redraw(g)
	var buttons=g.hud.buttons.duplicate(true)
	controls.hit_button(g,"战场换肤")
	assert(ui.b==b and ui.selected==4 and ui.style.region.size.x==1440 and themes.current=="ink")
	assert(ui.area==reach and ui.paths==path)
	await redraw(g)
	check_panels(g,ui)
	check_hits(ui)
	assert(buttons==g.hud.buttons)
	print("PASS identical controls on selected cavalry")
	var dest=b.at(4,1)
	assert(dest in reach)
	var mp=unit.mp
	controls.click(g,ui.point(dest),MOUSE_BUTTON_RIGHT)
	assert(unit.p==dest and unit.mp==mp-reach[dest] and ui.scene.active())
	var wait_time=ui.timer
	controls.key(g,KEY_F8)
	assert(themes.current=="hero" and ui.scene.active() and ui.timer==wait_time)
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
		for id in themes.PACKS:
			themes.choose(id)
			seed(5101+i)
			ui.start(ui.samples[i].duplicate(true),Vector2.ZERO)
			check_hits(ui)
			b=ui.b
			# Counter rolls and plague use a battle-local generator, separate from seed().
			b.arts.rng.seed=5101+i
			var trace=[]
			for step in 2500:
				if b.winner>=0:break
				b.brain.step(b)
				trace.append([b.turn,b.phase,b.army.count.duplicate(),b.forts.duplicate(),b.note])
			assert(b.winner>=0)
			runs.append([trace,b.result()])
			controls.key(g,KEY_F8)
			assert(themes.current==id)
		assert(runs[0]==runs[1] and runs[0]==runs[2])
		print("PASS ",ui.TRIALS[i]," actions=",runs[0][0].size()," turns=",b.turn," winner=",b.winner)
	ui.command("完成")
	assert(g.rts==null)
	g.queue_free()
	DirAccess.remove_absolute(PREF)
	await process_frame
	quit()
