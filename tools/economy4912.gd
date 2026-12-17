extends SceneTree

func _initialize():
	for year in ["190","196","228"]:
		if OS.get_cmdline_user_args() and year not in OS.get_cmdline_user_args():continue
		for seed_value in [17,53,91]:
			var s=load("res://game/strategy/campaign.gd").new()
			seed(seed_value)
			s.reset("",year,true)
			s.rng.seed=seed_value
			# reset() randomizes the opening market before the scenario seed is set.
			for pool in s.state.offers.values():pool.clear()
			s.recruits.refresh(s,true)
			var debt=0
			var hungry=0
			var peak=0
			var active=0
			var dry=0
			var forces=0
			var soldiers=0
			while s.state.day<100 and not s.state.ends:
				var day=s.state.day
				while day==s.state.day and not s.state.ends:
					s.run(.125,"ai")
					if s.event:
						push_error("unexpected manual event")
						quit(1)
						return
				for side in s.cfg.starts:
					if side in s.state.defeated:continue
					active+=1
					if s.economy.payroll(s,side).days:debt+=1
					if s.economy.grain[side]<=0:dry+=1
					peak=maxi(peak,s.economy.funds[side])
				for a in s.armies.values():
					forces+=1
					soldiers+=a.men
					if a.grain<=0:hungry+=1
			print("ECON ",[year,seed_value,s.state.day,s.cfg.starts.size()-s.state.defeated.size(),active,debt,dry,peak,forces,hungry,soldiers])
	print("PASS economy4912")
	quit()
