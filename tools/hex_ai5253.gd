extends SceneTree

func _initialize():run.call_deferred()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("shu","228")
	var n=0
	var fails=0
	var tier=int(OS.get_cmdline_user_args()[0])
	for trial in [1,3,4]:
		seed(5253+trial)
		var req=g.sim.encounter.build(g.sim,trial)
		req.difficulty=tier
		var b=load("res://game/hex/board.gd").new(req)
		var actions=0
		while actions<2000 and b.winner<0:
			b.brain.step(b)
			actions+=1
		print("AI ",tier," trial ",trial," winner ",b.winner," round ",b.turn," steps ",actions," ",b.reason)
		n+=1
		if b.winner not in [0,1] or actions>=2000:fails+=1
	print("FINISHED ",n-fails,"/",n)
	g.queue_free()
	await process_frame
	quit(1 if fails else 0)
