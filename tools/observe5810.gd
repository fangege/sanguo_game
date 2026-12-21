extends SceneTree
func _initialize():
	for y in OS.get_cmdline_user_args():
		seed(5711)
		var s=preload("res://game/strategy/campaign.gd").new()
		s.reset("",y,true)
		s.rng.seed=5711
		s.ai.configure(s,1)
		var seen={}
		var last=-1
		while s.state.day<=100 and not s.state.ends:
			if s.state.day!=last:
				last=s.state.day
				var count=0
				for side in s.state.offers:
					for n in s.state.offers[side]:
						seen[n]=true
						count+=1
				if last in [0,4,9,19,39,59,99]:print(y," turn ",last+1," future ",s.state.pending_debuts.size()," ready ",s.state.ready.size()," seen ",seen.size()," listing ",count," hires ",s.state.recruited.values().reduce(func(a,b):return a+b,0))
			s.run(.25)
			if s.event and not s.resolve():break
	quit()
