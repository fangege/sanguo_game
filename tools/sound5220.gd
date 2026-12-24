extends SceneTree
var checks=0
var failures=0
var heard=[]
var ui
var audio
var capture=AudioEffectCapture.new()
var saw={}
var g

func _initialize():run.call_deferred()

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func on_cue(n,x):
	heard.append(n)
	saw[n]=x

func reset(i):
	ui.start(ui.samples[i].duplicate(true),Vector2.ZERO)
	audio.stop()
	heard.clear()
	return ui.b

func issue(u,p,moving=false):
	heard.clear()
	var snap=ui.scene.snapshot()
	var ok=ui.b.move(u,p) if moving else ui.b.attack(u,p)
	check(ok,"order "+str(u.id)+" "+u.skill)
	if ok:ui.timer=ui.animate_order(snap)

func advance_to(frac):
	ui.step_view(maxf(0.,(ui.scene.duration*frac-ui.scene.age)/ui.pace))

func require_sound(id,tag):
	check(id in heard,tag+" "+str(heard))

func press():
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_M
	ui.input(e,[])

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
	audio=ui.sound
	audio.settings_path=""
	audio.level=2
	audio.stop()
	audio.played.connect(on_cue)
	audio.settings_path="user://temporary_hex_volume_"+str(OS.get_process_id())+".cfg"
	press()
	var cfg=ConfigFile.new()
	check(cfg.load(audio.settings_path)==OK and cfg.get_value("hex","volume")==0,"mute saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(audio.settings_path))
	audio.settings_path=""
	audio.level=2
	check(audio.clips.size()==17 and audio.voices.size()==8,"assets and pool")
	# Real engine mixer, not the playback signal. Includes main viewport panning.
	capture.buffer_length=1.
	AudioServer.add_bus_effect(0,capture)
	await create_timer(.15).timeout
	for i in range(1,18):
		audio.stop()
		await create_timer(.07).timeout
		capture.clear_buffer()
		audio.play(i,300. if i%2==0 else 1140.)
		await create_timer(.66 if i in [5,13] else .36).timeout
		var data=capture.get_buffer(capture.get_frames_available())
		var peak=Vector2.ZERO
		for sample in data:
			peak=peak.max(sample.abs())
		print("MIX ",i," ",data.size()," ",peak)
		check(data.size()>0 and peak.length()>.003,"decoded "+str(i))
		check(peak.x>peak.y if i%2==0 else peak.x<peak.y,"pan "+str(i))
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	saw.clear()
	var b=reset(2)
	var gun=b.units[6]
	gun.p=b.at(5,4)
	b.forts[b.gate]=1
	issue(gun,b.gate)
	advance_to(.17)
	check(not heard,"no premature launch")
	advance_to(.19)
	check(heard==[10],"launch")
	ui.command("暂停")
	ui.step_view(3.)
	check(audio.suspended and ui.scene.time()<.20 and heard==[10],"pause")
	ui.command("战场换肤")
	check(audio.voices.size()==8,"theme keeps pool")
	ui.command("暂停")
	advance_to(.6)
	check(heard==[10,4],"gate break")
	advance_to(1.)
	ui.step_view(.1)
	check(heard.count(4)==1 and heard.count(11)==1,"one break")
	b=reset(2)
	gun=b.units[6]
	gun.p=b.at(5,4)
	b.forts[b.gate]=2000
	b.wall_max[b.gate]=2000
	b.units[17].p=gun.p
	b.bind_at(b.units[17])
	issue(gun,b.gate)
	advance_to(1.)
	require_sound(9,"intact gate")
	require_sound(12,"fire support")
	check(4 not in heard,"no false breach")
	b=reset(2)
	gun=b.units[6]
	gun.p=b.at(5,3)
	var wall=b.at(8,3)
	b.forts[wall]=1
	issue(gun,wall)
	advance_to(1.)
	require_sound(11,"wall")
	check(4 not in heard,"distinguish stone and wood")
	b=reset(0)
	issue(b.units[4],b.at(3,1),true)
	require_sound(2,"cavalry")
	advance_to(1.)
	issue(b.units[0],b.at(3,3),true)
	require_sound(8,"infantry")
	advance_to(1.)
	for k in [0,1,2,3,4,5,6]:
		b=reset(0)
		var troop=b.units[k]
		troop.p=b.at(4,4)
		var victim=b.units[7]
		victim.p=b.at(6 if k in [3,6] else 5,4)
		ui.pace=4
		issue(troop,victim.p)
		ui.step_view(1.)
		require_sound([7,9,7,14,2,2,11][k],"attack "+str(k))
		if k==3:check(heard==[3,14],"release before hit even after frame skip")
		if k in [4,5]:require_sound(9,"charge")
		if k==6:require_sound(10,"sling")
	for name in ["斩将","射将"]:
		b=reset(1)
		var hero=b.units[16]
		hero.p=b.at(4,4)
		b.units[18].p=b.at(5,4)
		hero.skill=name
		issue(hero,b.units[18].p)
		advance_to(1.)
		require_sound(7 if name=="斩将" else 3,name)
		check((2 in heard)==(name=="斩将"),"charge only")
	b=reset(0)
	issue(b.units[4],b.at(3,1),true)
	ui.command("暂停")
	check(audio.voices.any(func(v):return v.deferred_start or v.node.stream_paused),"same frame pause")
	await create_timer(.12).timeout
	check(not audio.voices.any(func(v):return v.node.playing),"no delayed start")
	ui.command("暂停")
	await create_timer(.12).timeout
	check(audio.voices.any(func(v):return v.node.playing),"pending voice resumed")
	ui.command("暂停")
	check(audio.voices.any(func(v):return v.node.stream_paused),"pause active horse")
	ui.command("暂停")
	check(not audio.voices.any(func(v):return v.node.stream_paused),"resume")
	ui.command("音效")
	check(not audio.voices.any(func(v):return v.node.playing),"stop moving horse")
	ui.command("音效")
	ui.command("音效")
	for i in [4,5]:
		for id in [15,16,17]:
			b=reset(i)
			for plan in b.units[id].plans:
				b=reset(i)
				b.arts.rng.seed=100
				var actor=b.units[id]
				actor.skill=plan
				var p=b.units[7].p
				if plan=="救治":p=b.units[16].p
				if plan=="东风":p=actor.p
				issue(actor,p)
				advance_to(1.)
				require_sound(audio.SPELLS[plan][0],plan)
	b=reset(0)
	press()
	check(audio.level==0 and not audio.voices.any(func(v):return v.node.playing),"mute")
	issue(b.units[4],b.at(3,1),true)
	advance_to(1.)
	check(heard.is_empty(),"mute blocks")
	press()
	check(audio.level==1,"low")
	press()
	check(audio.level==2,"normal")
	ui.command("结束")
	require_sound(1,"finish")
	heard.clear()
	ui.pace=4
	for i in 10:ui.step_view(.5)
	check(heard.size()>0,"AI emits")
	check(audio.voices.size()==8,"bounded")
	b=reset(0)
	b.end(0,"test")
	ui.step_view(.1)
	ui.step_view(.1)
	check(heard==[16],"victory once")
	b=reset(0)
	b.end(1,"test")
	ui.step_view(.1)
	check(heard==[17],"defeat")
	ui.command("退出")
	check(audio.cues.is_empty() and not audio.voices.any(func(v):return v.node.playing),"cleanup")
	check(saw.size()==17,"all game events")
	print("SOUND5220 checks=",checks," failures=",failures," events=",saw.keys())
	g.queue_free()
	await process_frame
	quit(int(failures>0))
