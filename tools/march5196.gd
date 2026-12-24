extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
func _initialize():run.call_deferred()
func run():
	for year in ["190","196","228"]:
		var s=Campaign.new()
		seed(5196)
		s.reset("wei" if year=="228" else "ma",year)
		s.rng.seed=5196
		var seen={}
		var raids=0
		var exposed=0
		var examples=[]
		for i in 64*30:
			if s.event:
				if s.event.kind=="提示":s.resolve()
				s.event={}
			if s.state.ends:break
			s.run(.125)
			for a in s.armies.values():
				if a.id in seen or a.side==s.player or a.get("reinforce",false) or a.get("relief",false) or not a.has("origin") or not a.path:continue
				seen[a.id]=true
				if a.objective not in s.cities:continue
				var d=s.cities[a.objective]
				if d.side==a.side:continue
				raids+=1
				var high=false
				for c in s.cities.values():
					if c.side!=d.side or c.p==d.p or s.war.current(s,c):continue
					if s.muster.strength_at(s,c)<2*a.men:continue
					for p in a.path:
						if p==d.p or p not in s.links[c.p] or s.edge(p,c.p) in s.crossings:continue
						high=true
						if examples.size()<3:examples.append([s.cities[a.origin].title,c.title,d.title,a.men,s.muster.strength_at(s,c)])
						break
				if high:exposed+=1
		print(year," day=",s.state.day," orders=",s.state.ai_orders," raids=",raids," beside_double=",exposed," samples=",examples," conquests=",s.state.conquests)
	quit()
