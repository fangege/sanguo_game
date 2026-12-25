extends SceneTree
# Exercises the same F3 entry, commands and viewport as a player.
var g
var ui
var out=OS.get_environment("CAPTURE")
func _initialize():run.call_deferred()

func shot(label):
	ui.advance(.02,Vector2.ZERO)
	for i in 2:
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	var tris=ui.view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var calls=ui.view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("SHOT ",label," visible primitives=",tris," calls=",calls)
	if out:root.get_texture().get_image().save_png(out+"-"+label+".png")

func run():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.battles.themes.choose("jade")
	g.begin("wu","228")
	g.panel="选国"
	seed(5240)
	preload("res://game/controls_test.gd").new().key(g,KEY_F3)
	ui=g.rts
	ui.command("南方山地")
	await shot("overview")
	ui.command("镜头")
	ui.command("网格")
	await shot("close")
	ui.command("镜头")
	ui.command("网格")
	ui.select(1)
	await shot("move")
	var sample=ui.b.spec.duplicate(true)
	sample.waterway=false
	sample.ground_seed=2531
	ui.start(sample,Vector2.ZERO)
	await shot("dry")
	quit()
