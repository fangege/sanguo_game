extends SceneTree
const Formation=preload("res://game/battle/formation.gd")
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	s.rng.seed=411
	var req=s.encounter.build(s,1)
	var totals=[]
	var turns=[]
	for run in 6:
		var begin=Time.get_ticks_usec()
		for i in 60:
			var side="shu"
			var plan=s.ai.propose(s,side,s.economy.rules.ai,99999,s.regent.policy) if "ai" in s else s.regent.policy.propose(s,side,s.economy.rules.ai,99999)
			assert(plan.has("choices"))
		var mid=Time.get_ticks_usec()
		for i in 100:
			var model=Formation.new(req,i%2)
			while model.winner<0:
				var ok=model.act(model.choose())
				assert(ok)
		if run:
			totals.append(mid-begin)
			turns.append(Time.get_ticks_usec()-mid)
	totals.sort()
	turns.sort()
	print("PASS perf411 proposals_us=",totals[2]," battles_us=",turns[2])
	quit()
