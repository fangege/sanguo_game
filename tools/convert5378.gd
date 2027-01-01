extends SceneTree
# Run with "write" on M5.37.7 then "read" on the new pack using the same isolated user directory.
var checks=0
var failures=0
var g
var s
var c
var d
var ui
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func _initialize():run.call_deferred()
func fresh():
	s.reset("wei","228",true,false)
	c=s.cities[s.home()]
	c.structures={"校场":1,"马厩":1,"器械坊":1}
	c.material=[2000,3000,4000]
	c.guard=3500
	c.mix=[3500,0,0,0,0,0,0]
	c.grain=12000
	s.economy.funds[s.player]=50000
func snapshot(town):
	return [town.mix.duplicate(),town.guard,town.pop,town.grain,town.material.duplicate(),s.economy.funds.duplicate(),s.state.day,s.revision]
func refused(town,plan,why):
	var old=snapshot(town)
	var q=d.convert(s,town,plan)
	check(q.reason!="" and old==snapshot(town),why)
func fixtures(write):
	for era in ["legacy","190","196","228"]:
		s.reset("wei" if era in ["legacy","228"] else "cao",era,true,false)
		var path="user://pending-"+era+".sav"
		if write:
			c=s.cities[s.home()]
			c.training.mode=2
			c.training.queue[1]=800
			var n=mini(90,c.mix[0])
			c.mix[0]-=n
			c.mix[1]+=n
			check(s.save_game(path),"write "+era)
		else:
			var raw=FileAccess.open(path,FileAccess.READ).get_var(false)
			check(s.load_game(path),"load "+era)
			check(s.economy.funds==raw.funds,"migration gold")
			for city in s.cities.values():
				if city.side!=s.player:continue
				var old=raw.cities[city.p]
				check(city.mix==old.mix and city.material==old.material and city.guard==old.guard and city.training.queue==s.corps.ZERO,"old inventory")
			c=s.cities[s.home()]
			var before=snapshot(c)
			d.tick(s)
			check(snapshot(c).slice(0,5)==before.slice(0,5) and s.economy.funds[s.player]==raw.funds[s.player],"no deferred charge")
			check(s.save_game("user://updated.sav") and s.load_game("user://updated.sav"),"resave")
func rules():
	fresh()
	var one=[0,100,0,0,0,0,0]
	var batch=[0,200,100,100,100,100,200]
	var before=snapshot(c)
	var q=d.quote(s,c,batch)
	check(not q.reason and q.gold==800 and q.materials==[200,350,770] and snapshot(c)==before,"pure preview")
	check(not d.convert(s,c,batch).reason and c.mix==[2700,200,100,100,100,100,200],"all six same turn")
	check(c.guard==3500 and c.pop==before[2] and c.grain==before[3] and s.state.day==before[6],"no time, food or population")
	check(c.material==[1800,2650,3230] and s.economy.funds[s.player]==49200,"single debit")
	refused(c,[0,0,0,0,0,0,1],"engine full")
	refused(c,[0,700,501,0,0,0,0],"shared capacity")
	refused(c,[0,0,0,0,500,101,0],"shared stable")
	refused(c,[0,-5,0,0,0,0,0],"negative")
	refused(c,[1,0,0,0,0,0,0],"wrong source")
	refused(c,[0,100],"short order")
	refused(c,s.corps.ZERO,"empty")
	fresh()
	var other=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	refused(other,one,"enemy")
	for t in s.cities.values():
		if t.side==s.player and t.type!="city":refused(t,one,t.type)
	c.material[1]=349
	refused(c,batch,"late iron shortage")
	c.material[1]=350
	s.economy.funds[s.player]=799
	refused(c,batch,"late gold shortage")
	s.economy.funds[s.player]=800
	check(not d.convert(s,c,batch).reason and s.economy.funds[s.player]==0 and c.material[1]==0,"exact funds and iron")
	fresh()
	c.structures.erase("马厩")
	refused(c,batch,"missing stable")
	c.grain=0
	refused(c,one,"no grain")
	c.grain=1000
	c.mix[0]=99
	c.guard=99
	refused(c,one,"not enough militia")
	var pos=s.links[c.p].filter(func(p):return p not in s.cities and s.war.land_edge(s,p,c.p))[0]
	var foe=s.armies[s.spawn(pos,[other.pool.pop_back()],18000,other.side,"普通步兵",9000)]
	s.peace.engage(s,c.side,other.side)
	s.war.start(s,foe,c)
	check(s.war.current(s,c)==foe,"siege fixture")
	refused(c,[0,1,0,0,0,0,0],"siege")
	fresh()
	var rng=RandomNumberGenerator.new()
	rng.seed=5378
	for trial in 100:
		c.material=[rng.randi_range(0,1400),rng.randi_range(0,2100),rng.randi_range(0,2500)]
		s.economy.funds[s.player]=rng.randi_range(0,1800)
		var v=s.corps.ZERO.duplicate()
		for k in range(1,7):
			var limit=d.maximum(s,c,v,k)
			v[k]=limit
			if limit:check(not d.quote(s,c,v).reason,"affordable maximum")
			v[k]+=1
			check(d.quote(s,c,v).reason!="","maximum plus one")
			v[k]=rng.randi_range(0,limit)
	fresh()
	check(not d.convert(s,c,[0,0,1,0,0,0,0]).reason and c.material==[2000,2999,3999] and s.economy.funds[s.player]==49999,"round up")
	for i in 3:
		s.daily()
		check(c.mix.slice(1)==[0,1,0,0,0,0],"no automatic conversions")
	check(s.cities.values().any(func(t):return t.side!=s.player and t.guard>t.mix[0]),"AI trains")
func draw():
	g.hud.queue_redraw()
	await process_frame
	await process_frame
func click(key):
	await draw()
	var buttons=g.hud.buttons.filter(func(b):return b[1]==key)
	check(buttons.size()==1,key)
	if not buttons:return
	var p=buttons[0][0].get_center()
	if g.mobile.enabled:
		if g.mobile.detail:p=p*g.mobile.scale+g.mobile.offset
		g.mobile.tap(g,p,false)
	else:ui.click(g,p)
	await draw()
func screens():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	s=g.sim
	ui=load("res://game/controls_test.gd").new()
	c=s.cities[s.home()]
	c.structures={"校场":1,"马厩":1,"器械坊":1}
	for style in [["hero","follow"],["jade","follow"],["classic","follow"],["hero","classic"],["classic","hero"]]:
		g.styles.apply(style[0],false)
		g.hud.menu.art.select(g.hud,style[1])
		if style[1]=="classic":g.hud.menu.art.icons=null
		for mobile in [false,true]:
			g.mobile.enabled=mobile
			c.guard=2500
			c.mix=[2500,0,0,0,0,0,0]
			c.material=[237,1000,2000]
			s.economy.funds[s.player]=3000
			g.open_city(c.p)
			await click("预备兵")
			var prev=snapshot(c)
			await click("训/1/100")
			await click("训/1/-100")
			await click("最多/5")
			check(g.layout.pending[5]==237 and snapshot(c)==prev,"limited maximum")
			await click("重选")
			await click("训/3/100")
			await click("返回")
			check(snapshot(c)==prev and not g.layout.mode,"cancel")
			await click("预备兵")
			check(g.layout.pending==s.corps.ZERO,"no stale draft")
			await click("训/5/100")
			await click("训/1/100")
			check(snapshot(c)==prev,"no early debit")
			for b in g.hud.buttons:check(Rect2(0,0,1440,810).encloses(b[0]),"bounds")
			await click("确认转兵")
			check(c.mix==[2300,100,0,0,0,100,0] and c.material==[137,780,2000] and s.economy.funds[s.player]==2810,"paid")
			var paid=snapshot(c)
			g.layout.action(g,"确认转兵")
			check(paid==snapshot(c),"double confirm")
			await click("还/1")
			check(c.mix[1]==0 and c.mix[0]==2400 and c.material[1]==860,"retire")
			await click("返回")
			g.action("关闭")
	g.queue_free()
	await process_frame
func run():
	s=load("res://game/strategy/campaign.gd").new()
	d=s.corps.Drill
	var write=OS.get_cmdline_user_args().has("write")
	fixtures(write)
	if not write:
		rules()
		await screens()
	print("CONVERSION checks=",checks," failures=",failures)
	quit(int(failures>0))
