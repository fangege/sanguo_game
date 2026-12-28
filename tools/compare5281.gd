extends SceneTree
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var Board=load("res://game/hex/board.gd")
	s.reset("wei","228")
	var failures=0
	for mode in [1,2,3,4]:
		for level in range(1,6 if mode>=3 else 2):
			for difficulty in 3:
				seed(528100+mode*100+level*10+difficulty)
				s.rng.seed=528100+mode*100+level*10+difficulty
				var spec=s.encounter.build(s,mode)
				# Use equal practice rosters as campaign fixtures. Exercise the real result validator.
				spec.practice=false
				spec.ticket=mode*100+level*10+difficulty
				spec.tower_level=mini(level,3) if mode>=3 else 0
				spec.city_level=level
				spec.difficulty=difficulty
				var b=Board.new(spec)
				b.arts.rng.seed=528100+spec.ticket
				var shots=0
				var last=0
				var damage=0
				for step in 2000:
					if b.winner>=0:break
					b.brain.step(b)
					if b.volley.get("turn",0)>last:
						if not b.tower_ready() or b.phase==b.army.attacker:failures+=1
						last=b.volley.turn
						shots+=1
						damage+=b.volley.hit
				if b.winner<0 or shots>b.turn or not s.encounter.checked_result(spec,b.result(),"hex"):failures+=1
				print("MATCH ",mode," ",level," ",difficulty," ",b.turn," ",shots," ",damage," ",int(not b.tower_ready())," ",b.winner," ",JSON.stringify(b.result()))
	print("AI failures=",failures)
	quit(1 if failures else 0)
