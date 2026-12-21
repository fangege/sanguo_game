extends SceneTree

const CITIES={"190":["n7","n5","cd"],"196":["n5","n14","cd"],"228":["n7","cd","jy"]}

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var path="user://settlements542.test"
	for y in CITIES:
		var reference={}
		for side in s.eras.campaigns[y].starts.keys()+[""]:
			s.reset(side,y,side=="")
			var e=s.economy
			var tiers=[0,0,0,0,0]
			var ports=0
			var gates=0
			var state={}
			var village=null
			for c in s.cities.values():
				assert(s.corps.total(c.mix)==c.guard)
				assert(c.guard<=e.limits(c).guard and c.pop<=e.limits(c).pop)
				assert(c.wall==s.war.WALL[s.war.tier(c)])
				if c.type!="city":
					if c.type=="gate":gates+=1
					if c.type=="port":ports+=1
					assert(c.level==int(s.cfg.levels.get(c.id,1)))
					continue
				assert(c.native_level==int(s.cfg.levels.get(c.id,1)))
				assert((c.level==5)==(c.id in CITIES[y]))
				assert(c.pop>c.population_floor)
				tiers[c.level-1]+=1
				state[c.id]=[c.level,c.pop,c.side]
				if c.level==1:village=c
			assert(tiers==[31,18,0,9,3] and gates==6 and ports==10)
			if reference.is_empty():reference=state
			assert(reference==state)
			if side=="":
				print(y," ",tiers," 6 gates, 10 ports")
				continue
			var b=s.recruits.balance(s,side)
			print("OPEN ",y," ",side," ",b.net," ",b.food)
			assert(b.net>=0 and b.food>=0)
			assert(s.cities[s.home()].type!="city" or s.cities[s.home()].level>=2)
			var p=village.p
			var before=village.pop
			s.war.damage(s,village,{},true,100)
			assert(village.pop==before-500)
			village.pop=30000
			s.war.update(village)
			assert(village.level==2)
			village.pop=29100
			s.war.update(village)
			assert(village.level==1)
			assert(s.save_game(path) and s.load_game(path))
			assert(s.cities[p].level==1 and s.cities[p].pop==29100)
			s.war.damage(s,s.cities[p],{},true,999999)
			assert(s.cities[p].pop==s.cities[p].population_floor and s.cities[p].level==1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS settlements542")
	quit()
