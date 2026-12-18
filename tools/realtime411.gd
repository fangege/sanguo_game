extends SceneTree
const Arena=preload("res://game/battle/skirmish.gd")
const Protocol=preload("res://game/shared/contract.gd")

# The human seat issues a fixed attack command. Compare the CPU seat across identical openings.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var count=0
	for style in ["v1","balanced","rush","guard","ally","ride"]:
		for scenario in [1,2,3,4]:
			seed(411+scenario)
			var request=s.encounter.build(s,scenario)
			request.ticket=411
			request.practice=false
			for g in request.groups:
				g.ai={style=style if g.side else "v1"}
				g.mix=[100,200,200,200,100,100,100]
				g.names=g.names.slice(0,1)
			var m=Arena.new()
			m.setup(request)
			m.command(m.own(),"attack",Vector2(42,0))
			for frame in (request.seconds+1)*30:
				m.step(1./30.)
				if m.result:break
			assert(m.result and Protocol.valid(request,m.result))
			print("RTS ",[style,scenario,m.result.win,m.result.lost,m.result.kill,m.result.seconds])
			count+=1
	print("PASS realtime411 ",count)
	quit()
