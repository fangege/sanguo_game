extends SceneTree
# Run against the exported pack with -s /absolute/path/to/lords5142.gd.
var failures=0
var checks=0
func _initialize():call_deferred("run")
func check(ok,title):
	checks+=1
	if not ok:
		failures+=1
		push_error(title)
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.styles.tests=true
	var ui=load("res://game/controls_test.gd").new()
	var h=g.hud
	var s=g.sim
	var l=h.lords
	var before=s.player
	var owners=s.eras.owners.duplicate(true)
	for i in 3:
		await ui.draw(g)
		ui.key(g,KEY_1+i)
		await ui.draw(g)
		var year=s.eras.YEARS[i]
		check(year==g.era_pick and l.faces!=null and l.court!=null,"选择势力素材")
		var starts=s.eras.campaigns[year].starts
		var total=0
		for j in starts.size():
			var side=starts.keys()[j]
			ui.hit_button(g,"诸侯/"+str(j))
			await ui.draw(g)
			check(l.selected==j and g.panel=="选国" and s.player==before,"仅预览 "+side)
			var preview=l.projection(h,year,side)
			check(preview.nodes.has(s.by_id[starts[side].capital]),"治所 "+side)
			check(preview.nodes.size()==owners[year].values().count(side),"据点 "+side)
			check(preview.mesh.get_surface_count()>0,"版图 "+side)
			total+=preview.nodes.size()
		check(total==owners[year].size() and owners==s.eras.owners,"剧本归属不变")
		ui.key(g,KEY_RIGHT)
		check(l.selected==0,"跨行循环")
		ui.key(g,KEY_DOWN)
		check(l.selected==(2 if i==2 else 3),"方向键")
		ui.key(g,KEY_UP)
		ui.key(g,KEY_ESCAPE)
		check(g.era_pick=="","返回")
	check(l.maps.size()==29,"全部势力")
	g.choose_opening(2)
	var art=l.court
	var faces=l.faces
	l.court=null
	l.faces=null
	await ui.draw(g)
	ui.hit_button(g,"诸侯/2")
	check(l.selected==2,"缺图可选")
	l.court=art
	l.faces=faces
	await ui.draw(g)
	var fog=g.fog_choice
	var diff=g.difficulty
	var romance=g.romance_choice
	for action in ["难度","战争迷雾","演绎程度"]:
		ui.hit_button(g,action)
	check(g.fog_choice!=fog and g.difficulty!=diff and g.romance_choice!=romance,"底部选项")
	for i in 3:
		ui.hit_button(g,"策略")
		await ui.draw(g)
	check(g.ai_mode==3,"自定义")
	ui.hit_button(g,"策略/wu")
	check(g.ai_choices.get("wu","v1")!="v1","独立策略")
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=h.buttons.filter(func(b):return b[1]=="诸侯/4")[0][0].get_center()
	ev.pressed=true
	ev.double_click=true
	g._input(ev)
	check(g.panel=="" and s.player=="nan","双击非当前卡开局")
	print("lord checks=",checks," failures=",failures," previews=",l.maps.size())
	quit(1 if failures else 0)
