extends SceneTree
var g
var s
var controls
var checks=0
var failures=0
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func press(key):
	await controls.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			check(true,key)
			var pos=row[0].get_center()
			if g.mobile.enabled:g.mobile.tap(g,g.mobile.offset+pos*g.mobile.scale if g.mobile.detail else pos,false)
			else:controls.click(g,pos)
			return
	check(false,"missing "+key+" "+str(g.panel)+" "+str(s.event.get("kind")))
func outside(c):
	return s.links[c.p].filter(func(q):return s.legal(q) and q not in s.cities)[0]
func enemy_city():
	return s.cities[s.by_id[s.cfg.starts.shu.capital]]
func defense():
	g.begin("wei","228")
	var c=s.cities[s.home()]
	var b=enemy_city()
	var army=s.armies[s.spawn(outside(c),[b.pool.pop_back()],4000,b.side,"普通步兵",9000)]
	c.guard=4000
	s.corps.sync(c)
	s.war.start(s,army,c)
	g.hud.menu.city=c.p
	return [c,army]
func snapshot(c,a):
	return [c.guard,c.pop,c.spirit,c.siege_food,c.get("sortie_day",-1),a.block,a.p,a.elapsed,a.men,a.grain,a.get("counter",false),s.rng.state,s.state.day,c.pool.map(func(n):return s.heroes[n].energy)]
func cancel_checks():
	var fixture=defense()
	var c=fixture[0]
	var a=fixture[1]
	var before=snapshot(c,a)
	for method in ["button","esc","right","mobile"]:
		g.mobile.enabled=method=="mobile"
		var panel=method in ["right","mobile"]
		if panel:g.open_city(c.p)
		await press("守军出击" if panel else "出城迎敌")
		check(s.war.can_cancel_sortie(s),method+" voluntary")
		match method:
			"esc":controls.key(g,KEY_ESCAPE)
			"right":controls.click(g,Vector2(510,400),MOUSE_BUTTON_RIGHT)
			_:await press("取消出击")
		check(not s.event and s.war.current(s,c)==a,method+" back")
		check(snapshot(c,a)==before,method+" unchanged")
		if panel:check(g.panel=="城池" and g.city_id==c.p,"return to city")
		if s.event:print("stuck ",method);return
	g.mobile.enabled=false
	await press("守军出击")
	var ticket=s.encounter.build(s)
	check(not s.war.cancel_sortie(s),"in combat")
	var reply=load("res://game/battle/automatic.gd").simulate(ticket,s.rng)
	check(s.encounter.accept(s,reply),"accept")
	check(c.sortie_day==s.state.day and s.event.kind=="战报","commit")
	check(not s.war.cancel_sortie(s),"no undo")
	for cause in ["starved","counter"]:
		fixture=defense()
		c=fixture[0]
		a=fixture[1]
		a.elapsed=1
		a.erase("arrival")
		if cause=="starved":c.siege_food=0
		else:a.counter=true
		s.war.process_ready(s)
		await controls.draw(g)
		check(s.event.get("sortie",false) and not s.war.cancel_sortie(s),cause+" forced")
		check(not g.hud.buttons.any(func(row):return row[1]=="取消出击"),cause+" hidden")
		controls.key(g,KEY_ESCAPE)
		check(s.event.get("sortie",false),cause+" esc")
func capture(kind):
	g.begin("wei","228")
	var c=enemy_city()
	var a=s.armies[0]
	var names=a.names.duplicate()
	c.guard=0 if kind=="empty" else 200
	c.wall=0
	s.corps.sync(c)
	a.p=outside(c)
	a.pos=s.point(a.p)
	a.grain=50000
	var men=a.men
	if kind=="empty":s.contact(a,c.p,-1,true)
	else:
		s.contact(a,c.p)
		check(a.has("block"),kind+" siege")
		if not a.has("block"):return
		a.elapsed=a.need
		s.war.launch(s,a)
	check(s.event.get("kind")=="提示",kind+" prompt")
	if not s.event:return
	if kind=="ticket":
		var spec=s.encounter.build(s)
		var answer=load("res://game/battle/automatic.gd").simulate(spec,s.rng)
		check(s.encounter.accept(s,answer),"accept siege")
	else:check(s.resolve(),"auto")
	print(kind," ",c.title," ",a.mode," ",a.men,"/",men," ",s.event.get("impact"))
	check(s.event.get("win",false) and c.side==s.player,kind+" captured")
	check(a in s.my_units(c.p) and s.stationed(a) and a.camp and a.mode=="驻城",kind+" posted")
	check(a.names==names and a.men>0 and not a.has("block"),kind+" preserved")
	check("已入驻" in s.event.get("impact",""),kind+" report")
	check(s.economy.ledger(s,c).posted_food==s.economy.ration(a) and s.economy.rate(s,a)==60,kind+" upkeep")
	if kind=="empty":check(a.men==men and c.guard==0 and a.grain==50000,"no conversion")
	s.event={}
	var path="user://assault5271.test"
	check(s.save_game(path) and s.load_game(path),kind+" reload")
	check(s.stationed(s.armies[0]) and s.armies[0].p==c.p,kind+" persisted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	controls=load("res://game/controls_test.gd").new()
	s=g.sim
	await cancel_checks()
	g.mobile.enabled=false
	for kind in ["empty","auto","ticket"]:capture(kind)
	print("ASSAULT checks=",checks," failed=",failures)
	quit(1 if failures else 0)
