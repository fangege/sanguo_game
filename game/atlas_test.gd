extends "res://game/controls_test.gd"

func check(g):
	g.begin("shu")
	var s=g.sim
	var h=g.hud
	var old_path=s.save_path
	s.save_path="user://atlas14.test"
	for i in g.archives.COUNT:
		var file=g.archives.path_for(s,i)
		if FileAccess.file_exists(file):DirAccess.remove_absolute(file)
	await draw(g)
	click(g,Vector2(120,27))
	await draw(g)
	click(g,Vector2(645,150))
	await draw(g)
	assert(g.panel=="势力地图" and h.domains.size()==77)
	var stats=h.ranks.totals(s)
	var count=0
	var total=0
	var expected=0
	var pop=0
	var officers=0
	for c in s.cities.values():
		expected+=c.guard
		pop+=c.pop
		officers+=c.pool.size()
	for a in s.armies.values():
		expected+=a.men
		officers+=a.names.size()
	for ford in s.state.fords.values():expected+=ford.men
	for side in stats:
		var row=stats[side]
		count+=row.sites
		total+=row.troops
		pop-=row.pop
		officers-=row.officers.size()
		assert(row.sites==s.total(side))
	assert(count==77 and total==expected and pop==0 and officers==0)
	var capital=s.cities[s.home()]
	var old=stats.shu
	capital.side="wu"
	var changed=h.ranks.totals(s)
	assert(changed.shu.pop==old.pop-capital.pop and changed.shu.troops==old.troops-capital.guard)
	capital.side="shu"
	click(g,Vector2(1002,245))
	await draw(g)
	assert(g.panel=="全国城池" and h.ranks.faction=="wei")
	click(g,Vector2(648,149))
	g.mouse=Vector2(180,216)+h.chart(s.point(capital.p))*.5
	await draw(g)
	click(g,g.mouse)
	assert(g.panel=="城池" and g.city_id==capital.p)
	key(g,KEY_ESCAPE)
	print("PASS atlas 77 domains, totals, conquest, filters and drilldown")
	key(g,KEY_F5)
	s.daily()
	assert(s.read_campaign(s.save_path).day==0)
	await draw(g)
	click(g,Vector2(1331,26))
	await draw(g)
	assert(g.panel=="战役档案" and g.archives.slots[0].valid and not g.archives.slots[1].valid)
	for i in range(1,6):
		s.state.day=i*10
		s.recruits.refresh(s)
		click(g,Vector2(991,286+62*i))
		await draw(g)
		assert(g.archives.slots[i].valid)
	click(g,Vector2(992,348))
	await draw(g)
	assert(g.archives.pending=="写档/1")
	key(g,KEY_ESCAPE)
	assert(s.read_campaign(g.archives.path_for(s,1)).day==10)
	await draw(g)
	click(g,Vector2(992,348))
	await draw(g)
	click(g,Vector2(829,506))
	assert(s.read_campaign(g.archives.path_for(s,1)).day==50)
	g.begin("wei")
	g.action("档案")
	g.action("读档/2")
	g.action("取消操作")
	assert(s.player=="wei" and not g.archives.pending)
	g.action("读档/2")
	g.action("档案确认")
	assert(s.player=="shu" and s.state.day==20 and not g.panel)
	g.action("重新出征")
	await draw(g)
	click(g,Vector2(263,699))
	await draw(g)
	assert(g.panel=="战役档案" and g.archives.origin=="选国")
	g.action("写档/3")
	assert(s.read_campaign(g.archives.path_for(s,3)).day==30)
	click(g,Vector2(1150,286))
	assert(s.player=="shu" and s.state.day==0 and not g.panel)
	var bad=FileAccess.open(g.archives.path_for(s,5),FileAccess.WRITE)
	bad.store_8(42)
	bad.close()
	g.action("档案")
	assert(not g.archives.slots[5].valid and not s.load_game(g.archives.path_for(s,5)))
	for i in g.archives.COUNT:DirAccess.remove_absolute(g.archives.path_for(s,i))
	s.save_path=old_path
	g.begin("wei")
	print("PASS archives quick and five slots, overwrite, cross-faction load, menu and invalid file")
