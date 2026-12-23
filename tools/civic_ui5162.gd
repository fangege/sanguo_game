extends SceneTree
const Driver=preload("res://game/controls_test.gd")
var checks=0
var failures=0
var driver=Driver.new()

func check(test,label):
	checks+=1
	if not test:
		failures+=1
		push_error(label)

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.begin("cao","190")
	var s=g.sim
	var h=g.hud
	var m=h.menu
	var c=s.cities[s.home()]
	var first=s.state.vaults.cao.filter(func(i):return i.key=="农书").front()
	m.flow(s)
	var before=m.net.duplicate()
	var raw=s.economy.raw_ledger(s,c).crop
	g.open_city(c.p)
	for skin in g.styles.themes:
		m.art.select(h,skin)
		await driver.draw(g)
		var buttons=h.buttons.filter(func(row):return row[1]=="太守典籍")
		check(buttons.size()==1 and not h.buttons.any(func(row):return row[1]!="太守典籍" and row[0].intersects(buttons[0][0])),"shortcut unobstructed")
		driver.hit_button(g,"郡府")
		await driver.draw(g)
		check(g.panel=="全国城池" and h.ranks.faction==s.player,"original overview")
		g.open_city(c.p)
		await driver.draw(g)
		driver.hit_button(g,"太守典籍")
		await driver.draw(g)
		check(g.panel=="宝库" and h.vault.tab==3 and h.vault.hero==c.gov,"city shortcut")
		driver.hit_button(g,"赏赐/"+str(first.id))
		await driver.draw(g)
		check(s.heroes[c.gov].loadout[3].key=="农书","grant")
		driver.hit_button(g,"返回城池")
		await driver.draw(g)
		m.flow(s)
		check(g.panel=="城池" and g.city_id==c.p,"return")
		check(m.net[1]>before[1] and m.net[0]==before[0],"top bar refresh")
		check(s.economy.raw_ledger(s,c).crop>raw,"harvest")
		driver.hit_button(g,"太守典籍")
		await driver.draw(g)
		driver.hit_button(g,"卸下/3")
		await driver.draw(g)
		driver.hit_button(g,"关闭")
		await driver.draw(g)
		m.flow(s)
		check(g.panel=="城池" and m.net==before,"undo and refresh")
	g.open_city(s.cities.values().filter(func(t):return t.side=="cao" and t.type=="port")[0].p)
	await driver.draw(g)
	check(not h.buttons.any(func(row):return row[1]=="太守典籍"),"no port")
	g.open_city(c.p)
	s.heroes[c.gov].injury=1
	await driver.draw(g)
	check(not h.buttons.any(func(row):return row[1]=="太守典籍"),"injured governor")
	print("Civic UI checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
