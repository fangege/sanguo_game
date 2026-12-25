extends SceneTree
var g
func _initialize():run.call_deferred()

func capture(label,center,dist,angle,bearing,hide=true):
	g.focus=center
	g.smooth=center
	g.zoom=dist
	g.distance=dist
	g.pitch=angle
	g.yaw=bearing
	g.hidden=hide
	g.camera(1.)
	g.world.update(.23,g.cam.position)
	g.hud.queue_redraw()
	for i in 2:await RenderingServer.frame_post_draw
	print("MAP ",label," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," calls")
	root.get_texture().get_image().save_png(OS.get_environment("CAPTURE")+"-"+label+".png")

func run():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	seed(5250)
	g.begin("shu","228")
	g.styles.apply("classic",false)
	g.follow=false
	await capture("guilin",Vector2(665,558),91.,.69,.06)
	await capture("valley",Vector2(667,546),76.,.52,.08)
	await capture("jiangzhou",Vector2(567,420),84.,.84,-.35,false)
	await capture("chengdu",Vector2(455,409),69.,.51,.34)
	await capture("nanling",Vector2(798,520),134.,.94,0.)
	quit()
