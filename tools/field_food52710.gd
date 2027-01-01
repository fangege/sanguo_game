extends SceneTree
var checks=0
var failures=0
var g
var tests
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func press(key):
	await tests.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			tests.click(g,row[0].get_center())
			return
	check(false,"missing "+key+" in "+g.panel)
func place(s,a,p):
	a.p=p
	a.pos=s.point(p)
	a.erase("station")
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
	var c=s.cities[h]
	c.grain=35000
	c.material[0]=1000
	s.economy.funds[s.player]=20000
	var dest=s.links[h].filter(func(p):return p not in s.cities and s.legal(p) and f.route(s,s.player,h,p,false,true).size()==1)
	# Allow all seven deliveries without consuming rations between legs.
	c.guard=9000
	c.mix=[9000,0,0,0,0,0,0]
	var group=c.pool.slice(0,3)
	var uid=s.dispatch(c,group,8000,"普通步兵",[8000,0,0,0,0,0,0])
	check(uid>=0 and dest.size()>=2,"test setup")
	if failures:
		quit(1)
		return
	var a=s.armies[uid]
	place(s,a,dest[0])
	a.grain=0
	var stock=c.grain
	g.city_id=h
	g.panel="城池"
	await press("物资运输")
	await press("运终")
	await press("运军")
	await press("运给/"+str(uid))
	check(g.freight_panel.uid==uid and g.freight_panel.dest==dest[0],"picked army")
	await press("运货/4/1")
	await press("运发")
	var id=g.freight_panel.current
	var t=f.find(s,id)
	check(t and t.get("recipient",-1)==uid and stock-c.grain==1000 and not a.grain,"manifest")
	if not t:
		print(s.note)
		quit(1)
		return
	await tests.draw(g)
	g.action("关闭")
	tests.key(g,KEY_ESCAPE)
	check(g.panel=="","back on map")
	check(s.save_game("user://armyfood.sav") and s.load_game("user://armyfood.sav"),"reload")
	a=s.armies[uid]
	c=s.cities[h]
	t=f.find(s,id)
	check(t.get("recipient",-1)==uid and t.cargo[4]==1000,"recipient survives")
	place(s,a,dest[1])
	var gold=s.economy.funds[s.player]
	f.advance(s)
	check(a.grain==950 and not f.find(s,id) and gold-s.economy.funds[s.player]==12,"replan and retire")
	check(s.arrivals().any(func(row):return row.id==uid and "950 粮" in row.body),"notice")
	f.advance(s)
	check(a.grain==950 and gold-s.economy.funds[s.player]==12,"no duplicate")
	var mix=[100,0,0,0,2000]
	stock=c.grain
	check(f.dispatch(s,s.player,h,-1,mix,true,uid)<0 and c.grain==stock,"dedicated dispatch grain only")
	id=f.dispatch(s,s.player,h,-1,mix)
	t=f.find(s,id)
	g.carts.choose(g,id)
	g.focus=a.pos
	g.smooth=g.focus
	g.labels={}
	await tests.draw(g)
	var pos=g.unit_xy(a)
	for key in g.labels:
		if key==uid:pos=g.labels[key].get_center()
	print("MAP ",pos," pick=",g.pick(pos)," uid=",uid)
	check(g.pick(pos)==uid,"map hit")
	tests.click(g,pos,MOUSE_BUTTON_RIGHT)
	check(t.get("recipient",-1)==uid,"right click")
	if not t.has("recipient"):f.food_order(s,id,uid)
	var previous=t.dest
	check(not f.food_order(s,id,99999) and t.dest==previous,"invalid order atomic")
	check(f.hold(s,id) and not t.has("recipient"),"stop")
	check(f.food_order(s,id,uid),"resume")
	for i in 25:f.tick(s)
	check(a.grain==2950 and t.cargo==[100,0,0,0,0] and not t.has("recipient") and t.dest==-1,"mixed cargo")
	check(not f.food_order(s,id,uid),"empty cargo rejected")
	check(f.redirect(s,id,h),"send remainder home")
	for i in 25:f.tick(s)
	f.advance(s)
	check(not f.find(s,id) and c.material[0]==1000,"other goods returned")
	var grain=[0,0,0,0,1000]
	place(s,a,h)
	id=f.dispatch(s,s.player,h,-1,grain,true,uid)
	check(id>0 and not f.find(s,id) and a.grain==3950,"same tile")
	var other=s.cities.values().filter(func(x):return x.p!=h and x.side==s.player and f.route(s,s.player,h,x.p)).front()
	place(s,a,other.p)
	id=f.dispatch(s,s.player,h,-1,grain,true,uid)
	t=f.find(s,id)
	check(f.incoming(s,other.p)[4]==0,"no depot reservation")
	check(f.redirect(s,id,other.p) and not t.has("recipient") and f.incoming(s,other.p)[4]==f.remaining(1000,f.estimate(h,t.path,grain).days),"city override")
	g.action("运队/"+str(id))
	await press("运改")
	await press("运军")
	await press("运给/"+str(uid))
	check(t.get("recipient",-1)==uid and f.incoming(s,other.p)[4]==0,"panel redirect")
	g.action("关闭")
	var stored=other.grain
	for i in 60:
		if not f.find(s,id):break
		f.advance(s)
	var expected=3950+f.remaining(1000,t.age)
	check(a.grain==expected and stored==other.grain and not f.find(s,id),"army in town")
	place(s,a,dest[0])
	id=f.dispatch(s,s.player,h,-1,grain,true,uid)
	t=f.find(s,id)
	s.economy.funds[s.player]=0
	f.advance(s)
	check(a.grain==expected and t.cargo[4]==950 and t.status=="欠费停运","unpaid")
	s.economy.funds[s.player]=20000
	f.advance(s)
	check(a.grain==expected+902 and not f.find(s,id),"paid")
	id=f.dispatch(s,s.player,h,-1,grain,true,uid)
	t=f.find(s,id)
	s.armies.erase(uid)
	f.advance(s)
	check(not f.find(s,id) and not t.has("recipient"),"removed target safely unloads at home")
	id=f.dispatch(s,s.player,h,-1,grain)
	a.side="shu"
	s.armies[uid]=a
	check(not f.food_order(s,id,uid),"enemy refused")
	a.side=s.player
	a.men=0
	check(not f.food_order(s,id,uid),"officers without troops")
	a.men=8000
	check(f.food_order(s,id,uid),"set moving target")
	for i in 2:f.tick(s)
	place(s,a,dest[1])
	for i in 25:f.tick(s)
	check(not f.find(s,id) and a.grain==expected+1902,"moving reroute during animation")
	print("FIELD FOOD checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
