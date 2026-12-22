extends SceneTree
const Driver=preload("res://game/controls_test.gd")
var driver=Driver.new()
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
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
	var initial=g.selected.duplicate()
	var art=h.menu.art
	var stock=s.state.vaults.cao
	for i in 9:stock.append(s.armory.create(s.state,"剑",i%3))
	await driver.draw(g)
	driver.hit_button(g,"栏目/内政")
	await driver.draw(g)
	driver.hit_button(g,"执行/宝库")
	await driver.draw(g)
	check(g.panel=="宝库" and h.vault.hero!="","menu")
	for map in g.styles.themes:
		g.styles.apply(map,false)
		for skin in ["follow"]+g.styles.themes.keys():
			art.select(h,skin)
			await driver.draw(g)
			check(art.current==(map if skin=="follow" else skin) and g.panel=="宝库","theme")
			check(h.buttons.all(func(row):return Rect2(140,105,1160,595).encloses(row[0])),"modal hit boxes")
			check(h.buttons.any(func(row):return row[1]=="库类/3"),"slots")
	art.icons=null
	art.frame=null
	art.cards=null
	await driver.draw(g)
	driver.click(g,Vector2(64,614))
	check(g.panel=="宝库" and g.selected==initial and not s.armies[0].path,"map masked")
	driver.hit_button(g,"库页/1")
	await driver.draw(g)
	check(h.vault.page==1,"next page")
	driver.hit_button(g,"库类/0")
	await driver.draw(g)
	driver.hit_button(g,"库将/曹操")
	await driver.draw(g)
	var u=s.heroes["曹操"]
	var first=u.loadout[0]
	var id=stock.filter(func(i):return i.q==2).front().id
	driver.hit_button(g,"赏赐/"+str(id))
	await driver.draw(g)
	check(u.loadout[0].id==id and first in stock,"manual replace")
	driver.hit_button(g,"卸下/0")
	await driver.draw(g)
	check(not u.loadout.has(0),"remove")
	driver.hit_button(g,"自动赏赐")
	await driver.draw(g)
	check(first in stock and stock.any(func(i):return i.q==2),"valuable items intact")
	driver.hit_button(g,"关闭")
	await driver.draw(g)
	check(g.panel=="" and g.selected==initial,"close")
	check(s.save_game("user://vault-test") and s.load_game("user://vault-test"),"reload")
	check(first in s.state.vaults.cao,"return persists")
	print("Vault UI checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
