extends SceneTree
const Rules=preload("res://game/battle/formation.gd")
const Contract=preload("res://game/shared/contract.gd")
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var rng=RandomNumberGenerator.new()
	var req=s.encounter.build(s,3)
	req.practice=false
	req.ticket=102
	for extra in [0,500,1000,1500]:
		rng.seed=491045
		var success=0
		var broken=0
		for i in 500:
			for g in req.groups:
				var size=5000 if g.side else 5000+extra
				var weights=[]
				for j in 7:weights.append(rng.randi_range(1300,4100))
				g.mix=Contract.portion(weights,size)
				g.names=["赵云","张飞","诸葛亮"]
				g.power=1.
			var m=Rules.new(req,i%2)
			while m.winner<0:
				var ok=m.act(m.choose())
				assert(ok)
			assert(Contract.valid(req,m.result()))
			if m.wall==0:broken+=1
			if m.winner==0:success+=1
		print("Attack ",5000+extra," vs 5000 breaches ",broken," wins ",success," /500")
	print("PASS 2000 siege comparisons")
	quit()
