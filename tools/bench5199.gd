extends SceneTree
# Run on a graphics display. Same AI order, simulation steps, HUD and viewport on both builds.
const Catalog=preload("res://game/hex/themes/catalog.gd")
var g
var ui
var out=OS.get_environment("CAPTURE")
var n=int(OS.get_environment("SAMPLES")) if OS.has_environment("SAMPLES") else 18
func _initialize():run.call_deferred()
func sample(label):
	var times=[]
	var prim=0
	var draws=0
	for i in range(-4,n):
		var t=Time.get_ticks_usec()
		ui.advance(ui.scene.duration/(n+6.),Vector2.ZERO)
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		if i>=0:
			times.append((Time.get_ticks_usec()-t)*.001)
			prim+=ui.view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
			draws+=ui.view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	times.sort()
	print("BENCH ",label," ",ui.scene.action," actor=",ui.scene.actor," turn=",ui.b.turn if "turn" in ui.b else ui.b.phase," n=",n," fps=",snappedf(1000.*n/times.reduce(func(a,b):return a+b),.01)," median=",snappedf(times[n/2],.01)," p95=",snappedf(times[ceili(n*.95)-1],.01)," tris=",prim/n," draws=",draws/n)
	if out:root.get_texture().get_image().save_png(out+"-"+label+".png")
func run():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	seed(5199)
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.battles.themes=Catalog.new("")
	g.battles.themes.choose("hero")
	g.begin("wei","228")
	g.panel="选国"
	preload("res://game/controls_test.gd").new().key(g,KEY_F3)
	ui=g.rts
	print("DEVICE ",RenderingServer.get_video_adapter_name()," ",root.size," ",ui.view.size," ",ui.themes.current)
	assert(ui.themes.current=="hero")
	seed(5199)
	var moved=false
	for i in 130:
		var saved=ui.scene.snapshot()
		ui.b.brain.step(ui.b)
		ui.timer=ui.scene.animate(saved)
		if ui.b.trace and ui.scene.actor>=0 and ui.scene.before[ui.scene.actor].k<7:
			if not moved and ui.scene.action=="行军":
				await sample("march")
				moved=true
			elif moved and ui.scene.action in ["盾击","长枪","短兵","冲击","投石","射箭"]:
				await sample("attack")
				ui.scene.stage.close_up(ui.scene.stage.terrain.place(ui.scene.cell))
				ui.scene.refresh_projection()
				ui.scene.age=0.
				ui.timer=ui.scene.duration
				await sample("close")
				print("PASS campaign battle rendering")
				quit()
				return
		ui.scene.tick(5.)
		ui.scene.stage.update_units(ui.scene)
	quit(1)
