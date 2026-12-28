extends SceneTree
# Run with an isolated user data directory. Uses a unique test basename.
var checks=0
var failures=0
var s
var g
var a
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		failures+=1

func days():
	a.refresh(s)
	var out=[]
	for i in a.auto_ids:
		if a.slots[i].valid:out.append(s.read_campaign(a.path_for(s,i)).day)
	return out

func digest(first,last):
	var out=[]
	for i in range(first,last):
		var path=a.path_for(s,i)
		out.append(FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "")
	return out

func has_button(k):
	return g.hud.buttons.any(func(row):return row[1]==k)

func _initialize():go.call_deferred()
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("ma","196")
	s=g.sim
	a=g.archives
	var ui=load("res://game/controls_test.gd").new()
	var folder="user://rotation-"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(folder)
	s.save_path=folder+"/campaign30.save"
	check(not days() and a.export_zip(s)=="","empty")
	for i in a.AUTO:check(g.save_campaign(a.path_for(s,i)),"manual seed")
	var manual=digest(0,a.AUTO)
	var old=s.save_path+".auto"
	if FileAccess.file_exists("user://fixture.save.auto"):
		check(DirAccess.copy_absolute("user://fixture.save.auto",old)==OK,"fixture")
	else:
		s.daily()
		check(g.save_campaign(old),"unnumbered fixture")
	check(days()==[1],"legacy read")
	g.panel="选国"
	g.action("档案")
	g.action("读档/6")
	check(s.state.day==1 and not g.panel and s.player=="ma","menu restore")
	var expected=[1]
	var micros=0
	for d in range(2,13):
		s.state.day=d
		s.recruits.refresh(s)
		var before=digest(a.AUTO,a.COUNT)
		var start=Time.get_ticks_usec()
		a.autosave(g)
		micros+=Time.get_ticks_usec()-start
		var after=digest(a.AUTO,a.COUNT)
		var changed=0
		for i in 5:changed+=int(after[i]!=before[i])
		check(changed==1,"one replacement")
		expected.push_front(d)
		if expected.size()>5:expected.pop_back()
		check(days()==expected,"five latest day "+str(d))
		a.autosave(g)
		check(after==digest(a.AUTO,a.COUNT),"duplicate")
	print("DAYS ",days()," mean save microseconds ",int(micros/11))
	check(manual==digest(0,a.AUTO),"manual unchanged")
	g.archives=load("res://game/archives.gd").new()
	a=g.archives
	check(days()==[12,11,10,9,8],"new manager reads disk order")
	g.action("档案")
	await ui.draw(g)
	check(has_button("自动历史") and has_button("读档/"+str(a.auto_ids[0])),"latest and history")
	g.action("自动历史")
	await ui.draw(g)
	check(a.history and has_button("导出存档包") and a.rows().size()==5,"history and export")
	for i in a.auto_ids:
		check(has_button("读档/"+str(i)) and not has_button("写档/"+str(i)),"read only UI")
		g.action("写档/"+str(i))
		check(not a.pending,"protected")
	g.action("导出存档包")
	check(a.notice.begins_with("已导出"),"export button "+a.notice)
	var file=a.export_zip(s)
	var zip=ZIPReader.new()
	if not check_zip(zip,file,5):failures+=1
	else:
		var j=0
		for i in a.auto_ids:
			j+=1
			var path=a.path_for(s,i)
			check(zip.read_file("%02d_%s"%[j,path.get_file()])==FileAccess.get_file_as_bytes(path),"identical export")
		zip.close()
	g.mobile.enabled=true
	await ui.draw(g)
	check(has_button("读档/"+str(a.auto_ids[-1])) and has_button("导出存档包"),"landscape")
	g.action("关闭")
	await ui.draw(g)
	check(not a.history and has_button("自动历史") and has_button("写档/5"),"mobile manual")
	g.mobile.enabled=false
	g.action("自动历史")
	var choice="读档/"+str(a.auto_ids[3])
	g.action(choice)
	check(a.pending==choice,"confirm")
	g.action("取消操作")
	check(a.history and not a.pending and s.state.day==12,"cancel")
	g.action(choice)
	g.action("档案确认")
	check(s.state.day==9 and not g.panel,"older restored")
	s.state.day+=1
	s.recruits.refresh(s)
	a.autosave(g)
	check(days()==[10,12,11,10,9],"replay sorted by save order")
	var all=digest(0,a.COUNT)
	g.begin("wei","228")
	s.state.day=2
	s.recruits.refresh(s)
	s.event={kind="测试"}
	a.autosave(g)
	s.event={}
	g.demo=1
	a.autosave(g)
	g.demo=-1
	g.rts=RefCounted.new()
	a.autosave(g)
	g.rts=null
	s.state.ends="结束"
	a.autosave(g)
	s.state.ends=""
	check(all==digest(0,a.COUNT),"no event demo battle or final save")
	var blocked=a.path_for(s,a.auto_ids[-1])+".tmp"
	DirAccess.make_dir_absolute(blocked)
	g.turns.until_day=99
	a.autosave(g)
	check(not a.auto_error.is_empty() and g.turns.until_day==2 and all==digest(0,a.COUNT),"failed temporary write preserves all")
	DirAccess.remove_absolute(blocked)
	a.autosave(g)
	check(a.auto_error.is_empty() and days()==[2,10,12,11,10],"retry other campaign")
	var bad=FileAccess.open(a.path_for(s,a.auto_ids[2]),FileAccess.WRITE)
	bad.store_8(42)
	bad.close()
	check(days()==[2,10,11,10],"skip corrupt")
	if check_zip(zip,a.export_zip(s),4):zip.close()
	else:failures+=1
	s.state.day+=1
	s.recruits.refresh(s)
	a.autosave(g)
	check(days()==[3,2,10,11,10],"invalid slot used before valid")
	check(manual==digest(0,a.AUTO),"all six manual and quick intact")
	g.begin("ma","196")
	s.save_path=folder+"/continuous.save"
	s.economy.rules.ai.active=false
	g.turns.fast=true
	var starts=0
	for frame in 1000:
		if not g.turns.active:
			if s.state.day>=6 or s.event or s.state.ends:break
			g.panel=""
			g.turns.start(g,s.state.day==0)
			if g.turns.active:starts+=1
		g.turns.advance(g,.2)
	print("Settlements ",s.state.day," starts ",starts," history ",days())
	check(s.state.day==6 and not g.turns.active,"settled six turns")
	check(days()==[6,5,4,3,2],"actual turn history")
	# Remove pending armies and shortages to allow uninterrupted fast-forward.
	g.begin("ma","196")
	s.save_path=folder+"/chain.save"
	s.armies.clear()
	for c in s.cities.values():c.grain=50000
	s.economy.rules.ai.active=false
	g.turns.fast=true
	starts=0
	for frame in 1000:
		if not g.turns.active:
			if s.state.day>=6 or s.event or s.state.ends:break
			g.panel=""
			g.turns.start(g,s.state.day==0)
			if g.turns.active:starts+=1
		g.turns.advance(g,.2)
	print("Settlements ",s.state.day," starts ",starts," history ",days())
	check(s.state.day==6 and not g.turns.active,"settled six turns")
	check(days()==[6,5,4,3,2],"actual turn history")
	check(starts==2,"five turns in one command then one more")
	print("AUTOSAVE checks=",checks," failed=",failures)
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)

func check_zip(z,file,count):
	if not file or z.open(file)!=OK:
		print("FAIL archive unreadable")
		return false
	check(z.get_files().size()==count+1 and z.file_exists("index.txt"),"zip count")
	return true
