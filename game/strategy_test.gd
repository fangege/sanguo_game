extends RefCounted
func run(g):
	var s=g.sim
	for side in s.cfg.starts:
		s.reset(side)
		s.rng.seed=228
		for j in 800:
			if s.event:
				if s.event.kind=="提示":s.resolve()
				s.event={}
			s.run(.25)
		assert(s.state.ai_orders>=2 and s.state.ai_battles>0)
		print("PASS regent ",side," orders=",s.state.ai_orders," captures=",s.state.ai_captures)
		s.reset(side)
		var a=s.armies[0]
		var last=s.cities.values().filter(func(c):return c.side!=side).front()
		for c in s.cities.values():
			if c!=last:c.side=side
		last.guard=0
		a.p=s.links[last.p].filter(func(p):return s.legal(p)).front()
		a.pos=s.point(a.p)
		assert(s.travel([0],last.p))
		s.run(.1)
		s.resolve()
		assert("天下一统" in s.state.ends and s.total(side)==74)
		s.reset(side)
		for c in s.cities.values():c.side="shu" if side=="wei" else "wei"
		s.outcomes()
		assert("败北" in s.state.ends)
	print("PASS outcomes all three sides")
