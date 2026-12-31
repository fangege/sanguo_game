extends SceneTree
var g
var ui
var checks=0
var failed=0
func check(ok,msg):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",msg)

func press(key):
	await ui.draw(g)
	var matches=g.hud.buttons.filter(func(b):return b[1]==key)
	check(matches.size()==1,"button "+key+" mode "+g.panel)
	if not matches:return
	var pos=matches[0][0].get_center()
	if g.mobile.enabled:
		if g.mobile.detail:pos=pos*g.mobile.scale+g.mobile.offset
		g.mobile.tap(g,pos,false)
	else:ui.click(g,pos)

func _initialize():go.call_deferred()
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	ui=load("res://game/controls_test.gd").new()
	var s=g.sim
	for conf in [["classic","follow"],["hero","follow"],["jade","follow"],["classic","hero"],["hero","classic"]]:
		g.styles.apply(conf[0],false)
		g.hud.menu.art.select(g.hud,conf[1])
		for phone in [false,true]:
			g.begin("wei","228")
			g.mobile.enabled=phone
			var c=s.cities[s.home()]
			var a=s.armies[0]
			s.regent.stand(s,a,c)
			var limit=s.Works.storage(c)
			a.grain=47550
			c.grain=0
			if conf[1]=="classic":g.hud.menu.art.icons=null
			if phone:await press("@军令")
			await press("卸粮/0")
			check(g.panel=="驻城调配" and g.transfer.unloading,"open "+str(conf)+" mobile="+str(phone))
			if not g.panel:continue
			await press("卸量/-1000")
			check(g.transfer.amount==limit-1000 and a.grain==47550 and not c.grain,"preview")
			await press("取消调配")
			check(not g.panel and a.grain==47550 and not c.grain and g.selected==[0],"cancel")
			if phone:await press("@军令")
			await press("卸粮/0")
			await press("卸量/-100")
			await press("确认卸粮")
			check(not g.panel and c.grain==limit-100 and a.grain==47550-limit+100 and g.selected==[0],"confirm")
			if phone:await press("@军令")
			await press("卸粮/0")
			await press("确认卸粮")
			check(not g.panel and c.grain==limit and a.grain==47550-limit,"full with remainder")
			await ui.draw(g)
			check(not g.hud.buttons.any(func(b):return b[1]=="卸粮/0"),"empty disabled")
			print(conf," phone=",phone," errors=",failed)
	print("UNLOAD ",checks," checks, ",failed," failed")
	quit(int(failed>0))
