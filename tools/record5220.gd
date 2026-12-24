extends SceneTree
var g
var ui
func _initialize():run.call_deferred()
func record_action(u,p,move=false):
	var snap=ui.scene.snapshot()
	var ok=ui.b.move(u,p) if move else ui.b.attack(u,p)
	if not ok:
		push_error("order "+str(u.id))
		quit(1)
		return
	ui.timer=ui.animate_order(snap)
	print(ui.scene.action)
	while ui.scene.active():
		await process_frame
		ui.step_view(root.get_process_delta_time())
	await create_timer(.24).timeout
func run():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.battles.open(g,"hex",3)
	ui=g.rts
	var b=ui.b
	ui.sound.level=2
	ui.sound.stop()
	var rec=AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,rec)
	await create_timer(.2).timeout
	rec.set_recording_active(true)
	await create_timer(.15).timeout
	ui.sound.reset(b)
	await create_timer(1.1).timeout
	await record_action(b.units[4],b.at(5,1),true)
	b.units[7].p=b.at(5,2)
	await record_action(b.units[4],b.units[7].p)
	b.units[3].p=b.at(6,4)
	b.units[17].p=b.at(6,4)
	b.bind_at(b.units[17])
	await record_action(b.units[3],b.gate)
	b.units[6].p=b.at(5,4)
	b.forts[b.gate]=20
	await record_action(b.units[6],b.gate)
	await create_timer(1.6).timeout
	rec.set_recording_active(false)
	var clip=rec.get_recording()
	print("RECORD ",clip.get_length()," ",clip.save_to_wav(OS.get_cmdline_user_args()[0]))
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	g.queue_free()
	await process_frame
	quit()
