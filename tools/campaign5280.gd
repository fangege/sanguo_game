extends SceneTree
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	for era in ["190","196","228"]:
		var me="wei" if era=="228" else "ma"
		s.reset(me,era)
		s.rng.seed=5280
		s.ai.configure(s,0,{},5280)
		s.state.difficulty=1
		var n=0
		var days=0
		var carts={}
		var units={}
		while s.state.day<20 and not s.state.ends and n<5000:
			n+=1
			if s.event:
				if s.event.kind=="宣战":s.answer_conflict(true)
				elif s.event.kind=="提示":s.resolve()
				else:s.event={}
				continue
			if s.alliance.pending(s):
				s.alliance.answer(s,true)
				continue
			s.play_step(.125,"ai")
			if days==s.state.day:continue
			days=s.state.day
			for t in s.state.convoys:
				assert(s.corps.total(t.troops)==t.cargo[3])
				if t.side!=me and t.troops.slice(1).max():carts[t.id]=true
			for a in s.armies.values():
				if a.side!=me and a.has("mix") and a.mix.slice(1).max():units[a.id]=true
			for c in s.cities.values():
				if not s.corps.Drill.valid(c,s.corps):print("INVALID ",era," ",days," ",c.title,c.mix," ",c.guard)
				assert(s.corps.Drill.valid(c,s.corps))
			if not s.event and not s.state.ends:assert(s.save_game())
		var totals=s.corps.ZERO.duplicate()
		for c in s.cities.values():
			if c.side!=me:totals=s.corps.add(totals,c.mix)
		print(era," days ",days," AI stock ",totals," specialist armies ",units.size()," specialist carts ",carts.size()," orders ",s.state.ai_orders)
		assert(n<5000 and totals.slice(1).max()>0)
	quit()
