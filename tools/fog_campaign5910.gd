extends SceneTree

func _initialize():
	var s=preload("res://game/strategy/campaign.gd").new()
	var turns=preload("res://game/turns.gd").new()
	var ranks=preload("res://game/rankings.gd").new()
	for year in s.eras.YEARS:
		s.reset("wei" if year=="228" else "cao",year,false,true)
		s.rng.seed=5910
		s.ai.configure(s,1)
		var observed=0
		var hidden=0
		var last=-1
		var limit=5000
		while s.state.day<20 and not s.state.ends and limit>0:
			limit-=1
			if s.state.day!=last:
				last=s.state.day
				var contacts=turns.contacts(s)
				var stats=ranks.totals(s)
				var expected={}
				var squad=[]
				for side in s.cfg.starts:expected[side]=0
				for town in s.cities.values():
					if s.sight.seen(town.p):expected[town.side]+=town.guard
				for p in s.state.fords:
					var ford=s.state.fords[p]
					if s.sight.seen(p) and ford.side in expected:expected[ford.side]+=ford.men
				for a in s.armies.values():
					if s.sight.army(s,a):
						expected[a.side]+=a.men
						if a.side!=s.player and not s.at_peace(a.side,s.player):
							squad.append(a.id)
							observed+=1
					else:hidden+=1
				assert(contacts.size()==squad.size())
				for r in contacts:assert(r.id in squad)
				for side in expected:assert(stats[side].troops==expected[side])
			if s.event:
				if s.event.kind=="提示":assert(s.resolve())
				else:s.event={}
			s.run(.25)
		assert(limit>0 and s.state.day==20 and hidden>0)
		print("PASS ",year," turns=",s.state.day," visible hostile samples=",observed," hidden unit samples=",hidden)
	quit()
