extends SceneTree

class Hold:
	func propose(_s,_side,_rules,_budget):
		return {choices=[],status="hold"}

func _initialize():
	call_deferred("run")

func units(s):
	return [s.armies,s.cities,s.economy.funds,s.economy.grain].duplicate(true)

func run():
	assert(ProjectSettings.get_setting("application/config/name").ends_with("M4.11.10"))
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var s=g.sim
	var reg=g.styles.registry
	var before=reg.entries.hero.duplicate(true)
	assert(reg.register("sample","hero","Test",{mode=1,renderer="standard",sun="112233",mist=99}))
	assert(not reg.register("sample","classic","Test",{}))
	assert(not reg.register("../bad","classic","Test",{}))
	var p=reg.entries.sample
	assert(p.mode==4 and p.renderer=="hero" and p.mist==3 and p.sun=="112233" and before==reg.entries.hero)
	g.styles.apply("sample",false)
	assert(g.styles.current=="sample")
	var state=units(s)
	var r=s.economy.rules.ai
	var original=s.regent.policy
	original.propose(s,"shu",r,99999)
	assert(state==units(s))
	s.regent.policy=Hold.new()
	assert(s.regent.launch(s,"shu",r)=="hold" and state==units(s))
	s.regent.policy=original
	var request={ticket=23,practice=false,seconds=20,groups=[],defending=false}
	var protocol=load("res://game/shared/contract.gd")
	var answer=protocol.result(request,"formation",true,0,1)
	for slot in [-1,-2]:
		request.groups.append({slot=slot,mix=[1,0,0,0,0,0,0],side=0 if slot==-1 else 1})
		answer.survivors[slot]=[1 if slot==-1 else 0,0,0,0,0,0,0]
	answer.automatic=true
	assert(not s.encounter.checked_result(request,answer,"rts"))
	var checked=s.encounter.checked_result(request,answer,"formation")
	assert(checked and not checked.automatic)
	answer.survivors[-1][0]=4
	assert(checked.survivors[-1][0]==1 and not s.encounter.checked_result(request,answer,"formation"))
	var command=load("res://game/battle/command.gd")
	assert(not g.battles.register("auto",command))
	assert(not g.battles.register("rts",command))
	assert(not g.battles.register("bad",load("res://game/control/camera.gd")))
	assert(not g.battles.open(g,"missing"))
	assert(g.battles.register("example",command))
	g.panel="选国"
	assert(g.battles.open(g,"example",true))
	assert(g.styles.suspended and not g.battles.open(g,"example",true))
	g.styles.apply("classic",false)
	assert(g.styles.current=="sample")
	g.close_field({})
	assert(not g.styles.suspended and not g.rts and state==units(s))
	g.styles.apply("classic",false)
	assert(g.styles.current=="classic")
	print("PASS architecture410")
	quit()
