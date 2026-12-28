extends SceneTree
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("shu")
	var s=g.sim
	var a=s.armory
	var ui=load("res://game/controls_test.gd").new()
	assert(s.load_game("user://gear5282-old.dat"))
	var h=s.heroes["关羽"]
	var stock=s.state.vaults.shu
	assert(h.loadout.size()==4 and stock.size()==2 and s.state.vaults.wei.size()==1)
	var old=h.loadout.duplicate(true)
	for item in h.loadout.values()+stock+s.state.vaults.wei:
		assert(item.left==-1 and g.hud.vault.life(item)=="永久")
	var before=a.bonus(h)
	assert(before.war==2 and before.armor==15 and before.move==0 and before.wit==6)
	for i in 100:
		var event={win=i%2==0,left=["关羽"],right=["曹操"],p=s.home(),fates={"关羽":{status=["逃脱","负伤","投降"][i%3]}}}
		a.settle(s,event,"shu","wei")
		assert(event.gear_result.broken.is_empty() and h.loadout==old and a.bonus(h)==before)
	assert(s.save_game("user://gear5282-new.dat") and s.load_game("user://gear5282-new.dat"))
	h=s.heroes["关羽"]
	stock=s.state.vaults.shu
	assert(h.loadout==old and s.state.gear_serial==7 and a.bonus(h)==before)
	print("PASS M5.28.1 migration, 100 retained settlements, M5.28.2 reload")
	g.action("宝库")
	assert(g.hud.vault.tab==-1)
	g.action("库将/关羽")
	await ui.draw(g)
	ui.hit_button(g,"赏赐/5")
	assert(h.loadout[3].key=="农书" and stock.has(old[3]))
	await ui.draw(g)
	ui.hit_button(g,"卸下/3")
	assert(not h.loadout.has(3) and stock.size()==3)
	assert(a.swap(s,"关羽",3,old[3].id))
	g.action("关闭")
	assert(h.loadout==old)
	g.action("宝库/3")
	assert(g.hud.vault.tab==3)
	g.action("关闭")
	var serial=s.state.gear_serial
	var cap={win=false,p=s.home(),left=["关羽"],right=["曹操"],fates={"关羽":{status="被俘"}}}
	for i in 2:a.settle(s,cap,"shu","wei")
	assert(h.loadout.is_empty() and a.bonus(h).is_empty())
	for item in old.values():assert(s.state.vaults.wei.count(item)==1)
	assert(s.state.gear_serial==serial)
	var got=s.heroes["曹操"]
	got.loadout[0]=s.state.vaults.wei.pop_front()
	var help={win=true,p=s.home(),left=[],right=[],manual={aids=[{on=true,names=["曹操"],side=1,fates={"曹操":{status="阵亡"}}}]}}
	for i in 2:a.settle(s,help,"shu","wei")
	assert(got.loadout.is_empty() and help.gear_result.taken==["角弓"] and stock.filter(func(t):return t.id==7).size()==1)
	print("PASS UI replace and remove, main and relief loot, one transfer per item")
	for grade in 3:
		for key in a.KIND:
			var item=a.create(s.state,key,grade)
			assert(item.left==-1 and a.valid_item(item,{},{},item.id))
			for bad in [-2,0,[4,7,11][grade]]:
				item.left=bad
				assert(not a.valid_item(item,{},{},item.id))
	for key in a.RELICS:
		var item=a.create(s.state,key,3)
		var unique={}
		assert(item.left==-1 and a.valid_item(item,{},unique,item.id))
		assert(not a.valid_item(item,{},unique,item.id))
	for year in ["190","196","228"]:
		s.reset("wei" if year=="228" else "cao",year)
		for stockpile in s.state.vaults.values():
			for item in stockpile:assert(item.left==-1)
		for u in s.heroes.values():
			for item in u.loadout.values():assert(item.left==-1)
		assert(s.save_game("user://gear5282-era.dat") and s.load_game("user://gear5282-era.dat"))
	print("PASS all 33 standard combinations, 18 relic definitions, 3 eras")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
