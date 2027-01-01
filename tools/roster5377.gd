extends SceneTree
# godot --headless --main-pack <exe> -s <absolute script path> -- [optional read-only campaign]
var g
var h
var s
var ui
var checks=0
var failures=0
func _initialize():run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)

func draw():
	h.queue_redraw()
	await process_frame
	await process_frame

func click(key):
	await draw()
	var buttons=h.buttons.filter(func(b):return b[1]==key)
	check(buttons.size()==1,[key,g.panel,"click"])
	if not buttons:return
	var p=buttons[0][0].get_center()
	if g.mobile.enabled:
		if g.mobile.detail:p=p*g.mobile.scale+g.mobile.offset
		g.mobile.tap(g,p,false)
	else:ui.click(g,p)
	await draw()

func check_rows():
	var actual=h.ranks.own_rows(h)
	var all_names=[]
	for a in s.armies.values():
		if a.side==s.player:all_names.append_array(a.names)
	var team=all_names.size()
	for c in s.cities.values():
		if c.side==s.player:all_names.append_array(c.pool)
	check(actual.size()==all_names.size() and actual.all(func(r):return r.name in all_names),"all and only owned")
	var by_name={}
	for row in actual:
		var u=s.heroes[row.name]
		check(row.name not in by_name and row.war==u.war and row.wit==u.wit and row.energy==h.stamina(u) and row.hp==h.health(u),"identity and attributes")
		by_name[row.name]=1
	g.action("将籍/随军")
	check(h.ranks.own_rows(h).size()==team,"army count")
	g.action("将籍/驻将")
	check(h.ranks.own_rows(h).size()==all_names.size()-team,"seat count")
	g.action("将籍/全部")
	print("COUNT ",actual.size()," team ",team)

func run():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	h=g.hud
	s=g.sim
	ui=load("res://game/menu_test.gd").new()
	for era in ["legacy","190","196","228"]:
		g.fog_choice=era in ["190","228"]
		g.begin("dong" if era=="190" else "wei" if era=="legacy" else "shu" if era=="228" else s.eras.campaigns[era].starts.keys()[0],era)
		ui.key(g,KEY_TAB)
		await draw()
		check(g.panel=="己方武将" and h.ranks.field=="war" and h.ranks.desc,"Tab default")
		check_rows()
		ui.key(g,KEY_ESCAPE)
	g.fog_choice=false
	g.begin("wei","228")
	var saved=g.selected.duplicate()
	await click("栏目/内政")
	await click("执行/己方武将")
	check(g.panel=="己方武将" and not h.menu.opened,"domestic menu")
	var order=h.ranks
	for col in order.OWN:
		for i in 2:
			await click("榜序/"+col[1])
			check(order.field==col[1] and g.page==0,"sort reset")
			var rows=order.own_rows(h)
			for j in range(1,rows.size()):
				var a=rows[j-1][col[1]]
				var b=rows[j][col[1]]
				check((a>=b if order.desc else a<=b) and (a!=b or rows[j-1].name<rows[j].name),"sorted "+col[1])
	await click("榜序/wit")
	await click("下一页")
	var data=order.own_rows(h)
	check(data.size()>8 and g.page==1,"pagination")
	if data.size()>8:
		await click("查将/"+data[8].name)
		check(g.hero==data[8].name and g.panel=="人物","person")
		await click("上个人物")
		check(g.hero==data[7].name,"person follows order")
		ui.key(g,KEY_ESCAPE)
		check(g.panel=="己方武将" and g.page==0 and order.field=="wit" and order.desc,"back tracks selected")
	await click("全国武将")
	check(g.panel=="全国武将" and not order.faction and order.rows(h,true).size()>data.size(),"national")
	await click("己方武将")
	await click("武将")
	check(g.panel=="武将","old book")
	await click("关闭")
	g.selected=[]
	await click("己方武将")
	check(g.panel=="己方武将","grid")
	ui.click(g,Vector2(70,600),MOUSE_BUTTON_RIGHT)
	check(g.panel=="己方武将" and not g.selected,"no map leakage")
	await click("关闭")
	g.selected=saved
	for style in [["hero","follow"],["jade","follow"],["classic","follow"],["classic","hero"],["hero","classic"]]:
		g.styles.apply(style[0],false)
		h.menu.art.select(h,style[1])
		if style[1]=="classic":h.menu.art.icons=null
		for mobile in [false,true]:
			g.mobile.enabled=mobile
			if mobile:
				g.mobile.drawer="菜单"
				await click("己方武将")
			else:ui.key(g,KEY_TAB)
			await click("将籍/驻将")
			await click("榜序/wit")
			check(order.field=="wit" and order.desc and order.scope=="驻将","wit")
			await click("榜序/wit")
			check(not order.desc,"reverse")
			var roster=order.own_rows(h)
			if roster:
				await click("查将/"+roster[0].name)
				check(g.panel=="人物" and h.person.names.size()==roster.size(),"filtered detail")
				await click("人物返回")
				check(g.panel=="己方武将" and not order.desc and order.scope=="驻将","restore")
			await click("将籍/随军")
			check(order.scope=="随军" and g.page==0,"filter")
			for b in h.buttons:check(Rect2(0,0,1440,810).encloses(b[0]),"bounds")
			await click("关闭")
			check(g.panel=="" and g.selected==saved,"map selection")
	g.mobile.enabled=false
	var args=OS.get_cmdline_user_args()
	if args:
		var hash_before=FileAccess.get_sha256(args[0])
		var raw=FileAccess.open(args[0],FileAccess.READ).get_var(false)
		g.begin(raw.player,raw.era)
		check(s.load_game(args[0]),"old save")
		g.action("己方武将")
		await draw()
		check_rows()
		check(FileAccess.get_sha256(args[0])==hash_before,"read only")
		check(s.save_game("user://roster-check.sav") and s.load_game("user://roster-check.sav"),"reload")
		check_rows()
	print("ROSTER5377 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
