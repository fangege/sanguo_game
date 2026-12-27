extends SceneTree
func _initialize():go.call_deferred()
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	var tools=load("res://game/controls_test.gd").new()
	var s=g.sim
	var c=s.cities[s.by_id.jm]
	c.guard=500
	c.grain=300
	s.corps.refresh(c)
	s.daily()
	var teams=s.state.convoys.filter(func(a):return a.dest==c.p and a.side==c.side)
	check(teams.size()==1,"one AI convoy after daily settlement")
	if not teams:
		quit(1)
		return
	var cart=teams[0]
	print("LIVE ",s.cities[cart.origin].title,"->",c.title," ",cart.cargo)
	g.panel=""
	g.selected=[]
	g.focus=s.point(cart.p)
	g.smooth=g.focus
	await tools.draw(g)
	var view=g.world.freight_view
	check(view.fleet.has(cart.id),"visible model")
	check(not g.hud.buttons.any(func(row):return row[1]=="选运/"+str(cart.id)),"no order button")
	if cart.id in view.fleet:
		var pos=g.screen(view.fleet[cart.id].position+Vector3.UP*1.1)
		check(g.carts.pick(g,pos)<0,"not selectable")
	s.state.fog=true
	s.sight.refresh(s)
	await tools.draw(g)
	check(not s.sight.seen(cart.p) and cart.id not in view.fleet,"fog hides convoy")
	s.state.fog=false
	s.sight.refresh(s)
	await tools.draw(g)
	check(cart.id in view.fleet,"fog off")
	var file="user://supply_live.sav"
	check(s.save_game(file) and s.load_game(file),"real daily save")
	check(s.state.convoys.any(func(t):return t==cart),"manifest after load")
	print("SUPPLY UI checks=",checks," failed=",failures)
	quit(1 if failures else 0)
