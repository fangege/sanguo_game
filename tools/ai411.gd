extends SceneTree
const Rules=preload("res://game/battle/formation.gd")
const Arena=preload("res://game/battle/skirmish.gd")
var input=preload("res://game/controls_test.gd").new()

class Hold:
	func propose(_s,_side,_rules,_budget):
		return {choices=[{}, {origin=-1,target=-1,goal=-1,names=[],men=5}],status="held"}

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var s=g.sim
	assert(g.ai_mode==0)
	for theme in ["hero","ink","classic","pixel","dark"]:
		g.styles.apply(theme,false)
		g.era_pick="228"
		g.panel="选国"
		g.ai_mode=0
		g.ai_choices.clear()
		for mode in 3:
			await input.draw(g)
			input.click(g,Vector2(230,174))
			assert(g.ai_mode==mode+1)
		await input.draw(g)
		var btn=g.hud.buttons.filter(func(b):return b[1]=="策略/shu").front()
		for i in 3:input.click(g,btn[0].get_center())
		assert(g.ai_choices.shu=="guard" and g.panel=="选国")
		g.begin("wei","228")
		assert(s.ai.profile(s,"shu")=="guard" and s.ai.profile(s,"wu")=="v1")
		print("PASS ai menu ",theme)
	var file="user://ai411.save"
	assert(s.save_game(file))
	s.reset("wei","228")
	assert(s.ai.profile(s,"shu")=="v1")
	assert(s.load_game(file) and s.ai.profile(s,"shu")=="guard")
	var before=s.rng.state
	s.ai.configure(s,2,{},1337)
	var first=s.state.ai_profiles.duplicate()
	s.ai.configure(s,2,{},1337)
	assert(s.rng.state==before and s.state.ai_profiles==first)
	assert(s.save_game(file))
	s.reset("wei","228")
	assert(s.load_game(file) and first==s.state.ai_profiles)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	assert(s.ai.register("hold","Hold","v1",Hold.new(),null,null,"guard"))
	assert(not s.ai.register("hold","Hold","v1"))
	assert(not s.ai.register("bad","Bad","none"))
	assert(not s.ai.register("bad","Bad","v1",Arena.new()))
	s.ai.configure(s,3,{shu="hold",wu="unknown"})
	assert(s.ai.profile(s,"wu")=="v1" and s.ai.tactics(s,"shu",[]).style=="guard")
	var snap=[s.armies,s.cities,s.economy.funds,s.economy.grain].duplicate(true)
	assert(s.regent.launch(s,"shu",s.economy.rules.ai)=="held")
	assert(snap==[s.armies,s.cities,s.economy.funds,s.economy.grain])
	s.ai.configure(s,1)
	assert(s.ai.profile(s,"shu")=="ally" and s.ai.profile(s,"wu")=="guard")
	var policy=s.ai.tactics(s,"shu",["赵云","张飞"])
	assert(policy.style=="ride" and policy.officers["张飞"]=="rush")
	var r=s.encounter.build(s,2)
	for group in r.groups:
		group.ai=s.ai.tactics(s,"shu" if group.side==0 else "wu",group.names)
	var battle=Rules.new(r)
	assert(battle.policy.styles==["ride","balanced"])
	assert(battle.policy.officer_styles[[1,"郭嘉"]]=="ally")
	assert(battle.policy.officer_styles[[1,"徐晃"]]=="guard")
	var m=Arena.new()
	m.setup(r)
	var support=m.units.filter(func(u):return u.source>=0 and u.side==1).front()
	assert(support.style=="guard")
	var rider=m.units.filter(func(u):return u.side==1 and u.role==2 and u.source<0).front()
	rider.hp=rider.cap*.33
	rider.style="rush"
	m.tactics(rider)
	assert(not rider.recovered)
	rider.style="guard"
	m.tactics(rider)
	assert(rider.recovered)
	print("PASS ai411")
	quit()
