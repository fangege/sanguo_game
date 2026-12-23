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
	var n=c.gov
	var u=s.heroes[n]
	var second=s.cities.values().filter(func(t):return t.type=="city" and t.side==s.player and t.p!=c.p).front()
	var other=second.gov
	var manual=s.armory.create(s.state,"兵书",1)
	s.state.vaults.cao.append(manual)
	for skin in g.styles.themes:
		m.art.select(h,skin)
		g.open_city(c.p)
		await driver.draw(g)
		check(not h.buttons.any(func(row):return row[1]=="太守典籍" or row[1].begins_with("宝库")),"no city equipment controls")
		g.action("太守典籍")
		check(g.panel=="城池","no obsolete shortcut")
		driver.hit_button(g,"郡府")
		await driver.draw(g)
		check(g.panel=="全国城池" and h.ranks.faction==s.player,"overview intact")
		g.action("画像/"+n)
		await driver.draw(g)
		driver.hit_button(g,"成长")
		await driver.draw(g)
		check(h.buttons.filter(func(row):return row[1].begins_with("宝库/")).size()==4,"four officer slots")
		driver.hit_button(g,"宝库/3")
		await driver.draw(g)
		check(g.panel=="宝库" and h.vault.hero==n and h.vault.tab==3,"selected holder")
		driver.hit_button(g,"赏赐/"+str(manual.id))
		await driver.draw(g)
		check(u.loadout[3].id==manual.id,"military book")
		driver.hit_button(g,"赏赐/"+str(first.id))
		await driver.draw(g)
		check(u.loadout[3].id==first.id and manual in s.state.vaults.cao and not first in s.state.vaults.cao,"same slot replacement")
		driver.hit_button(g,"返回成长")
		await driver.draw(g)
		check(g.panel=="成长" and g.hero==n,"back to holder")
		m.flow(s)
		check(m.net[1]>before[1] and m.net[0]==before[0],"top bar refresh")
		check(s.economy.raw_ledger(s,c).book.id==first.id and not s.economy.raw_ledger(s,second).book,"home only")
		# Transfer both officers and appoint them at each other's town.
		c.pool.erase(n)
		c.pool.append(other)
		second.pool.erase(other)
		second.pool.append(n)
		c.gov=other
		second.gov=n
		check(not s.economy.raw_ledger(s,c).book and s.economy.raw_ledger(s,second).book.id==first.id,"moves with holder")
		second.gov=""
		check(not s.economy.raw_ledger(s,second).book and u.loadout[3]==first and first.left==3,"retains on leaving office")
		check("未生效" in h.vault.worn_detail(first,n,s.armory.governors(s,s.player)),"inactive hint")
		driver.hit_button(g,"宝库/3")
		await driver.draw(g)
		driver.hit_button(g,"卸下/3")
		await driver.draw(g)
		check(first in s.state.vaults.cao and not u.loadout.has(3),"remove while off duty")
		driver.hit_button(g,"赏赐/"+str(first.id))
		await driver.draw(g)
		check(u.loadout[3]==first and not s.economy.raw_ledger(s,second).book,"ordinary officer can equip")
		driver.hit_button(g,"卸下/3")
		await driver.draw(g)
		driver.hit_button(g,"关闭")
		await driver.draw(g)
		c.pool.erase(other)
		c.pool.append(n)
		second.pool.erase(n)
		second.pool.append(other)
		c.gov=n
		second.gov=other
		m.flow(s)
		check(m.net==before and g.panel=="成长","reset")
	print("Officer book UI checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
