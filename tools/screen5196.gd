extends SceneTree
const Board=preload("res://game/hex/board.gd")
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.battles.open(g,"hex",1)
	var ui=g.rts
	var exposed=0
	var lost=0
	var battles=0
	var actions=0
	var observations=0
	for tier in 3:
		for i in 4:
			for terrain in 4:
				var req=ui.samples[i].duplicate(true)
				req.difficulty=tier
				req.ground=terrain
				req.ground_seed=5196+i
				for group in req.groups:
					if group.slot<0:group.names=group.names.slice(0,1)
				seed(5196+i)
				var b=Board.new(req)
				b.arts.rng.seed=5196+i
				battles+=1
				for step in 250:
					if b.winner>=0 or b.turn>3:break
					var side=b.phase
					b.brain.step(b)
					actions+=1
					if b.phase!=side:
						for u in b.units.values():
							if u.s!=side or u.k!=7:continue
							observations+=1
							if u.bound>=0 or b.wall_hp(u.p)>0:continue
							for enemy in b.units.values():
								if enemy.s!=side and b.dist(u.p,enemy.p)<=2:
									exposed+=1
									break
				if b.unled(0) or b.unled(1):lost+=1
		print("cumulative tier=",tier," battles=",battles," actions=",actions," exposed=",exposed," observations=",observations," unled=",lost)
	g.queue_free()
	await process_frame
	quit()
