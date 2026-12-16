extends SceneTree
func _initialize():
	var s=preload("res://game/strategy/campaign.gd").new()
	for faction in ["shu","wu","wei"]:
		s.reset(faction)
		s.rng.seed=228
		for c in s.cities.values():
			if c.side==faction:s.economy.delegate(s,c,1)
		var watch=0
		var first=0
		for day in 120:
			for j in 32:
				if s.event:
					if s.event.kind=="提示":s.resolve()
					s.event={}
				s.run(.25)
			for c in s.cities.values():
				var z=s.economy.limits(c)
				assert(c.gold>=0 and c.food>=0 and c.guard>=0 and c.pop>=0 and c.gold<=z.vault and c.food<=z.store and c.pop<=z.pop)
				if c.food==0:watch+=1
				assert(s.economy.defenders(s,c).size()<=3)
			if day==59:first=s.state.ai_orders
			if s.state.ends:break
		print(faction," days=",s.state.day," AI orders=",s.state.ai_orders," / back60=",s.state.ai_orders-first," sieges=",s.state.ai_battles," emptyDays=",watch," remaining=",s.total(faction))
	quit()
