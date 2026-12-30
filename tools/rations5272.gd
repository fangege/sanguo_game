extends SceneTree
var g
var s
var c
var ui
var checks=0
var failures=0
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func setup():
	g.mobile.enabled=false
	g.begin("wei","228")
	c=s.cities[s.home()]
	c.guard=8000
	s.corps.refresh(c)
	s.economy.funds[s.player]=200000
func group():
	return [c.pool.filter(func(n):return s.heroes[n].injury==0 and s.capacity([n])>=1000).front()]
func field():
	for p in s.links[c.p]:
		if s.legal(p) and p not in s.cities and not s.hostile(p) and not s.occupied(s.armies[0],p,true):return p
	return -1
func post(a,grain):
	s.regent.stand(s,a,c)
	a.men=1000
	a.mix=[1000,0,0,0,0,0,0]
	a.grain=grain
func dispatch_checks():
	for stock in [6000,1500,600,0]:
		setup()
		c.grain=stock
		var uid=s.dispatch(c,group(),1000,"普通步兵",[1000,0,0,0,0,0,0])
		check(uid>=0,"dispatch at "+str(stock)+" "+s.note)
		if uid<0:continue
		var a=s.armies[uid]
		print("dispatch ",stock," carried=",a.grain," left=",c.grain)
		check(a.grain==mini(stock,1500) and c.grain+a.grain==stock,"local only")
		check((not s.departure_notice().is_empty())==(stock<1500),"warn on actual dispatch")
		if stock==600:
			print(s.departure_notice())
			check("携粮 600" in s.departure_notice() and "4 回合" in s.departure_notice() and "缺 900 粮" in s.departure_notice(),"partial detail")
		check(s.economy.ration(a,s)==150,"ordinary march")
		g.selected=[uid]
		g.orders.travel(g,field())
		check(a.path and not g.panel and c.grain+a.grain==stock,"no second debit or modal")
	setup()
	c.grain=600
	var names=group()
	# Equipment is paid for in training. A mismatched formation must
	# still be rejected without spending the already computed food.
	check(s.dispatch(c,names,1000,"普通步兵",[999,0,0,0,0,0,0])<0 and c.grain==600 and names[0] in c.pool,"no payment on rejected dispatch")
	check(s.dispatch(c,names,0,"普通步兵")>=0 and c.grain==600,"officer only")
	check(not s.departure_notice(),"officer only no warning")
	setup()
	c.grain=1500
	s.economy.funds[s.player]=0
	var trained=s.dispatch(c,group(),1000,"普通步兵",[1000,0,0,0,0,0,0])
	check(trained>=0 and c.grain==0 and s.armies[trained].grain==1500,"no second equipment fee")
func march_checks():
	for row in [[0,0,0],[300,600,900],[300,1800,1500],[1900,500,1900]]:
		setup()
		var a=s.armies[0]
		post(a,row[0])
		c.grain=row[1]
		g.selected=[a.id]
		g.orders.travel(g,field())
		check(not g.panel and a.path and not s.stationed(a),"order executed")
		check((not s.departure_notice().is_empty())==(row[2]<1500),"warn after top-up")
		if row[2]==900:check("6 回合" in s.departure_notice(),"total carried, not city stock")
		check(a.grain==row[2] and c.grain==row[0]+row[1]-row[2],"conserve "+str(row))
		g.orders.travel(g,field(),true)
		check(a.grain==row[2] and c.grain==row[0]+row[1]-row[2],"waypoint")
	setup()
	var a=s.armies[0]
	post(a,100)
	c.grain=2000
	check(not s.command(a,field(),false,"跟随",0) and c.grain==2000 and a.grain==100,"rejected order")
	check(s.command(a,c.p,false,"入城") and c.grain==2000 and a.grain==100,"same city")
	check(not s.departure_notice(),"no warning on failure or stay")
	var b=s.armies[1]
	post(b,0)
	g.selected=[a.id,b.id]
	g.orders.travel(g,field())
	check(not g.panel and a.path and b.path,"two orders")
	check(c.grain==0 and a.grain==1500 and b.grain==600,"shared stock")
	check(s.departure_alerts.keys()==[b.id] and "缺 900 粮" in s.departure_notice(),"only second team short")
	var path="user://rations5272.test"
	check(s.save_game(path) and s.load_game(path),"save/load")
	check(s.armies[0].grain==1500 and s.armies[1].grain==600 and s.cities[c.p].grain==0,"persistent")
	check(not s.departure_notice(),"no stale alert on reload")
	setup()
	post(s.armies[0],430)
	post(s.armies[1],20)
	c.grain=0
	g.selected=[0,1]
	g.orders.travel(g,field())
	print(s.departure_notice())
	check("2 队缺粮" in s.departure_notice() and "携粮 20" in s.departure_notice() and "不足 1 回合" in s.departure_notice(),"worst team first")
	check(s.departure_until-Time.get_ticks_msec()>4500,"visible duration")
	s.departure_until=Time.get_ticks_msec()
	check(not s.departure_notice(),"auto hide")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func sail_checks():
	setup()
	for town in s.cities.values():
		if town.type=="port" and s.destinations(town.p):
			c=town
			break
	check(c.type=="port","find port")
	if c.type!="port":return
	c.side=s.player
	var a=s.armies[0]
	post(a,200)
	c.grain=511
	c.ships=0
	var dest=s.destinations(c.p)[0]
	g.selected=[a.id]
	g.orders.travel(g,dest,false,"启航",-1,c.p)
	check(not a.voyage and c.grain==511 and a.grain==200,"no ship")
	check(not s.departure_notice(),"failed sail quiet")
	c.ships=1
	g.orders.travel(g,dest,false,"启航",-1,c.p)
	check(not g.panel and a.voyage and c.grain==0 and a.grain==711,"partial on sail")
	check("携粮 711" in s.departure_notice() and "缺 789 粮" in s.departure_notice() and "启航前往" in s.note,"sail message coexists")
func ui_checks():
	for phone in [false,true]:
		setup()
		g.mobile.enabled=phone
		c.grain=0
		g.open_city(c.p)
		g.action("出征")
		g.draft=group()
		g.troops=1000
		g.layout.saved=[1000,0,0,0,0,0,0]
		await ui.draw(g)
		var btn=g.hud.buttons.filter(func(b):return b[1]=="确认出征")
		check(btn.size()==1,"zero food button phone="+str(phone))
		if not btn:continue
		var pos=btn[0][0].get_center()
		if phone:g.mobile.tap(g,pos,false)
		else:ui.click(g,pos)
		check(not g.panel and g.selected and s.armies[g.selected[0]].grain==0,"zero stock UI issued")
		await ui.draw(g)
		check("已断粮" in s.departure_notice() and not s.event and not g.panel,"warning with no dialog")
		check(g.hud.font.get_string_size(s.departure_notice(),HORIZONTAL_ALIGNMENT_LEFT,-1,26 if phone else 19).x<(1180 if phone else 810),"strip text fits")
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	s=g.sim
	ui=load("res://game/controls_test.gd").new()
	setup()
	for i in 7:
		var mix=[0,0,0,0,0,0,0]
		mix[i]=1000
		check(s.economy.provisions(1000,mix)==[1500,1800,1800,1800,2700,3600,2250][i],"10 turns "+str(i))
		var full=s.economy.provisions(1000,mix)
		check(not s.economy.departure_warning(1000,mix,full) and "9 回合" in s.economy.departure_warning(1000,mix,full-1),"threshold "+str(i))
	check(s.economy.provisions(5000,[0,1500,1000,1000,1000,500,0])==10800,"mixed")
	check(s.economy.provisions(1,[1,0,0,0,0,0,0])==10,"round daily")
	dispatch_checks()
	march_checks()
	sail_checks()
	await ui_checks()
	print("RATIONS checks=",checks," failed=",failures)
	quit(1 if failures else 0)
