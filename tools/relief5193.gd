extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
const Transfer=preload("res://game/transfer.gd")
var count=0
var failures=0
func check(ok,label):
	count+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():run.call_deferred()

func neighbor(s,c):
	return s.links[c.p].filter(func(z):return s.legal(z) and z not in s.cities and s.edge(z,c.p) not in s.crossings)[0]

func enemy(s,machines):
	s.economy.rules.ai.active=false
	var c=s.cities[s.home()]
	var side="dong" if s.state.era=="190" else "cao"
	var origin=s.cities[s.by_id[s.cfg.starts[side].capital]]
	s.armies.clear()
	c.guard=500
	c.mix=[500,0,0,0,0,0,0]
	var a=s.armies[s.spawn(neighbor(s,c),[origin.pool.pop_back()],6000,side,"普通步兵",80000)]
	a.mix=[6000-machines,0,0,0,0,0,machines]
	a.objective=c.p
	a.path=[c.p]
	s.peace.engage(s,side,s.player)
	return a

func incoming(offset,machines,era="190"):
	var s=Campaign.new()
	s.reset("ma",era)
	var a=enemy(s,machines)
	var c=s.cities[s.home()]
	var wall=c.wall
	var need=1 if machines else 2
	var label="AI %s / %s "%[offset,machines]
	s.state.clock=0. if offset==0 else s.cfg.initial.daySeconds-offset
	for i in 128:
		s.play_step(.125,"ai")
		if s.event or s.state.day==1:break
	check(not s.event and s.state.day==1 and s.war.current(s,c)==a,label+"arrival")
	if not a.has("block"):return
	check(a.elapsed==0 and a.need==need and c.wall==wall and not a.has("arrival"),label+"no early progress")
	check(s.war.countdown(a)=="围城剩 %d 回合"%need,label+"label")
	s.war.launch(s,a)
	check(not s.event and a.has("block"),label+"premature launch")
	for day in need:
		var ticks=roundi(s.cfg.initial.daySeconds/.125)
		for i in ticks-1:
			s.play_step(.125,"ai")
			if s.event:break
		check(not s.event and a.get("elapsed",-1)==day,label+"full response turn")
		s.play_step(.125,"ai")
		if day+1<need:check(not s.event and s.war.remaining(a)==need-day-1,label+"multi-day")
	check(s.state.day==need+1 and s.event.get("protect",false) and not s.event.get("sortie",false),label+"assault due")

func outgoing():
	var s=Campaign.new()
	s.reset("wei","228")
	s.economy.rules.ai.active=false
	var c=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	c.guard=500
	s.corps.sync(c)
	c.pop=38000
	s.war.update(c)
	var a=s.armies[0]
	a.p=neighbor(s,c)
	a.pos=s.point(a.p)
	a.men=3000
	a.grain=50000
	a.mix=[2700,0,0,0,0,0,300]
	s.contact(a,c.p)
	check(a.get("arrival",false) and a.need==1,"player arrival")
	var path="user://relief5193.test"
	for i in 2:
		check(s.save_game(path) and s.load_game(path),"save/reload")
		a=s.armies[0]
		c=s.cities[c.p]
		check(a.get("arrival",false)==(i==0) and a.elapsed==0,"load exact phase")
		s.war.launch(s,a)
		check(not s.event and a.has("block"),"player early assault")
		s.war.tick(s)
	check(a.elapsed==1 and a.id in s.war.notices(s) and s.war.countdown(a)=="可攻城","ready notice")
	s.war.clear(s,a)
	s.war.start(s,a,c)
	a.grain=0
	s.war.tick(s)
	check(not s.event and not a.has("block") and not a.has("arrival") and not c.has("besieger"),"early withdrawal")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func sortie():
	var s=Campaign.new()
	s.reset("ma","190")
	var a=enemy(s,600)
	var c=s.cities[s.home()]
	s.play_step(.125,"ai")
	c.siege_food=0
	s.war.tick(s)
	s.war.process_ready(s)
	check(not s.event and a.elapsed==0,"no forced sortie on arrival")
	s.war.sortie(s,c)
	check(s.event.get("sortie",false),"voluntary sortie allowed")

func adjust(seats,room,amount):
	var s=Campaign.new()
	s.reset("ma","190")
	var c=s.cities[s.home()]
	var a=s.armies[0]
	a.p=c.p
	a.pos=s.point(c.p)
	a.station=c.p
	if room>=0:c.pop=s.economy.limits(c).pop-room
	s.war.update(c)
	c.guard=s.economy.limits(c).guard-seats
	s.corps.sync(c)
	var t=Transfer.new()
	t.city=c.p
	t.uid=a.id
	if amount==null:amount=a.men
	t.soldiers=a.men-amount
	t.food=a.grain
	var names=a.names.duplicate()
	var old=[a.men,c.guard,c.pop]
	var retired=maxi(amount-seats,0)
	var gain=retired if room<0 else mini(retired,room)
	var plan=t.returns(s,t.soldiers)
	check(plan.gain==gain and plan.overflow==retired-gain and plan.retired==retired,"preview")
	check([a.men,c.guard,c.pop]==old and t.bounds(s,names,true)[0]==0,"preview unchanged")
	var why=t.issue(s,names)
	check(why=="" and t.commit(s,names),"confirm "+why)
	check(c.pop==old[2]+gain and c.guard==old[1]+amount-retired and a.men==old[0]-amount,"population and guard")
	check(s.corps.total(a.mix)==a.men and s.corps.total(c.mix)==c.guard and c.mix.min()>=0,"mix")
	check(not t.commit(s,names) and c.pop==old[2]+gain,"no duplicate")

func controls():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sim.save_path="user://relief5193.test"
	g.begin("ma","190")
	var s=g.sim
	var c=s.cities[s.home()]
	var a=s.armies[0]
	a.p=c.p
	a.pos=s.point(c.p)
	a.station=c.p
	c.guard=s.economy.limits(c).guard
	s.corps.sync(c)
	var prior=c.pop
	var total=a.men
	var driver=preload("res://game/controls_test.gd").new()
	g.open_city(c.p)
	g.action("调配/0")
	await driver.draw(g)
	driver.hit_button(g,"分兵")
	await driver.draw(g)
	check(g.layout.mode=="分兵","open formation")
	var i=g.layout.mix.find(g.layout.mix.max())
	g.layout.action(g,"分/%d/-100"%i)
	await driver.draw(g)
	driver.hit_button(g,"应用")
	await driver.draw(g)
	check(a.men==total and c.pop==prior and g.transfer.soldiers==total-100,"apply only previews")
	driver.hit_button(g,"确认调配")
	check(a.men==total-100 and c.pop==prior+100,"formation confirmation")
	g.begin("ma","190")
	var b=enemy(s,600)
	g.selected=[]
	g.turns.start(g,true)
	for j in 35:
		if not g.turns.active or s.event:break
		g.turns.advance(g,.2)
	check(not g.turns.active and not s.event and s.state.day==1 and b.get("elapsed",-1)==0,"stop auto turns")
	check("围城剩" in s.note,"warning on map")
	g.turns.start(g)
	for j in 35:
		if not g.turns.active or s.event:break
		g.turns.advance(g,.2)
	check(s.state.day==2 and s.event.get("protect",false),"player gets a whole turn")
	g.queue_free()
	await process_frame

func run():
	for offset in [0.,.25,.125]:
		for machines in [0,300,600]:incoming(offset,machines)
	incoming(.125,600,"196")
	outgoing()
	sortie()
	for seats in [0,17,100,150]:
		for room in [-1,10,0]:adjust(seats,room,100)
	adjust(0,-1,-50)
	adjust(0,-1,null)
	await controls()
	print("RELIEF5193 ",count," checks, ",failures," failures")
	quit(int(failures>0))
