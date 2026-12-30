extends SceneTree
# Run once against the previous executable, not the candidate.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var folder=OS.get_cmdline_user_args()[0]
	for era in ["190","196","228"]:
		var side={"190":"cao","196":"shao","228":"wei"}[era]
		s.reset(side,era)
		var choices=[]
		var max_extra=0
		for c in s.cities.values():
			if c.side!=side:continue
			for n in c.pool:
				var u=s.heroes[n]
				s.growth.award(s,n,99999)
				if u.command-50*u.lead>max_extra:
					max_extra=u.command-50*u.lead
					choices=[n,c]
		if not choices:
			push_error("no migration case")
			quit(1)
			return
		var officer=choices[0]
		var home=choices[1]
		home.pool.erase(officer)
		home.leaders.erase(officer)
		if home.gov==officer:home.gov=""
		var count=s.heroes[officer].command
		var id=s.spawn(home.p,[officer],count,side,"普通步兵",10000)
		s.armies[id].mix=[count-100,0,100,0,0,0,0]
		print(era," ",officer," ",count," -> ",count-max_extra)
		if not s.save_game(folder+"/"+era+".dat"):push_error("save failed")
		for c in s.cities.values():
			if c.side==side:
				c.guard=s.economy.limits(c).guard
				s.corps.sync(c)
		if not s.save_game(folder+"/"+era+"-full.dat"):push_error("save failed")
	quit()
