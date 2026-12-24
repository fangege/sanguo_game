extends SceneTree
# One optional integer limits the run to a single first-side tier.
const Board=preload("res://game/hex/board.gd")
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	seed(5211)
	g.battles.open(g,"hex",1)
	var sample=g.rts.samples[0].duplicate(true)
	var args=OS.get_cmdline_user_args()
	g.queue_free()
	await process_frame
	for a in 3:
		if args and a!=int(args[0]):continue
		for d in 3:
			for terrain in 4:
				for i in 3:
					var req=sample.duplicate(true)
					req.ground=terrain
					req.ground_seed=5210+i
					req.hex_romance=0
					var b=Board.new(req)
					b.arts.rng.seed=5210+i
					var steps=0
					while b.winner<0 and steps<2000:
						b.spec.difficulty=[a,d][b.phase]
						b.brain.step(b)
						steps+=1
					if b.winner<0 or b.army.attacker!=0 or b.city!=b.VOID:
						push_error("Invalid field test")
						quit(1)
						return
					print("FIELD,",terrain,",",req.ground_seed,",",a,",",d,",",b.winner,",",b.turn,",",b.reason)
	quit()
