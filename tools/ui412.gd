extends SceneTree
var controls=preload("res://game/controls_test.gd").new()
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	assert(g.difficulty==1)
	for c in "简单普通困难极难":assert(g.hud.font.has_char(c.unicode_at(0)))
	for theme in g.styles.themes:
		g.styles.apply(theme,false)
		g.panel="选国"
		g.era_pick="196"
		await controls.draw(g)
		for expected in [2,3,0,1]:
			controls.click(g,Vector2(232,116))
			assert(g.difficulty==expected and g.ai_mode==0 and g.panel=="选国")
		controls.click(g,Vector2(232,116))
		g.begin("wei","228")
		var s=g.sim
		assert(s.ai.level(s)==2)
		var c=s.cities[s.by_id[s.cfg.starts.shu.capital]]
		var who=c.pool.slice(0,1)
		c.pool.erase(who[0])
		var army=s.armies[0]
		var other=s.spawn(army.p,who,200,"shu","普通步兵",100)
		s.contact(army,army.p,other)
		assert(s.encounter.build(s).difficulty==2)
		assert(s.encounter.build(s,1).difficulty==1)
		s.encounter.cancel()
		s.event={}
		g.difficulty=1
	print("PASS ui412 five skins, campaign and practice")
	quit()
