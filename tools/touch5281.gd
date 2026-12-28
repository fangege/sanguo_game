extends SceneTree
func _initialize():go.call_deferred()
func redraw(g):
	g.hud.queue_redraw()
	await process_frame
	await process_frame
func tap(g,action):
	var buttons=g.hud.buttons.filter(func(x):return x[1]==action)
	assert(buttons.size()==1,action)
	g.mobile.tap(g,buttons[0][0].get_center(),false)
func go():
	var profile=load("res://game/shared/profile.gd")
	profile.lite=true
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.mobile.enabled=true
	for action in ["六角演武","演武"]:
		await redraw(g)
		tap(g,action)
		await redraw(g)
		assert(g.rts.trial)
		if action=="六角演武":
			assert(g.battles.active_mode=="hex")
			tap(g,"托管")
			assert(g.rts.auto_play)
			tap(g,"退出")
		else:
			assert(g.battles.active_mode=="rts" and g.rts.paused)
			tap(g,"暂停")
			assert(not g.rts.paused)
			g.rts.close()
		assert(not g.rts and not g.world.visible)
		print("PASS lite touch ",action)
	g.queue_free()
	await create_timer(.5).timeout
	quit()
