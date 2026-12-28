extends SceneTree
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	for year in ["190","196","228"]:
		s.reset("cao" if year!="228" else "wei",year)
		s.rng.seed=5283
		seed(5283)
		s.state.gear_seed=5283
		assert(s.cities.values().all(func(c):return c.gov==""))
		for i in 10:
			s.daily()
			if s.event:print("EVENT ",s.event.kind)
			var posts=0
			var active=0
			for side in s.cfg.starts:
				var count=0
				for c in s.cities.values():
					if c.side==side and c.gov:
						assert(s.economy.governed(s,c))
						count+=1
				if side==s.player:assert(count==0)
				elif count>0:
					posts+=count
					active+=1
			if i in [0,4,9]:print("SIM ",year," day=",s.state.day," AI sides=",active," posts=",posts," player=0")
	print("PASS AI daily economy, no movement phase")
	quit()
