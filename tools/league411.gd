extends SceneTree
const Battle=preload("res://game/battle/formation.gd")
const Protocol=preload("res://game/shared/contract.gd")
const STYLES=["v1","balanced","rush","guard","ally","ride"]

# Match every pair on the same armies. Swap seats, not the battlefield.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var rows=[]
	var games=0
	var totals={}
	for style in STYLES:totals[style]=[0,0]
	for i in STYLES.size():
		for j in range(i+1,STYLES.size()):
			var a=STYLES[i]
			var b=STYLES[j]
			var wins=0
			var played=0
			var dice=RandomNumberGenerator.new()
			dice.seed=41110
			for arena in [1,3,4]:
				var r=s.encounter.build(s,arena)
				r.practice=false
				r.ticket=1
				for k in 20:
					var mix=[]
					for branch in 7:mix.append(dice.randi_range(150,1200))
					for g in r.groups:
						g.mix=mix.duplicate()
						g.power=1.
					for first in 2:
						for swap in 2:
							for g in r.groups:g.ai={style=a if g.side==swap else b}
							var m=Battle.new(r,first)
							var steps=0
							while m.winner<0:
								var ok=m.act(m.choose())
								steps+=1
								assert(ok and steps<=1200)
							assert(Protocol.valid(r,m.result()))
							wins+=int(m.winner==swap)
							played+=1
			rows.append([a,b,wins,played-wins])
			totals[a][0]+=wins
			totals[b][0]+=played-wins
			totals[a][1]+=played
			totals[b][1]+=played
			games+=played
			print("PAIR ",rows.back())
	assert(games==3600)
	print("TOTAL ",JSON.stringify(totals))
	print("PASS league411 ",games)
	quit()
