extends SceneTree

const ANCHORS={"郭嘉":[196,"许昌"],"诸葛亮":[207,"襄阳"],"司马懿":[208,"洛阳"],"姜维":[228,"天水"],"邓艾":[240,"宛城"],"诸葛瞻":[244,"成都"],"钟会":[245,"许昌"],"陆抗":[245,"吴郡"],"杜预":[253,"长安"],"文鸯":[255,"寿春"]}
const PATH="user://debuts5810.test"

func _initialize():
	var s=preload("res://game/strategy/campaign.gd").new()
	for year in s.eras.YEARS:
		drain(s,year)
	locality(s)
	migration(s)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS debuts, depletion, map clock, city takeover, cooldown, save and migration")
	quit()

func drain(s,year):
	s.reset("wei" if year=="228" else "cao",year)
	s.rng.seed=5810
	var r=s.recruits
	var start=int(year)
	var names=s.state.ready+s.state.pending_debuts.keys()
	var seen={}
	var windows=[0,0,0,0]
	var towns={}
	for c in s.cities.values():
		if c.type=="city":towns[c.title]=c
	for name in r.schedule:
		var row=r.schedule[name]
		assert(row.city in towns and row.season>=0 and row.season<4)
		assert(row.year>=row.get("birth",0)+17)
	for n in names:assert(n in r.schedule)
	for side in s.cfg.starts:assert(r.available(s,side).size()==1)
	print(year," open=",s.state.ready.size()," future=",s.state.pending_debuts.size()," factions=",s.cfg.starts.size())
	for day in range(0,401):
		s.state.day=day
		if day:r.refresh(s)
		if day<5:assert(s.eras.date_label(s.state)=="%d年 · %s"%[start+int(day/4),["春","夏","秋","冬"][day%4]])
		assert(r.valid(s.state,s.cfg.starts))
		for n in ANCHORS:
			var target=(ANCHORS[n][0]-start)*4
			if target<=0:continue
			if day<target:
				assert(n not in s.heroes and n not in s.state.ready and n in s.state.pending_debuts)
			elif day==target:
				var town=towns[ANCHORS[n][1]]
				assert(n in r.available(s,town.side))
		for side in s.cfg.starts:
			var offers=r.available(s,side)
			for n in offers.keys():
				assert(n not in seen and r.due(s.state,n)<=day)
				seen[n]=true
				windows[0 if day<20 else 1 if day<100 else 2 if day<200 else 3]+=1
				# Deliberately drain every list regardless of treasury or garrison slots.
				offers.erase(n)
				s.state.ready.erase(n)
				s.cities[s.by_id[s.cfg.starts[side].capital]].pool.append(n)
				s.heroes[n].status="在役"
		if day in [19,99,199]:print(year," turn=",day+1," future=",s.state.pending_debuts.size())
	print(year," first visits=",windows," total=",seen.size())
	assert(not s.state.pending_debuts and seen.size()==names.size() and windows[2]>0 and windows[3]>0)

func locality(s):
	s.reset("wei","228")
	var r=s.recruits
	for n in ["邓艾","钟会","陆抗"]:assert(n not in s.heroes)
	for n in ["司马懿","蒋济","朱然","姜维"]:assert(n in s.heroes and n not in s.state.ready)
	for day in range(1,48):
		s.state.day=day
		r.refresh(s)
	var town=s.cities.values().filter(func(c):return c.title=="宛城")[0]
	town.side="wu"
	r.available(s,"wu").clear()
	assert(s.save_game(PATH) and s.load_game(PATH))
	assert("邓艾" not in s.heroes)
	s.state.day=48
	r.refresh(s)
	assert("邓艾" in r.available(s,"wu"))
	var before=s.state.offers.duplicate(true)
	assert(s.save_game(PATH) and s.load_game(PATH) and s.state.offers==before)
	for day in range(49,53):
		s.state.day=day
		r.refresh(s)
	assert("邓艾" in s.state.travelling)
	var resume=s.state.travelling["邓艾"]
	assert(resume>=57 and resume<=62)
	assert(s.save_game(PATH) and s.load_game(PATH))
	for day in range(53,resume):
		s.state.day=day
		r.refresh(s)
		for side in s.cfg.starts:assert("邓艾" not in r.available(s,side))

func migration(s):
	s.reset("cao","190")
	var r=s.recruits
	for n in s.state.pending_debuts:
		s.heroes[n]=s.state.pending_debuts[n]
		if n=="钟会":
			s.cities[s.home()].pool.append(n)
			s.heroes[n].status="在役"
		elif n=="文鸯":
			s.state.fallen.append(n)
			s.heroes[n].status="阵亡"
		else:s.state.ready.append(n)
	s.state.erase("pending_debuts")
	s.state.erase("travelling")
	s.state.offers.cao["邓艾"]=5
	assert(s.save_game(PATH) and s.load_game(PATH))
	assert("钟会" in s.cities[s.home()].pool and "钟会" not in s.state.pending_debuts)
	assert("文鸯" in s.state.fallen and "文鸯" not in s.state.pending_debuts)
	assert("邓艾" not in r.available(s,"cao") and "邓艾" in s.state.pending_debuts)
	assert(s.save_game(PATH) and s.load_game(PATH))
