extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.tests=true
	g.styles.tests=true
	g.set_process(false)
	seed(5310)
	g.begin("shu","228")
	g.hud.s=g.sim
	g.hud.menu.reset()
	g.selected=[]
	g.follow=false
	g.hidden=true
	g.hud.visible=false
	var dir=OS.get_environment("SHOTS")
	var cases=[["长沙",28,.39,.78],["汉中",30,-.34,.58],["天水",36,.4,.92],["长沙",81,.39,.78],["襄平",29,.32,.72],["洛阳",35,.46,.56],["桂阳",31,.3,.64]]
	for i in mini(cases.size(),int(OS.get_environment("N"))):
		var view=cases[i]
		for c in g.sim.cities.values():
			if c.title!=view[0]:continue
			g.focus=g.sim.point(c.p)
			g.zoom=view[1]
			g.yaw=g.world.facing(c)+view[2] if view[1]<100 else 0.
			g.pitch=view[3]
			g.camera(2.)
			g.world.update(.1,g.cam.position)
			await process_frame
			await RenderingServer.frame_post_draw
			var img=root.get_texture().get_image()
			print(i,c.title,c.level," ",img.get_size()," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," ",img.save_png(dir+"/"+str(i)+".png"))
	quit()
