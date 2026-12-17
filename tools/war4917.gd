extends SceneTree
var controls=preload("res://game/controls_test.gd").new()
func _initialize():
	call_deferred("run")
func adjacent(s,p):
	return s.links[p].filter(func(q):return s.legal(q) and q not in s.cities and q not in s.state.fords and not s.hostile(q)).front()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var s=g.sim
	for theme in ["classic","ink","dark","pixel","hero"]:
		g.begin("wei","228")
		g.styles.apply(theme,false)
		var a=s.armies[0]
		var c=s.cities[s.by_id.cd]
		a.p=adjacent(s,c.p)
		a.pos=s.point(a.p)
		a.erase("station")
		c.guard=500
		assert(s.travel([0],c.p))
		g.turns.advance(g,.1)
		assert(s.event.kind=="宣战" and not s.event.incoming and not a.has("block"))
		await controls.draw(g)
		assert(g.hud.buttons.size()==2)
		g.action("自动战斗")
		assert(s.event.kind=="宣战")
		controls.key(g,KEY_ESCAPE)
		assert(not s.event and not a.path and s.new_conflict(c.side))
		assert(s.travel([0],c.p))
		g.turns.advance(g,.1)
		await controls.draw(g)
		controls.click(g,Vector2(820,484))
		assert(a.has("block") and not s.event and s.peace.fighting(s,s.player,c.side))
		assert(s.peace.restriction(s,c.side,-1)!="")
		s.war.clear(s,a)
		assert(s.travel([0],c.p))
		g.turns.advance(g,.1)
		assert(not s.event and a.has("block"))
		print("PASS declaration ",theme)
	for kind in ["siege","field","empty","ford"]:
		g.begin("wei","228")
		var a=s.armies[0]
		var b=s.armies[1]
		var c=s.cities[s.home()]
		var p=c.p
		c.guard=0 if kind=="empty" else 200
		if kind=="ford":
			p=s.state.fords.keys()[0]
			s.state.fords[p].side=s.player
		if kind=="field":
			p=adjacent(s,p)
			a.p=p
			a.pos=s.point(p)
		else:
			s.armies.erase(0)
		b.side="shu"
		b.p=adjacent(s,p)
		b.pos=s.point(p) if kind=="ford" else s.point(b.p)
		b.path=[p]
		b.objective=p
		b.erase("station")
		b.grain=9999
		g.turns.active=true
		g.turns.remaining=4.
		g.turns.until_day=5
		g.turns.advance(g,.1)
		assert(s.event.kind=="宣战" and s.event.incoming and s.event.side=="shu")
		var clock=s.state.clock
		g.turns.advance(g,.2)
		assert(s.state.clock==clock and g.turns.until_day==1)
		await controls.draw(g)
		assert(g.hud.buttons.size()==1)
		controls.click(g,Vector2(711,484))
		if kind=="siege":assert(not s.event and b.has("block"))
		elif kind=="empty":assert(s.event.kind=="战报")
		else:assert(s.event.kind=="提示")
		print("PASS incoming ",kind)
	print("PASS war4917")
	quit()
