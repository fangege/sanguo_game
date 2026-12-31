extends SceneTree
var count=0
var failed=0
func check(ok,label):
	count+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func _initialize():run.call_deferred()

func setup(s,carried):
	s.reset("cao","190",true,false)
	var c=s.cities[s.by_id.n7]
	c.side="dong"
	c.pop=s.economy.limits(c).pop
	s.war.update(c)
	c.structures={"粮仓":3,"水利":3}
	c.guard=s.economy.limits(c).guard
	c.mix=[c.guard,0,0,0,0,0,0]
	c.grain=s.Works.storage(c)
	s.state.court={}
	var units=[]
	for side in ["cao","dong"]:
		var group=[]
		for town in s.cities.values():
			if town==c or town.side!=side:continue
			while town.pool and group.size()<3:
				var n=town.pool.pop_back()
				town.leaders.erase(n)
				if town.gov==n:town.gov=""
				group.append(n)
		var p=c.p
		if side=="cao":p=s.links[c.p].filter(func(q):return s.war.land_edge(s,q,c.p) and q not in s.cities and s.land.owner.get(q)==c.p and q not in s.state.fords)[0]
		var u=s.armies[s.spawn(p,group,15000,side,"普通步兵",6000 if side=="cao" else carried)]
		u.mix=[0,15000,0,0,0,0,0]
		if side=="dong":s.regent.stand(s,u,c)
		units.append(u)
	return [c,units[0],units[1]]

func run():
	var s=load("res://game/strategy/campaign.gd").new()
	var path="user://old5367.dat"
	var w=s.war
	if OS.get_cmdline_user_args().has("write"):
		var f=setup(s,16200)
		w.start(s,f[1],f[0])
		check(f[0].siege_food==97994 and f[0].grain==19606,"old reserve")
		check(s.save_game(path),"save old")
		print("OLD ",count," checks ",failed," errors")
		quit(int(failed>0))
		return
	if FileAccess.file_exists(path):
		check(s.load_game(path),"old save loaded")
		var town=s.cities[s.by_id.n7]
		check(town.get("siege_food",0)==48997 and town.grain==0,"legacy balance")
	var r=s.raid
	for n in [1,50,500,1000,3000,5000,10000,15895,30000]:
		var cut=r.split(4706,15895,[{id=1,men=n}])
		var expected=int(4706*mini(n,15895)/15895)
		check(cut.loss==expected and cut.shares[1]==int(expected/2),"size "+str(n))
	var rng=RandomNumberGenerator.new()
	rng.seed=5368
	for trial in 500:
		var list=[]
		var total=0
		for i in rng.randi_range(1,8):
			var n=rng.randi_range(1,17000)
			total+=n
			list.append({id=i,men=n})
		var cut=r.split(4706,15895,list)
		var loot=int(cut.loss/2)
		check(cut.loss==int(4706*mini(15895,total)/15895) and cut.shares.values().reduce(func(a,b):return a+b,0)==loot and list.all(func(a):return absf(float(a.men*loot)/total-cut.shares[a.id])<1.),"shares "+str(trial))
	for carried in [0,16200]:
		var f=setup(s,carried)
		var c=f[0]
		var a=f[1]
		var u=f[2]
		w.start(s,a,c)
		check(c.siege_food==48997 and c.grain==0 and w.consumption(s,c)==3769,"siege setup")
		var expected_stock=48997+carried
		var turns=0
		while turns<43 and not s.event:
			a.grain=s.grain_base(a) # Keep the attacker supplied to isolate defender decay.
			s.state.day+=1
			s.feed_armies()
			w.tick(s)
			turns+=1
			var paid=maxi(0,expected_stock-3769)
			expected_stock=paid-int(maxi(0,paid-26383)/4)
			check(w.stock(s,c)==expected_stock,"food "+str(turns))
			if turns==1:check(u.grain==carried-(paid-expected_stock-int((paid-expected_stock)*45228/paid)),"city first, shared decay")
		check(turns==(13 if carried else 11) and s.event.get("starved",false) and s.event.get("sortie",false),"sortie "+str(turns))
	var f=setup(s,16200)
	var c=f[0]
	var a=f[1]
	var e=s.economy
	check(r.seat(s,a)<0,"neutral")
	s.peace.engage(s,a.side,c.side)
	c.grain=12000
	var before=e.ledger(s,c)
	var power=e.army_force(s,a)
	check(r.start(s,a) and s.points(a)==0,"start")
	check(is_equal_approx(e.army_force(s,a),power*.8),"defense")
	var l=e.ledger(s,c)
	check(l.raided==int(before.crop*15000/c.guard) and before.food+before.city_decay-l.food-l.city_decay==l.raided,"ledger")
	var b=s.armies[s.spawn(s.land.districts[c.p].filter(func(p):return p!=a.p and p not in s.cities and p not in s.state.fords)[0],["临时"],1000,a.side,"普通步兵",300)]
	b.mix=[1000,0,0,0,0,0,0]
	s.heroes["临时"]=s.heroes[a.names[0]].duplicate(true)
	s.heroes["临时"].erase("march_day")
	check(r.start(s,b),"second unit")
	var books=e.accounts(s)
	check(books[c.p].crop==0 and a.grain==6000,"capped preview")
	var pool=int(before.crop/2)
	e.close_books(s)
	r.settle(s,books)
	check(a.grain+b.grain==6300+pool and c.grain==12000-before.army-before.mouths-books[c.p].city_decay,"one settlement")
	s.stop(b)
	check(not r.active(s,b),"cancel")
	s.armies.erase(b.id)
	s.heroes.erase("临时")
	c.grain=12000
	s.state.day+=1
	w.start(s,a,c)
	check(r.start(s,a),"besieger")
	a.grain=s.grain_base(a)-17
	l=e.ledger(s,c)
	check(l.crop==0 and l.food==0 and l.raided>0,"blockaded harvest")
	var old=a.grain
	e.close_books(s)
	check(l.loot[a.id]==17 and a.grain==old+17 and c.siege_food==12000,"no stock theft")
	w.tick(s)
	w.cancel(s,a)
	check(c.grain+f[2].grain==28200-3769 and not a.has("raid"),"relief conservation")
	for n in [19000,30000,49999,50000,69999,70000,99999,100000,181000]:
		var cd=s.cities[s.by_id.cd]
		for win in [true,false]:
			cd.pop=n
			w.update(cd)
			var lv=cd.level
			a.rush=1
			w.damage(s,cd,a,win,99999)
			var minimum=maxi(cd.population_floor,s.Works.POP[maxi(0,lv-2)])
			check(cd.pop==maxi(n-99999*(8 if win else 1),mini(n,minimum)) and cd.level>=lv-1 and cd.level<=lv,"Chengdu "+str(n))
			if n>=100000:check(cd.pop>=70000 and cd.level==4,"metropolis floor")
	s.state.day+=1
	check(r.start(s,a),"restart")
	s.state.truces={s.peace.key(c.side,a.side):s.state.day+10}
	r.clean(s)
	check(not a.has("raid") and not r.start(s,a),"truce")
	s.state.truces.clear()
	s.state.day+=1
	check(r.start(s,a),"resume after truce")
	c.side=a.side
	s.outcomes()
	check(not a.has("raid") and not r.start(s,a),"ownership")
	c.side="dong"
	s.state.day+=1
	a.retreat=true
	check(not r.start(s,a),"retreat")
	a.retreat=false
	a.port=a.p
	check(not r.start(s,a),"ships")
	a.port=-1
	a.men=0
	check(not r.start(s,a),"no troops")
	a.men=50
	check(r.start(s,a),"50 men")
	s.stop(a)
	check(not a.has("raid"),"stop")
	if OS.get_cmdline_user_args().has("ui"):await ui()
	print("RAID ",count," checks ",failed," errors")
	quit(int(failed>0))

func ui():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	var controls=load("res://game/controls_test.gd").new()
	g.begin("cao","190")
	var s=g.sim
	var a=s.my_units()[0]
	var c=s.cities[s.by_id.n7]
	var p=s.links[c.p].filter(func(q):return s.war.land_edge(s,q,c.p) and q not in s.cities and s.land.owner.get(q)==c.p and q not in s.state.fords)[0]
	a.p=p
	a.pos=s.point(p)
	a.erase("station")
	s.stop(a)
	s.peace.engage(s,a.side,c.side)
	g.panel=""
	g.selected=[a.id]
	await controls.draw(g)
	check(g.hud.buttons.any(func(row):return row[1]=="劫掠"),"raid button")
	g.action("劫掠")
	check(s.raid.active(s,a),"action")
	await controls.draw(g)
	check(g.hud.menu.grid.commands(g.hud,-1).any(func(row):return row[0]=="停掠"),"stop button")
	check(s.save_game("user://raid.dat") and s.load_game("user://raid.dat"),"save raid")
	a=s.armies[a.id]
	check(s.raid.active(s,a),"restored")
	g.action("劫掠")
	check(not s.raid.active(s,a) and s.points(a)==0,"cancel, no refund")

	s.state.day+=1
	g.mobile.enabled=true
	g.mobile.drawer="军令"
	await controls.draw(g)
	var buttons=g.hud.buttons.filter(func(b):return b[1]=="劫掠")
	check(buttons.size()==1,"touch command")
	if buttons:
		g.mobile.tap(g,buttons[0][0].get_center(),false)
		check(s.raid.active(s,a),"mobile tap")
	g.mobile.enabled=false
	s.stop(a)
	await load("res://game/menu_test.gd").new().check(g)
