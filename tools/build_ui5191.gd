extends SceneTree
var driver=preload("res://game/controls_test.gd").new()
var g
var failures=0
var clicks=0
func _initialize():run.call_deferred()
func check(ok,label):
	if not ok:
		failures+=1
		push_error(label)
func click(key):
	var buttons=g.hud.buttons.filter(func(b):return b[1]==key)
	check(buttons.size()==1,"missing "+key)
	if not buttons:return
	var xy=buttons[0][0].get_center()
	if g.mobile.enabled:g.mobile.tap(g,xy,false)
	else:driver.click(g,xy)
	clicks+=1
	await driver.draw(g)
func run():
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var s=g.sim
	s.save_path="user://ui5191.test"
	for phone in [false,true]:
		g.mobile.enabled=phone
		g.begin("ma","190")
		var c=s.cities[s.home()]
		g.open_city(c.p)
		await driver.draw(g)
		await click("城市建设")
		check(g.panel=="城市建设","entry")
		var cash=s.economy.funds[s.player]
		await click("太守建设")
		check(c.get("steward",false),"delegate")
		await click("建筑/马厩")
		await click("确认工程")
		check(c.has("project") and c.project.kind=="马厩","stable")
		if not c.has("project"):break
		for i in c.project.days:s.Works.tick(s)
		await driver.draw(g)
		await click("确认工程")
		check(c.has("project") and c.project.tier==2,"upgrade")
		if not c.has("project"):break
		for i in c.project.days:s.Works.tick(s)
		await driver.draw(g)
		await click("拆除建筑")
		await click("取消建设")
		check(s.Works.level(c,"马厩")==2 and s.economy.funds[s.player]==cash-4000,"cancel")
		await click("改建建筑")
		await click("建筑/民居")
		await click("确认工程")
		check(c.has("project") and c.project.kind=="民居" and s.economy.funds[s.player]==cash-3800,"switch")
		if not c.has("project"):break
		for i in c.project.days:s.Works.tick(s)
		await driver.draw(g)
		await click("拆除建筑")
		await click("确认工程")
		check(c.structures.is_empty() and s.economy.funds[s.player]==cash-3500,"remove")
		await click("关闭")
		check(g.panel=="城池","back")
		print("mobile=",phone," clicks=",clicks," failures=",failures)
	quit(int(failures>0))
