extends SceneTree
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("ma","190")
	var controls=load("res://game/controls_test.gd").new()
	var s=g.sim
	g.action("全图")
	await controls.draw(g)
	if g.hud.dock_hits.size()!=s.river.docks.size():print("FAIL atlas ",g.hud.dock_hits.size());quit(1);return
	g.action("全图")
	for p in [1382,1068,s.by_id["mp"],s.river.seaports.keys()[0]]:
		g.hover=30000+p
		await controls.draw(g)
		g.panel="渡口"
		g.selected_build=p
		await controls.draw(g)
		if not g.hud.buttons.any(func(row):return row[1]=="关闭"):print("FAIL bank ",p);quit(1);return
		g.panel=""
	print("PASS atlas ",s.river.docks.size()," docks, neutral/city/inland port/coastal tooltips and dialogs")
	g.queue_free()
	await process_frame
	quit()
