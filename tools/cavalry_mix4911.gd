extends "cavalry_sim.gd"
func army(heavy):
	var v=[]
	for j in 7:v.append(0 if j in [4,5] else rng.randi_range(1500,10000))
	var a=Protocol.portion(v,3500)
	a[4]=1500-heavy
	a[5]=heavy
	return a

func _initialize():
	sim=load("res://game/strategy/campaign.gd").new()
	var req=sim.encounter.build(sim,1)
	req.practice=false
	req.ticket=1
	for g in req.groups:g.names=["张飞","赵云","诸葛亮"]
	for heavy in [0,250,500,750,1000,1250,1500]:
		rng.seed=491102
		var wins=0
		for i in 100:
			var saved=rng.state
			for swap in 2:
				rng.state=saved
				var a=army(500 if swap else heavy)
				var b=army(heavy if swap else 500)
				for first in 2:
					wins+=fight(req,b if swap else a,a if swap else b,first)[0]
		print("MIX ",heavy," wins ",wins," /400")
		if heavy==500:assert(wins==200)
	print("PASS 2800 fixed cavalry comparisons")
	quit()
