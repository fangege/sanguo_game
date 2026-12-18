extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")

func _initialize():
	var s=Campaign.new()
	var checked=0
	for year in ["190","196","228"]:
		s.reset("",year,true)
		for side in s.cfg.starts:
			var n=s.recruits.lord(s,side)
			assert(n and s.ruler(n) and n in s.heroes)
			for roll in 100:
				assert(s.fate(n,roll,true,true,true)=="负伤")
				assert(s.fate(n,roll,false,false,true) in ["平安","负伤"])
				assert(s.fate(n,roll,true,false,true) in ["平安","负伤"])
			checked+=1
	assert(checked==29)
	s.reset("wei","228")
	var city=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var name_lord="刘备"
	assert(name_lord in city.pool)
	var victor=s.cities[s.home()]
	city.pool.erase(name_lord)
	var names=[name_lord]
	s.heroes[name_lord].loyal=1
	var report={}
	s.casualties(names,true,true,"shu","wei",city.p,report)
	assert(not names and city.pool.count(name_lord)==1)
	assert(name_lord not in victor.captives and name_lord not in s.state.fallen)
	assert(report[name_lord].status=="负伤" and s.heroes[name_lord].injury==3)
	assert(not s.recruits.dismiss(s,city,name_lord))
	victor.captives.append(name_lord)
	assert(not s.manage(victor,"斩首",name_lord))
	victor.captives.erase(name_lord)
	s.state.difficulty=3
	var path="user://ruler412.save"
	assert(s.save_game(path))
	s.reset("wei","190")
	assert(s.load_game(path) and s.ai.level(s)==3 and s.heroes[name_lord].injury==3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	city=s.cities[city.p]
	for i in 3:s.recover_in_city(city,s.heroes[name_lord])
	assert(s.heroes[name_lord].injury==0 and s.heroes[name_lord].status=="在役")
	city.pool.erase(name_lord)
	for c in s.cities.values():
		if c.side=="shu":c.side="wei"
	s.casualties([name_lord],true,true,"shu","wei",city.p,{})
	s.outcomes()
	assert("shu" in s.state.defeated and name_lord in s.state.ready and name_lord not in s.state.fallen)
	assert(not s.ruler(name_lord))
	print("PASS ruler412 ",checked," lords, 8700 rolls, defeat, recovery and saves")
	quit()
