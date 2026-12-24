extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("shu")
	g.styles.apply("hero",false)
	var a=g.sim.armies[0]
	g.focus=g.location(a)
	g.smooth=g.focus
	g.zoom=22.
	g.distance=22.
	g.pitch=.79
	g.yaw=-.60
	g.camera(1.)
	g.world.update(.38,g.cam.position)
	g.hud.queue_redraw()
	for j in 4:await RenderingServer.frame_post_draw
	var squad=g.world.mounts[0]
	print("MAP ",squad.visible," ",squad.get_child_count()," ",squad.get_child(0).rider.multimesh.mesh.resource_name)
	root.get_texture().get_image().save_png(OS.get_environment("CAPTURE")+".png")
	quit()
