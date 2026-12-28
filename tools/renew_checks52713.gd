extends SceneTree
var total=0
var errors=0
func check(ok,why):
	total+=1
	if not ok:
		errors+=1
		print("FAIL ",why)
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("ma","190")
	var ui=load("res://game/controls_test.gd").new()
	var s=g.sim
	var a=s.alliance
	var me=s.player
	var side="cao"
	var z="shao"
	var cfg=s.economy.rules.ai
	var active=cfg.active
	cfg.active=false
	check(a.ratify(s,me,side),"setup")
	var stats=a.situation(s)
	stats[me].men=10000
	stats[side].men=9000
	stats[z].men=8000
	stats[side].near={"ma":true,"shao":true}
	var rates=[]
	for stage in ["none","indirect","direct","strong"]:
		if stage=="indirect":s.peace.engage(s,me,z)
		if stage=="direct":s.peace.engage(s,side,z)
		if stage=="strong":stats[z].men=10001
		var verdict=a.renewal(s,side,me,stats)
		check(stage==verdict.context,stage)
		rates.append(verdict.rate)
		var refused=0
		for key in 5000:
			s.state.renewal_seed=key
			if not a.renewal(s,side,me,stats).willing:refused+=1
		print("CONTROL ",stage," expected ",verdict.rate," observed ",refused,"/5000")
		check(absf(refused/50.-verdict.rate)<2.,"distribution "+stage)
	check(rates==[30,22,15,2],"differentiate fronts")
	s.state.truces={s.peace.key(side,z):5}
	check(a.renewal(s,side,me,stats).context=="none","truce overrides direct")
	s.state.truces.clear()
	stats[z].men=9000
	stats[me].men=28000
	check(a.renewal(s,side,me,stats).rate==21,"imbalance")
	stats[side].near={"ma":true}
	check(a.renewal(s,side,me,stats).rate==27,"closed flank")
	s.state.ai_profiles[side]="ally"
	check(a.renewal(s,side,me,stats).rate==22,"diplomat")
	s.state.ai_profiles[side]="rush"
	check(a.renewal(s,side,me,stats).rate==31,"aggressive")
	g.begin("ma","190")
	s.rng.seed=1000
	check(a.ratify(s,me,side),"two scenarios")
	for day in 10:s.daily()
	check(a.pending(s).get("renew",false),"renewal due")
	var choices={}
	stats=a.situation(s)
	for k in 1000:
		s.state.renewal_seed=k
		choices[a.renewal(s,side,me,stats).willing]=k
		if choices.size()==2:break
	check(choices.size()==2,"both verdicts")
	var path="user://renew52713.sav"
	for yes in [true,false]:
		s.state.renewal_seed=choices[yes]
		var before=s.rng.state
		check(a.renewal(s,side,me,stats).willing==yes and s.rng.state==before,"no combat RNG impact")
		check(s.save_game(path) and s.load_game(path),"reload")
		g.diplomacy.open(g)
		for j in 3:await ui.draw(g)
		check(g.hud.buttons.any(func(b):return b[1]=="接受盟约")==yes,"UI matches")
		var cash=s.economy.funds[me]
		g.action("接受盟约")
		check(a.linked(s,me,side)==yes and not a.pending(s),"answer matches")
		check(s.economy.funds[me]==cash,"no payment")
		if yes:check(s.load_game(path),"restore same expiry")
	DirAccess.remove_absolute(path)
	g.begin("dong","190")
	check(a.ratify(s,"cao","ma"),"AI setup")
	stats=a.situation(s)
	for k in 100:
		s.state.renewal_seed=k
		var first=a.renewal(s,"cao","ma",stats)
		var other=a.renewal(s,"ma","cao",stats)
		check(first.rate==other.rate and first.willing==other.willing,"order independence")
	cfg.active=active
	g.queue_free()
	await process_frame
	print("RENEWAL checks=",total," failures=",errors)
	quit(int(errors>0))
