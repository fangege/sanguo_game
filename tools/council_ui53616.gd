extends SceneTree
var checks=0
var failures=0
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
	g.begin("shu","228")
	var h=g.hud
	var s=g.sim
	var court=s.economy.court
	var c=s.cities[s.home()]
	s.economy.funds[s.player]=60000
	# Ensure all four posts have budget for a replacement in the 228 scenario.
	for town in s.cities.values():
		if town.side==s.player and town.type=="city":town.pop=s.economy.limits(town).pop
	c.grain=12000
	var id=s.freight.dispatch(s,s.player,c.p,-1,[0,0,0,0,10000],false)
	var cart=s.freight.find(s,id)
	for style in [["hero","follow"],["classic","follow"],["jade","follow"],["hero","classic"],["classic","hero"]]:
		g.styles.apply(style[0],false)
		h.menu.art.select(h,style[1])
		if style[1]=="classic":h.menu.art.icons=null
		for mobile in [false,true]:
			g.mobile.enabled=mobile
			g.mobile.expanded=mobile
			g.action("中枢任免")
			check(g.panel=="中枢任免","council")
			for role in court.JOBS:
				court.commit(s,s.player,{role:"诸葛亮"})
				g.action(role)
				if style[0]=="hero" and not mobile:print(role," net ",s.economy.governor_net(s,s.player))
				await ui.draw(g)
				check(h.council.job==role and h.buttons.any(func(row):return row[1]=="卸任"),"seat "+role)
				check(h.buttons.any(func(row):return row[1].begins_with("授职/")),"candidates")
			g.action("关闭")
			court.commit(s,s.player,{"丞相":"诸葛亮"})
			g.action("运队/"+str(id))
			await ui.draw(g)
			check(h.buttons.any(func(row):return row[1]=="运改"),"freight")
			g.action("关闭")
			check(not g.panel and cart.cargo[4]==10000 and not cart.age,"display is read only")
	print("COUNCIL UI ",checks," checks ",failures," failures")
	g.queue_free()
	await process_frame
	quit(int(failures>0))
