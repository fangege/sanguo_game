extends SceneTree
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var e=s.economy
	var t=e.court
	for phase in ["休养","备战","重建","缺钱","欠饷","税收"]:
		s.reset("wu","228")
		var side="wei" if phase in ["税收","欠饷"] else "shu"
		if phase=="备战":s.peace.engage(s,side,s.player)
		for c in s.cities.values():
			if c.side!=side or c.type!="city":continue
			if phase=="重建":c.wall=1
			if phase=="休养":c.guard=0
		if phase=="缺钱":e.funds[side]=200
		if phase=="欠饷":
			var people=t.available(s,side).keys()
			assert(t.appoint(s,side,"丞相",people[0]))
			assert(t.appoint(s,side,"司空",people[1]))
			s.state.payroll={wei={days=1}}
			s.state.day+=1
		var before=e.governor_net(s,side)
		var prev=t.appointments(s,side)
		t.ai(s,side)
		var after=t.appointments(s,side)
		print(phase," ",before," -> ",e.governor_net(s,side)," ",prev," -> ",after," ",t.priorities(s,side,e.accounts(s,side)))
		t.ai(s,side)
		assert(after==t.appointments(s,side))
		if phase=="欠饷":assert(after.size()==1 and e.governor_net(s,side)>before)
		elif phase=="缺钱":assert(after.is_empty())
		else:
			assert(after.size()==1 and e.governor_net(s,side)>=0)
			assert(after.has({"休养":"司徒","备战":"太尉","重建":"司空","税收":"丞相"}[phase]))
	for year in ["190","196","228"]:
		s.reset("cao" if year!="228" else "wei",year)
		s.rng.seed=5284
		seed(5284)
		s.state.gear_seed=5284
		for i in 12:
			s.daily()
			var count=[0,0,0,0]
			for side in s.cfg.starts:
				var posts=t.appointments(s,side)
				if side==s.player:assert(not posts)
				for role in posts:
					count[t.JOBS.find(role)]+=1
					assert(posts.values().count(posts[role])==1)
			if i in [0,5,11]:print("SIM ",year," day=",s.state.day," ",count)
	print("PASS AI")
	quit()
