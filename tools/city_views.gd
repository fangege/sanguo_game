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
	var cases=[["洛阳",35,.46,.56],["长安",36,-.39,.59],["成都",43,.31,.69],["长沙",32,.5,.64],["汉中",116,0.,.78],["洛阳",92,.31,.72],["武威",44,.36,.64],["襄平",45,.42,.66],["桂阳",31,.3,.64],["许昌",45,-.32,.63]]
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
