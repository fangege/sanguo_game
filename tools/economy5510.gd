extends SceneTree
func _initialize():
	var args=OS.get_cmdline_user_args()
	var turns=0 if not args else int(args[0])
	for y in ["190","196","228"]:
		if args.size()>1 and y!=args[1]:continue
		var roll=int(args[2]) if args.size()>2 else 5510
		seed(roll)
		var s=preload("res://game/strategy/campaign.gd").new()
		s.reset("",y,true)
		s.rng.seed=roll
		s.ai.configure(s,1)
		var e=s.economy
		var levels=[0,0,0,0,0]
		var failures={}
		var peak={}
		for c in s.cities.values():
			if c.type=="city":levels[c.level-1]+=1
		assert(levels==[31,18,0,9,3])
		print(y," ",levels)
		for side in s.cfg.starts:
			failures[side]=[0,0]
			peak[side]=e.funds[side]
			var b=s.recruits.balance(s,side)
			assert(b.net>=0 and b.food>=0)
			print("OPEN ",s.side_name(side)," ",b.net," ",b.food," ",b.count," ",b.men)
		while s.state.day<turns and not s.state.ends:
			var day=s.state.day
			s.run(.25)
			if s.event and not s.resolve():
				push_error("Unhandled observer event")
				quit(1)
				return
			if day==s.state.day:continue
			for side in failures:
				if side in s.state.defeated:continue
				peak[side]=maxi(peak[side],e.funds[side])
				failures[side][0]+=int(e.payroll(s,side).days>0)
				failures[side][1]+=int(e.grain[side]<=0)
		print("END ",y," ",s.state.day," ",s.state.ai_orders," ",s.state.ai_captures)
		for side in failures:
			var b=s.recruits.balance(s,side)
			print(s.side_name(side)," ",s.total(side)," ",e.funds[side]," ",e.grain[side]," ",failures[side]," ",b.net," ",b.food," ",b.men," ",peak[side])
	quit()
