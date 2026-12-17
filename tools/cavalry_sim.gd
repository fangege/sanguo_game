extends SceneTree
const Battle=preload("res://game/battle/formation.gd")
const Protocol=preload("res://game/shared/contract.gd")
var sim
var rng=RandomNumberGenerator.new()
func mix(n,riders,slot):
	var v=[]
	for j in 7:v.append(0 if j==slot else rng.randi_range(1500,10000))
	var a=Protocol.portion(v,n-riders)
	a[slot]=riders
	return a

func fight(req,a,b,first):
	for g in req.groups:
		g.mix=a if g.side==0 else b
		g.power=0.
		for j in 7:g.power+=g.mix[j]*sim.economy.scale.units[req.branches[j]].power
		g.power/=Protocol.total(g.mix)
	var m=Battle.new(req,first)
	var actions=0
	var raids=0
	while m.winner<0:
		var id=m.queue[0]
		var t=m.choose()
		if id<14 and id%7 in [4,5] and t>=0:
			assert(not m.wall and t<14 and not m.protected_gun(t))
			if m.flank(id,t):raids+=1
		var ok=m.act(t)
		assert(ok)
		actions+=1
		assert(actions<=1200)
	assert(Protocol.valid(req,m.result()))
	return [int(m.winner==0),m.total(0)-m.total(1),raids]

func _initialize():
	sim=load("res://game/strategy/campaign.gd").new()
	var req=sim.encounter.build(sim,1)
	req.practice=false
	req.ticket=1
	for g in req.groups:g.names=["张飞","赵云","诸葛亮"]
	for slot in [5,4]:
		for pct in [0,10,20,35,50,75,100]:
			rng.seed=4911
			var wins=0
			var margin=0
			var raids=0
			for i in 200:
				# Replay both sets of non-cavalry proportions on both sides.
				var seed_state=rng.state
				for swap in 2:
					rng.state=seed_state
					var a=mix(5000,500 if swap else 50*pct,slot)
					var b=mix(5000,50*pct if swap else 500,slot)
					for first in 2:
						var r=fight(req,b if swap else a,a if swap else b,first)
						wins+=r[0]
						margin+=r[1]
						raids+=r[2]
			print("HEAVY " if slot==5 else "LIGHT ",pct," wins ",wins," /800 margin ",roundi(margin/800.)," flank ",raids)
	for g in req.groups:g.names=[]
	for j in 7:
		var b=[0,0,0,0,0,0,0]
		b[j]=5000
		var scores=[]
		for size in [2500,3500,4000,5000]:
			var a=[0,0,0,0,0,size,0]
			var margin=0
			for first in 2:margin+=fight(req,a,b,first)[1]
			scores.append(roundi(margin/2.))
		print("DUEL ",j," ",scores)
	print("PASS 11256 cavalry battles")
	quit()
