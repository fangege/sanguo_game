extends SceneTree
var g
var count=0
var fails=0
func _initialize():run.call_deferred()
func check(ok,label):
	count+=1
	if not ok:
		print("FAIL ",label)
		fails+=1
	else:print("OK ",label)

func run():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.begin("shu","228")
	var s=g.sim
	var c=s.cities[s.home()]
	var ec=s.economy
	var k=g.kinds[0]
	for i in range(1,6):
		check(ec.team_limit({type="city",level=i})==i,"tier "+str(i))
	for t in ["port","gate"]:check(ec.team_limit({type=t,level=1})==2,t)
	var oldlevel=c.level
	var ns=c.pool.duplicate()
	g.open_city(c.p)
	g.action("驻将")
	g.action("将/"+ns[1])
	g.action("出征")
	check(g.panel=="出征" and g.draft==[ns[1]] and g.troops<=g.draft_limit(),"draft leader")
	g.action("将/"+ns[1])
	check(not g.draft,"leader can be removed")
	g.open_city(c.p)
	g.action("驻将")
	s.heroes[ns[1]].injury=1
	g.action("将/"+ns[1])
	g.action("出征")
	check(not g.draft,"injured officer skipped")
	s.heroes[ns[1]].injury=0
	g.open_city(c.p)
	g.action("出征")
	check(not g.draft,"no stale selection")
	g.panel=""
	var uid=s.dispatch(c,[ns[1]],0,k)
	check(uid>=0 and uid in s.armies and ns[1] not in c.pool,"empty team can depart")
	var a=s.armies[uid]
	var near=s.links[c.p].filter(func(p):return s.legal(p) and not s.hostile(p) and p not in s.cities and not s.occupied(a,p) and s.edge(c.p,p) not in s.crossings)
	var dest=near[0]
	a.p=dest
	a.pos=s.point(dest)
	var grain=ec.grain[c.side]
	a.grain=37
	check(s.travel([uid],c.p),"right-click return")
	for i in 200:
		s.run(.125,"player")
		if uid not in s.armies:break
	check(uid not in s.armies and c.pool.count(ns[1])==1 and ec.grain[c.side]==grain+37,"march, settle and refund")
	var left=s.points(a)
	s.arrive(a)
	check(c.pool.count(ns[1])==1 and ec.grain[c.side]==grain+37,"no double refund")
	uid=s.dispatch(c,[ns[1]],0,k)
	a=s.armies[uid]
	check(s.points(a)==left and left<s.allowance(),"no movement refresh")
	a.queue=[[dest,"行军",-1]]
	a.mode="入城"
	s.arrive(a)
	check(uid in s.armies and a.path.back()==dest,"intermediate waypoint")
	s.stop(a)
	g.selected=[uid]
	g.orders.station(g,"入城")
	check(not g.selected and uid not in s.armies,"immediate station clears selection")
	var first=s.dispatch(c,[ns[1],ns[2]],0,k)
	var second=s.dispatch(c,[ns[3]],100,k)
	check(first>=0 and second>=0,"two officers and armed dispatch")
	c.level=1
	var b=s.armies[second]
	b.mode="入城"
	check(s.travel([first],c.p) and s.stationed(s.armies[first]),"multi-officer retained")
	check(not s.travel([second],c.p) and not s.stationed(b),"full refusal")
	s.arrive(b)
	check(not s.stationed(b) and b.men==100 and b.id in s.armies and s.my_units(c.p).size()==1,"concurrent arrival held")
	uid=s.dispatch(c,[ns[4]],0,k)
	check(s.travel([uid],c.p) and uid not in s.armies and ns[4] in c.pool,"solo ignores full slots")
	c.level=oldlevel
	check(s.travel([second],c.p) and s.stationed(b),"armed team preserved")
	var save="user://city5231_"+str(Time.get_ticks_usec())+".save"
	check(s.save_game(save) and s.load_game(save),"save and restore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	c=s.cities[c.p]
	check(s.stationed(s.armies[second]) and ns[4] in c.pool,"station restored")
	for town in s.cities.values():
		if town.p!=c.p and town.side==s.player:
			for n in town.pool.duplicate():
				if n==town.gov:continue
				town.pool.erase(n)
				c.pool.append(n)
	var offered=s.recruits.available(s,c.side).keys()
	ec.funds[c.side]=100000
	# Use healthy officers from other cities to exercise sorted paging.
	for town in s.cities.values():
		if c.pool.size()>=13:break
		if town.p==c.p:continue
		for officer in town.pool.duplicate():
			if s.heroes[officer].injury:continue
			town.pool.erase(officer)
			c.pool.append(officer)
	check(c.pool.size()>=9,"large city fixture")
	var recruits=0
	for n in offered:
		if not s.recruits.reason(s,c,n) and s.recruits.hire(s,c,n):recruits+=1
	check(recruits>0,"hire past historic limit")
	print("roster ",c.pool.size())
	c.level=1
	check(c.pool.size()>8,"above old staff cap")
	check(not s.room_for(c,{id=-1,men=1,names=[]}) and s.my_units(c.p).size()==2,"over-cap preserved on downgrade")
	g.transfer.begin(g,first)
	check(g.transfer.commit(s,[ns[1]]) and ns[2] in c.pool,"transfer with full roster")
	check(s.disband(first) and s.disband(second),"disband with full roster")
	check(c.pool.size()>8,"multiple pages")
	var nlast=g.hud.sorted_names(c.pool,"draft").back()
	g.open_city(c.p)
	g.action("驻将")
	g.action("将/"+nlast)
	g.action("出征")
	check(g.draft==[nlast] and g.page==int((c.pool.size()-1)/8),"officer visible on sorted draft page")
	c.level=oldlevel
	if OS.get_cmdline_user_args():
		check(s.load_game(OS.get_cmdline_user_args()[0]),"M5.23.0 save")
		check(s.my_units(s.home()).size()==2,"existing posted units")
	print("RESULT ",count-fails,"/",count)
	g.queue_free()
	await process_frame
	quit(1 if fails else 0)
