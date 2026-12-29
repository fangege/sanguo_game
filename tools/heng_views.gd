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
	var cases=[[37.,0.,.49],[36.,.32,.73],[60.,0.,.84],[34.,-.55,.53],[45.,2.7,.8],[105.,0.,.84],[25.,.155,.405]]
	var cell=g.sim.summits.find_key("南岳·衡山")
	var earth=g.world.geography.summit_hits[cell][0]
	print("peak ",cell," ",earth.position," ",earth.scale," ",earth.mesh.get_aabb()," FOV ",g.cam.fov)
	for x in [-6.,-3.,0.,3.,6.]:
		var heights=[]
		for z in [-6.,-3.,0.,3.,6.]:
			heights.append(snappedf(g.world.ground(g.world.logical_map(Vector2(earth.position.x+x,earth.position.z+z)))-earth.position.y,.01))
		print(x," ",heights)
	for i in mini(cases.size(),int(OS.get_environment("N"))):
		var view=cases[i]
		g.focus=g.sim.point(cell)
		g.zoom=view[0]
		g.yaw=view[1]
		g.pitch=view[2]
		g.camera(2.)
		if i==6:g.cam.position.y+=2.78
		g.world.update(.1,g.cam.position)
		await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		print(i," ",img.get_size()," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," ",img.save_png(dir+"/"+str(i)+".png"))
	quit()
