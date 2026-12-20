extends SceneTree

func _initialize():
	call_deferred("run")

func play(g,repeat_days):
	var s=g.sim
	g.panel=""
	var saved_day=s.state.day
	g.turns.start(g,repeat_days)
	for step in 1000:
		if not g.turns.active or s.event:break
		g.turns.advance(g,.2)
		if s.state.day!=saved_day:
			saved_day=s.state.day
			var file=g.archives.path_for(s,g.archives.AUTO)
			assert(s.read_campaign(file).day==saved_day)
	assert(not s.event and not g.turns.active)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var s=g.sim
	var ar=g.archives
	s.save_path="user://autosave549-"+str(Time.get_ticks_usec())+".test"
	var auto=ar.path_for(s,ar.AUTO)
	var manual=ar.path_for(s,5)
	for year in ["190","196","228"]:
		g.begin("wei" if year=="228" else "cao",year)
		var c=s.cities[s.home()]
		var e=s.economy
		assert(e.city_focus(s,c)=="均衡")
		g.open_city(c.p)
		g.hud.queue_redraw()
		await process_frame
		await process_frame
		assert(g.hud.buttons.any(func(row):return row[1]=="切换均衡"))
		var sample=c.duplicate(true)
		sample.pop=int(e.limits(c).pop*.6)
		sample.mix=s.corps.ZERO.duplicate()
		sample.guard=0
		var ledger=e.raw_ledger(s,sample)
		var normal=e.outlook(s,sample,ledger)
		sample.focus="征兵"
		var levy=e.outlook(s,sample,ledger)
		sample.focus="发展"
		var grow=e.outlook(s,sample,ledger)
		assert(normal.men>0 and normal.growth>0 and normal.rate*2==levy.rate and normal.growth*2==grow.growth)
		assert(not grow.men and not levy.growth)
		for mode in ["征兵","发展","均衡"]:
			g.action("切换"+mode)
			assert(e.city_focus(s,c)==mode)
	assert(not FileAccess.file_exists(auto))
	s.economy.rules.ai.active=false
	for a in s.my_units():a.camp=true
	assert(g.save_campaign(s.save_path) and g.save_campaign(manual))
	var sums=[FileAccess.get_md5(s.save_path),FileAccess.get_md5(manual)]
	play(g,false)
	assert(s.state.day==1 and s.read_campaign(auto).day==1)
	assert(s.read_campaign(auto).cities[s.home()].focus=="均衡")
	var first=FileAccess.get_md5(auto)
	s.event={kind="提示"}
	ar.autosave(g)
	s.event={}
	assert(FileAccess.get_md5(auto)==first)
	g.panel=""
	ar.open(g)
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	assert(g.hud.buttons.any(func(row):return row[1]=="读档/6"))
	assert(not g.hud.buttons.any(func(row):return row[1]=="写档/6"))
	g.action("写档/6")
	assert(not ar.pending and FileAccess.get_md5(auto)==first)
	g.action("关闭")
	s.cities[s.home()].focus="征兵"
	play(g,true)
	var day=s.state.day
	assert(day==6 and s.read_campaign(auto).day==day)
	assert(sums==[FileAccess.get_md5(s.save_path),FileAccess.get_md5(manual)])
	g.panel=""
	ar.open(g)
	g.action("读档/6")
	assert(ar.pending)
	g.action("档案确认")
	assert(not g.panel and s.cities[s.home()].focus=="征兵")
	g.begin("cao","190")
	g.panel="选国"
	ar.open(g)
	g.action("读档/6")
	assert(s.player=="wei" and s.state.day==day and not g.panel)
	var last=FileAccess.get_md5(auto)
	var prev=s.save_path
	s.save_path="user://missing549/subfolder/save"
	ar.autosave(g)
	assert(s.note.contains("自动存档失败") and FileAccess.get_md5(auto)==last)
	s.save_path=prev
	var bad=FileAccess.open(auto,FileAccess.WRITE)
	bad.store_8(42)
	bad.close()
	ar.open(g)
	assert(not ar.slots[ar.AUTO].valid and ar.slots[0].valid and ar.slots[5].valid)
	g.action("读档/6")
	assert(not ar.pending and s.state.day==day)
	g.action("关闭")
	ar.autosave(g)
	assert(s.read_campaign(auto).day==day)
	for path in [s.save_path,manual,auto]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS autosave549 day ",day)
	quit()
