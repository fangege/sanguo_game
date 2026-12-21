# Run in the Godot debug editor binary with --headless -s tools/scroll5111.gd
extends SceneTree

func _initialize():call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.battles.themes.choose("jade")
	g.hud.menu.art.choice="follow"
	g.fog_choice=true
	g.begin("wu","228")
	var s=g.sim
	var a=s.armies[0]
	var target=a.p+2
	var path=s.path(a.p,target,a.side,a.mix)
	assert(s.sight.enabled and not path.is_empty())
	var before=[g.selected.duplicate(),s.state.day,a.p,a.pos,g.focus,s.points(a)]
	g.styles.apply("scroll",false)
	g.zoom=205
	g.distance=g.zoom
	var draw=load("res://game/controls_test.gd").new()
	await draw.draw(g)
	assert(g.hud.menu.art.current=="scroll" and g.hud.menu.art.painted_cards)
	assert(g.pick(g.unit_xy(a))==a.id)
	var w=g.world
	var hidden=0
	var walls=0
	for p in w.site_nodes:
		assert(w.site_nodes[p].visible==s.sight.seen(p))
		if not s.sight.seen(p):
			hidden+=1
			assert(g.pick(g.screen(w.place(p)))!=10000+p)
			continue
		var c=s.cities[p]
		var pair=w.local_lod.get(c.id)
		if not pair or not pair[1].mesh is QuadMesh:continue
		var pt=g.screen(w.place(p)+g.cam.global_basis.y*pair[1].mesh.size.y*pair[1].scale.x*.5)
		if not Rect2(30,110,1150,515).has_point(pt):continue
		assert(g.pick(pt)==10000+p)
		walls+=1
	assert(hidden>0 and walls>0)
	print("PASS scroll fog sites hidden=",hidden," visible walls picked=",walls," army pick")
	g.action("菜单设置")
	await draw.draw(g)
	assert(g.panel=="菜单设置")
	for id in ["classic","hero","scroll"]:
		assert(g.hud.buttons.any(func(b):return b[1]=="主题/"+id))
		assert(g.hud.buttons.any(func(b):return b[1]=="皮肤/"+id))
	g.panel="选国"
	var opened=g.battles.open(g,"hex",1)
	assert(opened and g.styles.suspended and not g.styles.surface.visible and g.rts.themes.current=="jade")
	g.rts.command("退出")
	await draw.draw(g)
	assert(not g.rts and not g.styles.suspended and g.styles.surface.visible and g.styles.current=="scroll")
	assert(before==[g.selected,s.state.day,a.p,a.pos,g.focus,s.points(a)])
	assert(s.path(a.p,target,a.side,a.mix)==path)
	print("PASS scroll theme settings, separate battle, campaign state and routing")
	quit()
