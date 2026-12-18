extends SceneTree
# Compare the same pair of rulers with profiles swapped. Other rulers keep their historical presets.
func _initialize():
	var count=0
	for year in ["190","196","228"]:
		for swap in 2:
			var s=load("res://game/strategy/campaign.gd").new()
			seed(411)
			s.reset("",year,true)
			s.rng.seed=411
			for pool in s.state.offers.values():pool.clear()
			s.recruits.refresh(s,true)
			s.ai.configure(s,1)
			var sides=s.cfg.starts.keys()
			var a=sides[swap]
			var b=sides[1-swap]
			s.state.ai_profiles[a]="rush"
			s.state.ai_profiles[b]="guard"
			var dry=0
			var debt=0
			while s.state.day<50 and not s.state.ends:
				var day=s.state.day
				while day==s.state.day and not s.state.ends:
					s.run(.125,"ai")
					assert(not s.event)
				for side in sides:
					if side in s.state.defeated:continue
					if s.economy.payroll(s,side).days:debt+=1
					if s.economy.grain[side]<=0:dry+=1
			print("CAMPAIGN ",[year,s.state.day,a,s.total(a),b,s.total(b),sides.size()-s.state.defeated.size(),dry,debt])
			count+=1
	print("PASS campaign411 ",count)
	quit()
