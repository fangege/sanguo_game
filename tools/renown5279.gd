extends SceneTree
var failures=0
var rolls=0
func check(ok,label):
	if not ok:
		failures+=1
		if failures<=5:printerr("FAIL ",label)
func force_roll(s,target):
	for i in 20000:
		s.rng.seed=i
		if s.rng.randi_range(0,99)==target:
			s.rng.seed=i
			return
	check(false,"missing seed")
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var path="user://renown5279.save"
	for year in ["legacy","190","196","228"]:
		s.reset("wei" if year in ["legacy","228"] else "cao",year,false)
		var known=s.economy.rules.renowned
		check(known.size()==50 and "司马懿" in known and "贾诩" in known and "郭嘉" in known,"roster")
		for n in known:
			for defeat in [false,true]:
				for removed in [false,true]:
					for can_die in [false,true]:
						for roll in 100:
							rolls+=1
							check(s.fate(n,roll,defeat,removed,can_die)!="阵亡",n)
		print("PASS year ",year," evaluated ",rolls)
	check("司马懿" in s.heroes and not s.ruler("司马懿"),"228 Wei")
	var u=s.heroes["司马懿"]
	var source=s.cities.values().filter(func(c):return "司马懿" in c.pool)
	for c in source:c.pool.erase("司马懿")
	u.loyal=99
	var home=s.cities[s.home()]
	force_roll(s,0)
	var report={}
	s.casualties(["司马懿"],true,true,"wei","shu",home.p,report)
	check(report["司马懿"].status=="被俘" and "司马懿" not in s.state.fallen,"lost army")
	var host=s.refuge("shu",home.p)
	check("司马懿" in host.captives,"held")
	s.player="shu"
	check(s.manage(host,"释放","司马懿"),"release")
	var returned=s.refuge("wei",host.p)
	print("RELEASE ",host.title," -> ",returned.title," status ",u.status)
	check("司马懿" in returned.pool and u.status=="在役","returned")
	returned.pool.erase("司马懿")
	force_roll(s,0)
	s.casualties(["司马懿"],true,true,"wei","shu",home.p,{})
	check(s.manage(host,"斩首","司马懿") and "司马懿" in s.state.fallen,"explicit execution")
	s.player="wei"
	check(s.save_game(path) and s.load_game(path) and "司马懿" in s.state.fallen and s.heroes["司马懿"].status=="阵亡","execution persists")
	s.reset("wei","228",false)
	force_roll(s,0)
	var names=["司马懿","张郃"]
	s.casualties(names,false,false,"wei","shu",s.home(),{})
	check(s.heroes["司马懿"].injury==3 and "司马懿" in names,"wounded")
	check(s.fate("司马懿",99,true,true,true)=="逃脱","escaped")
	check(s.fate(s.recruits.lord(s,"wei"),0,true,true,true)=="负伤","ruler")
	for n in ["司马懿","郭嘉","贾诩","诸葛亮","关羽","吕布","祖茂"]:
		var dead=[0,0]
		for roll in 100:
			dead[0]+=int(s.fate(n,roll,false,false,true)=="阵亡")
			dead[1]+=int(s.fate(n,roll,true,true,true)=="阵亡")
		check(dead==([2,14] if n=="祖茂" else [0,0]),n)
		print(n," win/loss deaths ",dead)
	print("RENOWN total=",rolls," failures=",failures)
	quit(1 if failures>0 else 0)
