extends SceneTree
# Smoke run with only player actions after choosing a faction and fixing the RNG.
func _init():
	var s=load("res://game/strategy/campaign.gd").new()
	for side in ["wei","wu","shu"]:
		s.reset(side)
		s.rng.seed=228
		for tick in 36000:
			if s.state.ends:break
			if s.event:
				if s.event.kind=="提示":s.resolve()
				s.event={}
				continue
			if tick%32==0:
				for base in s.cities.values():
					if base.side!=side:continue
					for j in 12:
						if base.guard>=6300 or not s.manage(base,"征兵"):break
					for j in 8:
						if not base.captives or not s.manage(base,"劝降"):break
					var group=base.pool.filter(func(n):return not s.heroes[n].injury).slice(0,3)
					if group.size()>1 and base.guard>4500:
						var cap=0
						for n in group:cap+=s.heroes[n].lead*50
						s.dispatch(base,group,mini(cap,base.guard-1200),"普通步兵")
			if tick%8==0:
				var goals=s.cities.keys().filter(func(p):return s.cities[p].side!=side)
				for a in s.armies.values():
					if a.side!=side or a.path:continue
					var c=s.economy.nearest(s,a.p)
					if c and a.pos.distance_to(s.point(c.p))<18.1:
						for j in 20:
							if c.guard>=13500 or not s.manage(c,"征兵"):break
						s.reinforce(a)
					goals.sort_custom(func(x,y):return s.point(a.p).distance_squared_to(s.point(x))<s.point(a.p).distance_squared_to(s.point(y)))
					if a.men<min(3200,2600*a.names.size()) and c:
						if a.p!=c.p and s.command(a,c.p):continue
						if a.p==c.p:continue
					for p in goals:
						if s.command(a,p):break
			s.run(.25)
		print("armies ",s.armies.size()," campaign ",side," ",s.state.day," days ",s.total(side)," sites ",s.state.ends," captures=",s.state.conquests)
	quit()
