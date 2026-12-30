extends SceneTree
var checks=0
var failures=0
var g
var s
var panel
var controls
func _initialize():go.call_deferred()
func check(ok,why):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",why)
func draw():
	g.hud.queue_redraw()
	await process_frame
	await process_frame
func button(key):
	for b in g.hud.buttons:
		if b[1]==key:return b[0]
	return Rect2()
func click(key):
	await draw()
	var r=button(key)
	check(r.has_area(),[g.panel,key])
	if not r.has_area():return
	var pos=r.get_center()
	if g.mobile.enabled:
		if g.mobile.detail:pos=pos*g.mobile.scale+g.mobile.offset
		g.mobile.tap(g,pos,false)
	else:controls.click(g,pos)
func give(kind,q):
	var item=s.armory.create(s.state,kind,q)
	s.state.vaults[s.player].append(item)
	return item
func count_id(id):
	var n=0
	for item in s.state.vaults[s.player]:
		n+=int(item.id==id)
	for hero in s.heroes.values():
		for item in hero.loadout.values():n+=int(item.id==id)
	return n
func check_layout():
	await draw()
	var rects=[]
	for b in g.hud.buttons:
		check(Rect2(142,108,1156,590).encloses(b[0]),["window",b[1]])
		for r in rects:check(not r.intersects(b[0]),["hit overlap",r,b])
		rects.append(b[0])
func scenario(side,year):
	g.begin(side,year)
	await draw()
	await click("栏目/内政")
	await click("执行/人物")
	check(g.panel=="人物" and g.hero==s.armies[0].names[0],"menu opens selected leader")
	var hero=g.hero
	var u=s.heroes[hero]
	var initial=u.war
	var gear=u.loadout.get(0)
	var original=s.armory.effects(gear).get("war",0) if gear else 0
	for i in 6:give("枪",1)
	var blade=give("刀",2)
	await click("人物部位/0")
	check(panel.stock(s).size()>=7 and panel.stock(s)[0].q>=2,"by slot and quality")
	await click("人物翻页/1")
	check(panel.page==1,"page next")
	await click("人物翻页/0")
	await click("人物比较/"+str(blade.id))
	check(panel.selected==blade.id and u.war==initial and count_id(blade.id)==1,"pure preview")
	await check_layout()
	await click("人物换装/"+str(blade.id))
	check(g.panel=="人物" and u.loadout.get(0)==blade and u.war==initial-original+6,"weapon bonus")
	if gear:check(gear in s.state.vaults[side] and count_id(gear.id)==1,"original back once")
	g.action("人物换装/"+str(blade.id))
	check(count_id(blade.id)==1,"no replay")
	var shield=give("铁甲",2)
	var mount=give("马",2)
	var book=give("兵书",2)
	var arts=[blade,shield,mount,book]
	for k in [1,2,3]:
		await click("人物部位/"+str(k))
		g.action("人物比较/"+str(blade.id))
		check(panel.selected==-1,"reject wrong slot")
		await click("人物比较/"+str(arts[k].id))
		await click("人物换装/"+str(arts[k].id))
		check(u.loadout.get(k)==arts[k] and count_id(arts[k].id)==1,"equip "+str(k))
	check(u.loadout.size()==4,"four slots")
	var oldwit=u.wit
	var civic=give("农书",2)
	await click("人物比较/"+str(civic.id))
	check(panel.diff(book,civic).has(["产粮+15%",true]),"civic preview")
	await click("人物换装/"+str(civic.id))
	check(u.wit==oldwit-6 and s.armory.civic_book(u)==civic,"replacing military book")
	await click("人物卸下/"+str(civic.id))
	check(not u.loadout.has(3) and civic in s.state.vaults[side],"unequip")
	await click("人物比较/"+str(book.id))
	await click("下个人物")
	check(g.hero!=hero and panel.selected==-1,"selection cleared")
	g.action("人物换装/"+str(book.id))
	check(book in s.state.vaults[side],"stale action blocked")
	controls.key(g,KEY_LEFT)
	check(g.hero==hero,"left arrow")
	await click("成长详情")
	check(g.panel=="成长" and g.hero==hero,"growth")
	controls.key(g,KEY_ESCAPE)
	check(g.panel=="人物","return to person")
	await click("武将录")
	await draw()
	check(g.panel=="武将" and g.hero==hero,"book keeps selection")
	await click("人物")
	check(g.panel=="人物" and g.hero==hero,"book entry")
	await click("关闭")
	check(g.panel=="武将","close to book")
	await click("关闭")
	controls.key(g,KEY_O)
	check(g.panel=="人物","map key")
	controls.key(g,KEY_ESCAPE)
	check(g.panel=="","exit to map")
	g.action("宝库")
	await click("人物")
	check(g.panel=="人物" and g.hero==g.hud.vault.hero,"vault entry")
	await click("人物返回")
	check(g.panel=="宝库","return vault")
	g.action("关闭")
	var save="user://person-"+year+".dat"
	check(s.save_game(save) and s.load_game(save),"save "+year)
	check(s.heroes[hero].loadout[0].id==blade.id and count_id(blade.id)==1 and count_id(civic.id)==1,"persistent inventory")
	print("PASS ",year," ",hero," ",initial," -> ",s.heroes[hero].war)
func locks():
	g.begin("shu","228")
	controls.key(g,KEY_O)
	var item=give("刀",2)
	panel.selected=item.id
	var target=g.hero
	var foreign=s.armory.roster(s,"wei")[0]
	g.hero=foreign
	g.action("人物换装/"+str(item.id))
	check(item in s.state.vaults.shu,"enemy")
	g.hero=target
	for lock in ["pending","event","turns"]:
		if lock=="pending":s.encounter.pending={test=true}
		if lock=="event":s.event={kind="战报"}
		if lock=="turns":g.turns.active=true
		check(not panel.can_edit(g),lock)
		panel.handle(g,"人物换装/"+str(item.id))
		check(item in s.state.vaults.shu,"blocked "+lock)
		s.encounter.pending={}
		s.event={}
		g.turns.active=false
	g.panel=""
	g.mobile.enabled=true
	g.mobile.drawer="菜单"
	await click("人物")
	await click("人物部位/0")
	await click("人物比较/"+str(item.id))
	await click("人物换装/"+str(item.id))
	check(s.heroes[g.hero].loadout.get(0)==item,"touch equip")
	await click("关闭")
	check(g.panel=="","touch close")
	g.mobile.enabled=false
func legacy():
	g.begin("shu")
	g.action("画像/关羽")
	await draw()
	controls.click(g,Vector2(270,580))
	check(g.panel=="成长","original growth shortcut")
	var item=give("刀",1)
	await draw()
	controls.click(g,Vector2(1100,270))
	check(g.panel=="宝库" and g.hud.vault.hero=="关羽","growth to vault")
	await draw()
	controls.click(g,Vector2(1190,270))
	check(s.heroes["关羽"].loadout.get(0)==item,"original equipment route")
	g.action("关闭")
	g.action("返回武将")
	await draw()
	var r=button("选像/关羽")
	check(r.has_area(),"active row")
	var ev=InputEventMouseButton.new()
	ev.position=r.get_center()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=true
	ev.double_click=true
	g._input(ev)
	ev.pressed=false
	g._input(ev)
	check(g.panel=="人物" and g.hero=="关羽","double click")
	await click("人物部位/0")
	await click("人物卸下/"+str(item.id))
	check(not s.heroes["关羽"].loadout.has(0) and count_id(item.id)==1,"legacy unequip")
	await click("人物比较/"+str(item.id))
	await click("人物换装/"+str(item.id))
	await draw()
	check(not button("人物换装/-1").has_area() and panel.stock(s).is_empty(),"empty vault has no swap")
	var soldier=s.heroes["关羽"]
	soldier.status="被俘"
	await draw()
	check(not button("人物卸下/"+str(item.id)).has_area(),"no unequip if captured")
	g.action("人物卸下/"+str(item.id))
	check(soldier.loadout.get(0)==item,"captured remains read-only")
	soldier.status="在役"
	for key in s.armory.KIND:
		for quality in 3:
			var i={key=key,q=quality}
			for other in s.armory.RELICS:
				var j={key=other,q=3}
				if s.armory.slot(i)!=s.armory.slot(j):continue
				var lines=panel.diff(j,i)
				check(lines.size()<=4 and lines.all(func(line):return g.hud.font.get_string_size(line[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<154),"delta fit "+key+" "+other)
				check(g.hud.font.get_string_size(s.armory.detail(j),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<340,"label fit "+other)

func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	controls=load("res://game/controls_test.gd").new()
	s=g.sim
	panel=g.hud.person
	await scenario("cao","190")
	await scenario("shao","196")
	await scenario("wei","228")
	await locks()
	await legacy()
	print("PERSON checks=",checks," failed=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
