extends SceneTree
var count=0
var failed=0
var s
var c
var a
var e
func check(ok,msg):
	count+=1
	if not ok:
		failed+=1
		print("FAIL ",msg)

func setup(men):
	s.reset("cao","190")
	c=s.cities[s.by_id.hz]
	c.guard=8406
	c.spirit=30
	c.pop=115165
	c.grain=0
	c.mix=[8406,0,0,0,0,0,0]
	s.war.update(c)
	c.wall=100
	e.funds[c.side]=9000000
	s.peace.engage(s,s.player,c.side)
	var p=s.land.districts[c.p].filter(func(j):return j not in s.cities and j not in s.state.fords and s.legal(j) and not s.river.water.has_point(j))[0]
	a=s.my_units()[0]
	a.p=p
	a.pos=s.point(p)
	a.men=men
	a.mix=[men,0,0,0,0,0,0]
	a.erase("station")
	s.stop(a)
	check(s.raid.start(s,a),"raid")

func losses():
	setup(10000)
	var n=c.pool[0]
	s.heroes[n].lead=95
	s.heroes[n].war=95
	e.court.commit(s,c.side,{"太尉":n})
	s.state.plans32={c.side:{"jobs":{c.p:"急防"}}}
	check(e.ledger(s,c).food==-957,"Han Zhong ledger")
	c.project={kind="粮仓",tier=1,days=2,left=2}
	for i in range(1,11):
		s.state.day+=1
		var prev=e.forecast(s,c)
		var guard=c.guard
		var pop=c.pop
		var wall=c.wall
		var l=e.close_books(s)[c.p]
		e.collect(s,c,l)
		s.Works.tick(s)
		var lines=e.famine_lines(c,e.forecast(s,c))
		print("Hanzhong ",i," ",c.guard," ",c.pop," ",c.spirit," ",c.wall," ",lines)
		check(l.shortage and c.famine.days==i and prev.famine==c.famine,"tier "+str(i))
		check(prev.growth==0 and prev.men==0 and prev.net==c.pop-pop,"recruitment")
		check(c.guard==guard-ceili(guard*(.05 if i<3 else .10 if i<6 else .15)) and c.guard==s.corps.total(c.mix),"soldiers")
		check(c.pop==pop-ceili(pop*(0. if i<3 else .005 if i<6 else .01)),"people")
		check(c.wall==wall-(0 if i<3 else 3 if i<6 else 5) and c.spirit==20,"defense")
		check(c.project.left==2 and s.Works.quote(s,c,"水利").error=="断粮暂停建设","construction")
		check(lines[0]=="连续断粮 %d 回合"%i and lines[1]=="本轮 兵−%d 人口−%d"%[guard-c.guard,pop-c.pop],"display")
	c.grain=-e.ledger(s,c).food
	check(e.famine_lines(c,e.forecast(s,c))[2]=="下轮预计恢复供粮","exactly enough")
	var l=e.close_books(s)[c.p]
	e.collect(s,c,l)
	s.Works.tick(s)
	check(not c.has("famine") and c.project.left==1 and c.wall>66,"recovery")
	e.collect(s,c,e.close_books(s)[c.p])
	check(c.famine.days==1,"new streak")
	c.pop=c.population_floor
	check(e.famine_loss(c,8).pop==0,"floor")
	c.spirit=90
	for tier in 3:check(e.famine_loss(c,[1,3,6][tier]).spirit==[10,15,20][tier],"morale tier")

func rescue():
	setup(500)
	c.famine=e.famine_loss(c,3)
	for town in s.cities.values():
		if town.side!=c.side or town.type!="city" or town.p==c.p:continue
		town.grain=s.Works.storage(town)
		town.guard=e.limits(town).guard
		s.corps.sync(town)
	var total=0
	for town in s.cities.values():
		if town.side==c.side:total+=town.grain
	s.freight.supply.plan(s)
	var trips=s.state.convoys.filter(func(t):return t.dest==c.p)
	if trips:print("Food ",s.cities[trips[0].origin].title," ",trips[0].cargo)
	check(trips.size()==1 and trips[0].cargo.slice(0,4)==[0,0,0,0] and trips[0].cargo[4]>0,"grain priority")
	for town in s.cities.values():
		if town.side==c.side:total-=town.grain
	for t in s.state.convoys:
		if t.side==c.side:total-=t.cargo[4]
	check(total==0 and c.grain==0,"physical freight")
	var stock={}
	for d in s.cities.values():stock[d.p]=[d.guard,d.grain,d.pool.size()]
	s.raid.respond(s)
	s.raid.respond(s)
	var teams=s.armies.values().filter(func(u):return u.has("chase_raid"))
	if teams:print("Chase ",s.cities[teams[0].origin].title," ",teams[0].names," ",teams[0].men," ",teams[0].grain)
	check(teams.size()==1,"one interception")
	if teams:
		var t=teams[0]
		var d=s.cities[t.origin]
		check([d.guard+t.men,d.grain+t.grain,d.pool.size()+t.names.size()]==stock[d.p] and d.p!=c.p,"real sortie")
		check(s.save_game("user://response.dat"),"save response")
		for i in 30:
			if s.event or t.id not in s.armies:break
			s.regent.move(s,t,1.)
		check(s.event.get("kind")=="提示","intercept contact "+s.event.get("kind",""))
		check(s.load_game("user://response.dat"),"load response")
		c=s.cities[c.p]
		t=s.armies[t.id]
		check(c.famine.days==3 and s.raid.pursuing(s,t),"save fields")
		s.raid.cancel(s.armies[a.id])
		s.regent.move(s,t,1.)
		check(not t.has("chase_raid"),"stop pursuit")
	if trips:
		var food=trips[0].cargo[4]
		for i in 15:
			s.state.day+=1
			s.freight.advance(s)
			if c.grain:break
		print("ARRIVAL ",c.grain)
		check(c.grain==food,"arrival")

func local_defense():
	setup(500)
	var name=c.pool.pop_back()
	var u=s.armies[s.spawn(c.p,[name],1500,c.side,"普通步兵",8000)]
	u.mix=[1500,0,0,0,0,0,0]
	s.regent.stand(s,u,c)
	var l=e.ledger(s,c)
	check(not e.shortage(s,c,l,-l.posted_food) and e.shortage(s,c,l,-l.posted_food-1),"carried food only covers posted rations")
	s.state.fog=true
	s.strategy.intel[c.side]={}
	s.raid.respond(s)
	check(not u.has("chase_raid"),"hidden enemy")
	s.state.fog=false
	s.raid.respond(s)
	check(u.has("chase_raid") and not s.stationed(u) and u.grain==8000 and c.guard==8406,"use stationed force")
	s.raid.cancel(a)
	s.raid.respond(s)
	check(not u.has("chase_raid"),"stand down")
	setup(50000)
	s.raid.respond(s)
	check(not s.armies.values().any(func(t):return t.has("chase_raid")),"decline hopeless fight")
	s.stop(a)
	a.p=s.links[c.p].filter(func(j):return j not in s.cities and s.war.land_edge(s,j,c.p))[0]
	a.pos=s.point(a.p)
	a.grain=50000
	s.war.start(s,a,c)
	var siege=e.close_books(s)[c.p]
	e.collect(s,c,siege)
	check(siege.stage and not siege.shortage and not c.has("famine") and c.guard==8406,"no duplicate penalty in siege")

func bots():
	setup(500)
	# Hand the player army to the AI and resolve the next strategic round.
	s.player="bei"
	s.state.player=s.player
	s.rng.seed=53610
	c.grain=30000
	if c.pool.size()<2:
		var base=s.cities.values().filter(func(d):return d.side==c.side and d.pool.size()>2)[0]
		var officer=base.pool.filter(func(n):return n!=base.gov)[0]
		base.pool.erase(officer)
		base.leaders.erase(officer)
		c.pool.append(officer)
	s.daily()
	var teams=s.armies.values().filter(func(u):return u.has("chase_raid"))
	check(teams.size()==1,"daily AI response")
	if not teams:return
	var t=teams[0]
	print("From ",s.cities[t.origin].title," ",t.names," ",t.men)
	check(t.side==c.side and t.origin==c.p and t.chase_raid==a.id,"local response")
	for i in 50:
		if a.id not in s.armies or t.id not in s.armies:break
		s.regent.move(s,t,1.)
	check(a.id not in s.armies and t.id in s.armies,"AI defeats raider")
	if t.id in s.armies:
		s.regent.move(s,t,1.)
		check(not t.has("chase_raid") and not e.ledger(s,c).get("raided",0),"AI returns and crop restored")
	print("Bots ",t.names," ",t.men," raider gone ",a.id not in s.armies)

func panels():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.set_process_input(false)
	var controls=load("res://game/controls_test.gd").new()
	g.begin("cao","190")
	for p in [g.sim.by_id.hz,g.sim.home()]:
		var town=g.sim.cities[p]
		town.famine={days=6,guard=830,pop=1135,spirit=0,wall=5}
		town.grain=0
		g.open_city(p)
		g.mouse=Vector2(268,358)
		g.mobile.enabled=false
		await controls.draw(g)
		check(g.panel=="城池" and "预备兵和人口" in g.hud.hint,"desktop loss detail "+g.hud.hint)
		g.mobile.enabled=true
		await controls.draw(g)
		check(g.hud.buttons.any(func(row):return row[1]=="@详情"),"landscape city")
		g.mobile.enabled=false
	g.queue_free()
	await process_frame

func _initialize():run.call_deferred()
func run():
	s=load("res://game/strategy/campaign.gd").new()
	e=s.economy
	var legacy=OS.get_cmdline_user_args()
	if legacy:
		if legacy[0]=="write":
			s.reset("cao","190")
			check(s.save_game(legacy[1]),"write old save")
			quit(int(failed>0))
			return
		check(s.load_game(legacy[1]) and not s.cities[s.by_id.hz].has("famine"),"older save")
	losses()
	rescue()
	local_defense()
	bots()
	if legacy.has("ui"):await panels()
	print("FAMINE ",count," checks ",failed," errors")
	quit(int(failed>0))
