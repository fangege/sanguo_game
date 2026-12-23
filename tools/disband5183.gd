extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
var checks=0
var failures=0
var driver=preload("res://game/controls_test.gd").new()

func check(ok,label):
	checks+=1
	if not ok:
		push_error(label)
		failures+=1

func _initialize():
	run.call_deferred()

func prepare(s,slots,space):
	var c=s.cities[s.home()]
	var a=s.armies[0]
	c.pop=s.economy.limits(c).pop-space
	if s.economy.modern:s.war.update(c)
	c.guard=s.economy.limits(c).guard-slots
	c.pool=[c.gov]
	s.corps.sync(c)
	a.p=c.p
	a.pos=s.point(c.p)
	a.station=c.p
	a.kind="骑兵"
	a.men=1000
	a.mix=[201,199,102,198,70,130,100]
	a.grain=673
	return c

# Independent linear reference for the largest feasible post-return garrison.
func expected(s,c,men):
	var trial=c.duplicate(true)
	var cap=s.economy.limits(c).pop
	for kept in range(men,-1,-1):
		var retired=men-kept
		var gain=mini(retired,cap-c.pop)
		trial.pop=c.pop+gain
		if kept==0 or c.guard+kept<=s.economy.limits(trial).guard:
			return [kept,retired,gain,retired-gain]

func scenario(s,era,side,row):
	s.reset(side,era)
	var c=prepare(s,row[0],row[1])
	var a=s.armies[0]
	row=row+expected(s,c,a.men)
	var old=c.duplicate(true)
	var grain=s.economy.grain[side]
	var p=s.disband_plan(c,a)
	var stock=s.corps.add(c.mix,s.corps.portion(a.mix,row[2]))
	check(c==old and a.men==1000,"preview does not settle")
	check([p.kept,p.retired,p.gain,p.overflow]==row.slice(2),"allocation "+str(row))
	check(p.kept+p.gain+p.overflow==a.men,"conservation")
	check(not p.staff_over,"roster fits")
	check(s.disband(0),"commit "+era)
	check(c.guard==old.guard+p.kept and c.mix==stock and s.corps.total(c.mix)==c.guard,"mixed troops")
	check(c.gear[a.kind]==old.gear[a.kind]+p.kept,"no retired soldiers in equipment count")
	check(c.pop==old.pop+p.gain and c.pop<=p.pop_limit,"population cap")
	check(s.economy.grain[side]==grain+a.grain,"grain once")
	check(c.pool==old.pool+a.names and not s.armies.has(0),"officers return")
	check(not s.disband(0) and c.pop==old.pop+p.gain,"cannot repeat")
	if p.retired:
		check(("归田 %d"%p.retired) in s.note and ("人口 +%d"%p.gain) in s.note,"result summary")
		check(("未计入" in s.note)==(p.overflow>0) and s.note in s.state.log.front(),"limit warning and log")
	if p.overflow:
		var path="user://disband5183.test"
		check(s.save_game(path) and s.load_game(path),"save and reload")
		var restored=s.cities[c.p]
		check(restored.pop==p.pop_limit and restored.mix==stock and restored.guard==c.guard and 0 not in s.armies,"persistence")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func promotion(s):
	s.reset("cao","190")
	var c=prepare(s,0,0)
	c.pop=59990
	s.war.update(c)
	c.guard=s.economy.limits(c).guard
	s.corps.sync(c)
	var before=c.guard
	check(c.level==2 and s.economy.limits(c).pop>=60990,"level boundary fixture")
	var result=expected(s,c,1000)
	check(s.disband(0) and c.level==4 and c.pop==59990+result[2],"promotion")
	check(c.guard==before+result[0] and c.guard<=s.economy.limits(c).guard,"final capacity")

func panel(g):
	g.begin("cao","190")
	var s=g.sim
	var c=prepare(s,230,100)
	var a=s.armies[0]
	var result=expected(s,c,1000)
	var guard=c.guard
	var pop=c.pop
	var old_grain=s.economy.grain[s.player]
	s.spend(a)
	var remaining=s.points(a)
	g.open_city(c.p)
	g.action("解编/0")
	await driver.draw(g)
	check(g.panel=="解散确认" and g.hud.buttons.any(func(b):return b[1]=="确认解散"),"partial population room enabled")
	driver.hit_button(g,"取消解散")
	await driver.draw(g)
	check(c.pop==pop and c.guard==guard and s.armies.has(0) and s.economy.grain[s.player]==old_grain,"cancel")
	g.action("部队列表")
	g.action("解编/0")
	await driver.draw(g)
	driver.hit_button(g,"确认解散")
	await driver.draw(g)
	check(g.panel=="部队列表" and c.pop==pop+100 and c.guard==guard+result[0],"list confirmation")
	check(("%d 人未计入"%result[3]) in s.note and s.points(a)==remaining,"limit notification and action points")
	g.begin("cao","190")
	c=prepare(s,0,0)
	a=s.armies[0]
	g.open_city(c.p)
	g.action("解编/0")
	await driver.draw(g)
	check(g.hud.buttons.any(func(b):return b[1]=="确认解散"),"both limits full still enabled")
	var pool=c.pool.duplicate()
	while c.pool.size()<s.economy.limits(c).staff:c.pool.append(c.gov)
	await driver.draw(g)
	check(g.hud.buttons.all(func(b):return b[1]!="确认解散"),"staff still blocks")
	var snapshot=c.duplicate(true)
	check(not s.disband(0) and c==snapshot and s.armies.has(0),"no partial settlement")
	c.pool=pool
	await driver.draw(g)
	driver.hit_button(g,"确认解散")
	await driver.draw(g)
	check(g.panel=="城池" and not s.armies.has(0) and c.pop==snapshot.pop and c.guard==snapshot.guard,"full capacity confirmed")
	check("1000 人未计入" in s.note,"full cap result")

func run():
	var s=Campaign.new()
	for era in ["legacy","190","196","228"]:
		var side="wu" if era=="legacy" else s.eras.campaigns[era].starts.keys()[0]
		for row in [[1200,0],[1000,1800],[250,1000],[250,750],[250,120],[0,0],[0,1000],[-7,1]]:
			scenario(s,era,side,row)
	promotion(s)
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	for theme in g.styles.themes:
		g.hud.menu.art.select(g.hud,theme)
		await panel(g)
		print("verified ",theme)
	print("Disband checks=",checks," failures=",failures)
	quit(int(failures>0))
