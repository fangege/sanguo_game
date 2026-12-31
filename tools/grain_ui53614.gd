extends SceneTree
var failures=0
var checks=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func _initialize():run.call_deferred()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	var ui=load("res://game/menu_test.gd").new()
	var s=g.sim
	var args=OS.get_cmdline_user_args()
	g.begin("ma","190")
	if args:
		check(s.load_game(args[0]),"load")
		g.selected=[]
	var c=s.cities[s.by_id.cd] if s.cities[s.by_id.cd].side==s.player else s.cities[s.home()]
	g.open_city(c.p)
	var h=g.hud
	var sheet=s.economy.grain_statement(s.economy.ledger(s,c))
	for style in [["hero","follow"],["classic","follow"],["jade","follow"],["hero","classic"],["classic","hero"]]:
		g.styles.apply(style[0],false)
		h.menu.art.select(h,style[1])
		if style[1]=="classic":h.menu.art.icons=null
		for phone in [false,true]:
			g.mobile.enabled=phone
			g.mobile.expanded=false
			if phone:
				await ui.draw(g)
				check(g.panel=="城池" and h.buttons.any(func(b):return b[1]=="@详情"),"compact")
				check(not h.buttons.any(func(b):return b[0].intersects(Rect2(136,310,1167,84))),"mobile bounds")
				g.mobile.tap(g,Vector2(310,550),false)
				check(g.mobile.expanded,"expand")
			for tab in [true,false]:
				g.team_tab=tab
				await ui.draw(g)
				check(g.panel=="城池" and h.buttons.any(func(b):return b[1]=="物资运输"),"city buttons")
				check(not h.buttons.any(func(b):return b[0].intersects(Rect2(398,465,861,46))),"desktop bounds")
			for i in 9:
				var label=sheet.labels[i]
				var value="%+d"%sheet.values[i]
				var limit=126 if phone else 93
				check(h.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22 if phone else 14).x<limit,"label "+label)
				check(h.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,25 if phone else 16).x<limit,"value "+value)
	g.mobile.enabled=false
	g.mobile.expanded=false
	g.begin("wei","228")
	c=s.cities[s.home()]
	for town in s.cities.values():
		if town==c or town.side!=s.player:continue
		while town.pool.size()>1 and c.pool.size()<7:
			var n=town.pool.pop_back()
			town.leaders.erase(n)
			if town.gov==n:town.gov=""
			c.pool.append(n)
	g.open_city(c.p)
	g.team_tab=false
	await ui.draw(g)
	var rows=h.buttons.filter(func(b):return b[1].begins_with("将/"))
	print("OFFICERS ",c.pool.size()," displayed ",rows.size())
	check(rows.size()==6,"six officers")
	if rows:
		ui.click(g,rows.back()[0].get_center())
		check(g.chosen==rows.back()[1].trim_prefix("将/"),"last officer")
	await ui.draw(g)
	ui.click(g,Vector2(454,489))
	check(g.panel=="城池","ledger blocks map")
	ui.key(g,KEY_ESCAPE)
	await ui.check(g)
	print("LEDGER UI ",checks," checks ",failures," errors")
	g.queue_free()
	await process_frame
	quit(int(failures>0))
