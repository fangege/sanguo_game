extends SceneTree
# Identical opening seed and historical profiles for each difficulty.
func _initialize():
	var count=0
	for year in ["190","196","228"]:
		for level in 4:
			var s=load("res://game/strategy/campaign.gd").new()
			seed(411)
			s.reset("",year,true)
			s.rng.seed=411
			for pool in s.state.offers.values():pool.clear()
			s.recruits.refresh(s,true)
			s.ai.configure(s,1)
			var sides=s.cfg.starts.keys()
			s.state.difficulty=level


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
			assert(not s.state.fallen.any(func(n):return s.ruler(n)))
			print("CAMPAIGN ",[year,level,s.state.day,s.state.ai_orders,s.state.get("joint_orders",0),s.state.get("reinforcements",0),sides.size()-s.state.defeated.size(),dry,debt])
			count+=1
	print("PASS campaign412 ",count)
	quit()
