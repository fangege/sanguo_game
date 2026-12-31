extends SceneTree
var g
var tests
var checks=0
var failed=0
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func press(key):
	await tests.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			tests.click(g,row[0].get_center())
			return
	check(false,"missing "+key)
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	tests=load("res://game/controls_test.gd").new()
	var s=g.sim
	var f=s.freight
	var h=s.home()
	var dp=-1
	for d in s.cities.values():
		if d.title=="广陵":dp=d.p
	var a=s.cities[h]
	var b=s.cities[dp]
	s.economy.funds[s.player]=20000
	a.grain=14000
	b.grain=0
	g.city_id=h
	g.panel="城池"
	await press("物资运输")
	await press("运货/4/1")
	await press("运发")
	var t=g.carts.active(g)
	check(t and g.panel=="" and a.grain==13000 and t.dest==-1,"stage at home")
	if not t:
		quit(1)
		return
	var id=t.id
	await tests.draw(g)
	var view=g.world.freight_view
	var cart=g.screen(view.fleet[id].position+Vector3.UP*1.1)
	tests.key(g,KEY_ESCAPE)
	check(not g.carts.active(g),"deselect")
	await tests.draw(g)
	tests.click(g,cart)
	print("pick ",cart," panel ",g.panel," selected ",g.selected)
	check(g.carts.active(g)==t and not g.selected,"3D model")
	if g.panel:g.panel=""
	await press("选运/"+str(id))
	check(g.carts.active(g)==t,"tag")
	var target=-1
	for p in s.links[h]:
		if p in s.cities or not s.legal(p) or not f.route(s,s.player,h,p):continue
		g.focus=s.point(p)
		g.smooth=g.focus
		await tests.draw(g)
		var cursor=g.screen(g.world.place(p))
		if g.carts.target(g,cursor)!=p:continue
		target=p
		tests.click(g,cursor,MOUSE_BUTTON_RIGHT)
		break
	check(target>=0 and t.dest==target and t.path.size()>0,"field right click")
	await tests.draw(g)
	for i in 45:
		if not f.marching(s):break
		g.turns.advance(g,.08)
	check(t.p==target and f.ap(t)<f.AP and t.dest==-1 and t.status=="待命","arrive and hold")
	var gold=s.economy.funds[s.player]
	var left=f.ap(t)
	print("FIELD ",t.p," remaining ",left," fee ",t.paid)
	check(t.paid==12 and gold==19988,"fee")
	g.focus=s.point(dp)
	g.smooth=g.focus
	g.labels={}
	await tests.draw(g)
	var city=g.city_xy(b)
	tests.click(g,city,MOUSE_BUTTON_RIGHT)
	print("city ",city," picked ",g.pick(city)," dest ",t.dest)
	check(t.dest==dp and f.incoming(s,dp)[4]==1000,"right click depot")
	await tests.draw(g)
	check(not f.order(s,id,-2) and t.dest==dp,"invalid target atomic")
	tests.key(g,KEY_S)
	check(t.dest==dp and t.path.size()>0,"S pans without cancelling")
	tests.key(g,KEY_BACKSPACE)
	check(not t.path and t.dest==-1 and not f.incoming(s,dp)[4],"stop releases space")
	check(f.ap(t)==left and s.economy.funds[s.player]==gold,"no action refresh")
	check(f.order(s,id,dp),"second route")
	s.play_step(.125,"player")
	check(t.progress>0,"visible progress")
	await press("运输停")
	check(t.status=="待命" and t.progress==0 and t.p==target and t.paid==12,"stop during movement")
	check(s.save_game("user://manual5262.sav") and s.load_game("user://manual5262.sav"),"reload")
	t=f.find(s,id)
	check(t.dest==-1 and f.ap(t)==left and t.charged,"partial budget survives")
	check(not g.carts.active(g),"stale selection cleared")
	f.advance(s)
	check(t.p==target and t.paid==12 and f.ap(t)==60,"settle once")
	f.advance(s)
	check(t.p==target and t.paid==24,"idle fee")
	check(f.order(s,id,dp),"resume")
	for i in 110:
		if not f.marching(s):break
		s.play_step(.125,"player")
	var current=t.node
	check(not f.marching(s) and t.dest==dp and t.path.size()>0,"stop at budget")
	f.advance(s)
	check(t.node==current,"no double move")
	for i in 20:
		if not f.find(s,id):break
		f.advance(s)
	check(not f.find(s,id) and s.cities[dp].grain==1000,"unload")
	s.armies.clear()
	id=f.dispatch(s,s.player,h,-1,[0,0,0,0,1000])
	t=f.find(s,id)
	check(f.order(s,id,target),"guard route")
	f.advance(s)
	var attacker=s.spawn(target,[],300,"wu","普通步兵",800)
	s.state.fronts={}
	f.intercept(s)
	check(f.find(s,id)!=null,"neutral")
	s.peace.engage(s,s.player,"wu")
	var escort=s.spawn(target,[],200,s.player,"普通步兵",300)
	f.intercept(s)
	check(f.find(s,id)!=null,"escort")
	s.armies.erase(escort)
	s.armies[attacker].men=0
	f.intercept(s)
	check(f.find(s,id)!=null,"officer without soldiers")
	s.armies[attacker].men=300
	for d in s.cities.values():
		if d.side=="wu":d.grain=0
	s.run(.001,"ai")
	check(not f.find(s,id) and s.economy.total_food(s,"wu")==1000,"seized")
	f.intercept(s)
	check(s.economy.total_food(s,"wu")==1000,"once only")
	s.armies.erase(attacker)
	id=f.dispatch(s,s.player,h,dp,[0,0,0,0,1000])
	t=f.find(s,id)
	var sea=-1
	for q in t.path:
		if q>=f.SEA and not f.graph.has_point(q%f.SEA):
			sea=q%f.SEA
			break
	check(sea>=0 and f.order(s,id,sea),"water waypoint")
	for i in 8:
		if t.dest==-1:break
		f.advance(s)
	check(t.node==sea+f.SEA and t.dest==-1,"water hold")
	var cost=t.paid
	f.advance(s)
	check(t.paid==cost+6,"boat idle fee")
	attacker=s.spawn(sea,[],300,"wu","普通步兵",800)
	f.intercept(s)
	check(f.find(s,id)!=null,"land cannot capture boat")
	s.armies[attacker].port=h
	f.intercept(s)
	check(not f.find(s,id) and s.economy.total_food(s,"wu")==2000,"boat captured")
	print("ORDERS ",checks," failed=",failed)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
