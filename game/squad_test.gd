extends "res://game/controls_test.gd"

func check(g):
	g.begin("wu")
	var s=g.sim
	gather(s)
	var c=s.cities[s.home()]
	var a=s.armies[0]
	var names=a.names.duplicate()
	var pool=c.pool.duplicate()
	var guard=c.guard
	var men=a.men
	var grain=a.grain
	var kind=a.kind
	var former=s.save_path
	s.save_path="user://squad3164.test"
	assert(not s.disband(0))
	s.spend(a)
	g.selected=[0,1]
	g.action("入城")
	await draw(g)
	assert(s.my_units(c.p).size()==2 and s.stationed(a))
	assert(c.guard==guard and c.pool==pool and a.names==names and a.men==men and a.grain==grain and a.kind==kind)
	assert(s.points(a)==63 and not g.world.mounts[0].visible)
	assert(s.dispatch(c,names,100,kind)==-1)
	assert(s.save_game() and s.load_game())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path))
	s.save_path=former
	c=s.cities[s.home()]
	a=s.armies[0]
	assert(s.stationed(a) and s.points(a)==63 and a.names==names)
	g.open_city(c.p)
	await draw(g)
	assert(g.panel=="城池" and g.team_tab)
	assert(not g.hud.buttons.any(func(b):return b[1]=="本城部队"))
	hit_button(g,"驻队")
	await draw(g)
	for cancel in ["取消解散","关闭","Esc"]:
		hit_button(g,"解编/0")
		await draw(g)
		assert(g.panel=="解散确认")
		if cancel=="Esc":key(g,KEY_ESCAPE)
		else:hit_button(g,cancel)
		await draw(g)
		assert(g.panel=="城池" and g.team_tab and s.stationed(a) and c.guard==guard)
	click(g,Vector2(468,247))
	await draw(g)
	assert(g.panel=="" and g.selected==[0] and g.follow)
	var n=s.links[c.p].filter(func(p):return s.legal(p) and not s.hostile(p) and p not in s.cities).front()
	assert(s.command(a,n))
	s.run(.125,"player")
	assert(not s.stationed(a) and s.points(a)==62 and a.men==men)
	assert(s.command(a,c.p,false,"入城"))
	for i in 6:s.run(.125,"player")
	assert(s.stationed(a) and s.my_units(c.p).size()==2)
	var remaining=s.points(a)
	await draw(g)
	hit_button(g,"部队列表");await draw(g);hit_button(g,"队/1")
	assert(g.selected==[1])
	key(g,KEY_Z)
	await draw(g)
	assert(g.panel=="部队列表")
	click(g,Vector2(1210,253))
	await draw(g)
	assert(g.panel=="解散确认")
	click(g,Vector2(512,580))
	await draw(g)
	assert(g.panel=="部队列表" and s.stationed(a) and c.guard==guard)
	g.open_city(c.p)
	await draw(g)
	hit_button(g,"解编/0")
	await draw(g)
	hit_button(g,"确认解散")
	await draw(g)
	assert(g.panel=="城池" and g.team_tab and g.city_id==c.p)
	key(g,KEY_Z)
	assert(g.panel=="部队列表")
	await draw(g)
	assert(0 not in s.armies and not s.disband(0) and s.stationed(s.armies[1]))
	assert(c.guard==guard+men and c.pool.size()==pool.size()+names.size())
	for hero in names:assert(c.pool.count(hero)==1)
	var uid=s.dispatch(c,names,men,kind)
	assert(uid>=0 and s.points(s.armies[uid])==remaining and c.guard==guard)
	for i in 6:
		var city=s.cities.values().filter(func(t):return t.side==s.player and t.pool and t.guard>=100 and s.economy.grain[t.side]>=s.economy.provisions(100)).back()
		assert(s.dispatch(city,[city.pool.back()],100,"普通步兵")>=0)
	await draw(g)
	click(g,Vector2(862,653))
	await draw(g)
	assert(g.page==1)
	click(g,Vector2(393,249))
	assert(g.selected==[s.my_units()[7].id] and g.squad_page==2)
	print("PASS squads multiple stationed groups, reserves, save, exit, portraits, paging, cancel, disband and commander points")
	g.begin("wei")
