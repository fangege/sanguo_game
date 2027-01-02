extends SceneTree
# godot --headless --main-pack <exe> -s <absolute script path>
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

func hover(x,y,part):
	g.mouse=Vector2(x,y)
	await draw()
	check(part in h.hint,[part,h.hint,g.panel])
	g.mouse=Vector2.ZERO

func station(a,c):
	a.p=c.p
	a.station=c.p
	a.pos=s.point(c.p)
	check(s.stationed(a),"posted")

func run():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	h=g.hud
	s=g.sim
	ui=load("res://game/menu_test.gd").new()
	var order=h.ranks
	for era in ["legacy","190","196","228"]:
		g.fog_choice=era in ["196","228"]
		g.begin("wei" if era in ["legacy","228"] else "cao",era)
		ui.key(g,KEY_B)
		await draw()
		check(g.panel=="全国城池" and order.faction==s.player,"B own cities")
		var mine=order.rows(h,false)
		check(mine and mine.all(func(r):return r.side==s.player),"own")
		await click("细作/")
		var data=order.rows(h,false)
		check(data.size()==s.cities.values().filter(func(c):return s.sight.seen(c.p)).size(),"visibility")
		for r in data:
			var c=s.cities[r.p]
			var l=s.economy.ledger(s,c)
			check(r.stored==c.grain and r.grain_limit==l.capacity and r.harvest==l.food and r.net==l.gold and r.grain_limit>0,["ledger",era,c.title])
		var first=s.cities[data[0].p]
		var second=s.cities[data[1].p]
		first.grain=0
		second.grain=data[1].grain_limit
		await click("榜序/grain_fill")
		data=order.rows(h,false)
		check(not order.desc and data[0].grain_fill==0 and data[0].grain_low,"empty")
		await hover(790,253,"城仓 0 /")
		for i in range(1,data.size()):check(data[i-1].grain_fill<=data[i].grain_fill,"ratio")
		if data.size()>8:
			await click("下一页")
			check(g.page==1,"page 2")
		await click("榜序/grain_fill")
		data=order.rows(h,false)
		check(g.page==0 and order.desc and data[0].grain_fill>=1,"full")
		await click("查城/"+str(data[0].p))
		check(g.panel=="城池" and g.city_id==data[0].p,"open")
		g.panel=""
		var a=s.my_units()[0]
		var home=s.cities[mine[0].p]
		station(a,home)
		a.grain=s.grain_base(a)
		if era=="legacy":a.grain+=100
		ui.key(g,KEY_Z)
		await draw()
		check(g.panel=="部队列表","Z")
		await hover(863,250,"不限制" if era=="legacy" else str(a.grain))
		g.open_city(home.p)
		await hover(975,245,"不限制" if era=="legacy" else str(a.grain))
		check(h.buttons.any(func(b):return b[1]=="调配/"+str(a.id) and b[0].position.x>1029),"posted actions")
		g.panel=""
		g.action("部队列表")
		a.station=-1
		a.grain=0
		a.empty_days=2
		await hover(863,250,"断粮 2/3")
		check(s.supply_alarm(a),"alarm")
		a.men=0
		a.empty_days=0
		await hover(863,250,"免军粮")
		check(s.grain_base(a)==0,"no soldiers")
		g.panel=""
	g.fog_choice=false
	g.begin("cao","190")
	var attacker=s.armies.values()[0]
	var city=s.cities[s.by_id.nz]
	attacker.p=s.links[city.p].filter(func(q):return s.war.land_edge(s,q,city.p) and q not in s.cities and q not in s.river.docks and s.point(q).x<s.point(city.p).x)[0]
	attacker.pos=s.point(attacker.p)
	city.guard=mini(city.guard,attacker.men)
	attacker.grain=9000
	city.grain=1234
	var defender=attacker.duplicate(true)
	defender.side=city.side
	defender.id=98765
	station(defender,city)
	defender.grain=333
	s.armies[defender.id]=defender
	s.war.start(s,attacker,city)
	g.action("全国城池")
	order.faction=""
	var rows=order.rows(h,false)
	var index=rows.find_custom(func(r):return r.p==city.p)
	var siege=rows[index]
	check(siege.besieged and siege.stored==1234 and siege.defense_stock>=1567,"siege reserve")
	g.page=int(index/order.PAGE)
	await hover(790,250+(index%order.PAGE)*48,"含驻队携粮")
	g.panel=""
	g.begin("wei","228")
	for style in [["hero","follow"],["jade","follow"],["classic","follow"],["classic","hero"],["hero","classic"]]:
		g.styles.apply(style[0],false)
		h.menu.art.select(h,style[1])
		if style[1]=="classic":h.menu.art.icons=null
		for mobile in [false,true]:
			g.mobile.enabled=mobile
			g.action("郡府")
			await click("榜序/grain_fill")
			check(order.field=="grain_fill" and not order.desc,"theme sort")
			g.panel=""
			g.action("部队列表")
			g.selected=[]
			await draw()
			if not mobile:
				ui.click(g,Vector2(70,600),MOUSE_BUTTON_RIGHT)
				check(g.panel=="部队列表" and not g.selected,"no map leakage")
			var id=s.my_units()[0].id
			await click("队/"+str(id))
			check(id in g.selected and not g.panel,"locate")
	print("GRAIN53713 checks=",checks," failures=",failures)
	quit(1 if failures else 0)
