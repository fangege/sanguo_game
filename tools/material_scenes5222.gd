extends SceneTree
func _initialize():run.call_deferred()

func capture(label):
	for frame in 2:await RenderingServer.frame_post_draw
	var shot=root.get_texture().get_image()
	assert(not shot.is_empty())
	if OS.get_environment("CAPTURE"):
		shot.save_png(OS.get_environment("CAPTURE")+"-"+label+".png")
	print("CAPTURE ",label)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	for style in ["hero","classic","scroll"]:
		g.styles.apply(style,false)
		g.chengdu()
		g.pitch=.52
		g.distance=46.
		g.zoom=46.
		g.hidden=true
		g.camera(1.)
		g.world.update(.25,g.cam.position)
		await capture("map-"+style)
	g.hidden=false
	g.panel="选国"
	g.battles.open(g,"hex",3)
	var ui=g.rts
	for style in ["hero","jade","ink"]:
		ui.themes.choose(style)
		var req=ui.samples[2].duplicate(true)
		req.city_level=4
		ui.start(req,Vector2.ZERO)
		g.hud.queue_redraw()
		await capture("siege-"+style)
	quit()
