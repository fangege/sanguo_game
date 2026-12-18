extends SceneTree
const Formation=preload("res://game/battle/formation.gd")
const Contract=preload("res://game/shared/contract.gd")

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var teams=s.regent.difficulty
	var x={men=2500,cities=[1],near={wu=true}}
	var stats={wei=x,shu=x,wu={men=9000,cities=range(40)}}
	for level in 4:
		s.state.difficulty=level
		assert(teams.coalition(s,"wei","shu",stats)==[0,0,15,25][level])
		var times=[]
		var dice=RandomNumberGenerator.new()
		dice.seed=9192
		for game in 20:
			var req=s.encounter.build(s,1+game%4)
			req.practice=false
			req.difficulty=level
			for group in req.groups:
				for k in 7:group.mix[k]=dice.randi_range(120,620)
			var m=Formation.new(req,game%2)
			var steps=0
			var saved=req.duplicate(true)
			while m.winner<0:
				var side=m.side(m.queue[0])
				var before=[m.count,m.queue,m.officers,m.guard,m.names,m.sick,m.weakened,m.wall,m.round_no].duplicate(true)
				var start=Time.get_ticks_usec()
				var t=m.choose()
				if side:times.append(Time.get_ticks_usec()-start)
				assert(before==[m.count,m.queue,m.officers,m.guard,m.names,m.sick,m.weakened,m.wall,m.round_no])
				var ok=m.act(t)
				steps+=1
				assert(ok and steps<1200)
			assert(saved==req and Contract.valid(req,m.result()))
			assert(m.policy.evaluated[0]==0 and m.policy.evaluated[1]<=[0,0,1,3][level])
		times.sort()
		print("LATENCY us ",[level,times.size(),times[int(times.size()*.99)],times.max()])
	print("PASS forecast412")
	quit()
