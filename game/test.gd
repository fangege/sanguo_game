extends RefCounted
func run(g):
	var s=g.sim
	var home=s.home()
	var h=s.cities[home]
	assert(s.armies.size()==4 and s.cities.size()==11)
	assert(s.legal(home) and not s.legal(0))
	assert(g.world.mounts[0].get_child_count()==3)
	var pier=s.cities[s.idx([13,8])]
	var east=s.cities[s.idx([17,7])]
	pier.side="wei"
	east.side="wei"
	assert(s.path(east.p,s.idx([17,9])).size()>0)
	var rider=s.armies[1]
	var start=rider.p
	rider.p=pier.p
	rider.pos=s.point(rider.p)
	assert(s.port_action(pier,"造船",[1]) and s.port_action(pier,"启航",[1]))
	g.world.update(0,g.cam.position)
	assert(g.world.vessels.has(1))
	for i in 100:s.run(.1)
	assert(rider.p==east.p and not rider.voyage)
	assert(s.port_action(east,"造船",[1]) and s.port_action(east,"启航",[1]))
	pier.side="shu"
	for i in 100:s.run(.1)
	assert(s.event.get("landing",false))
	s.retreat()
	for i in 100:s.run(.1)
	assert(rider.p==east.p and not rider.voyage and rider.port<0)
	print("PASS crossing, embark, landing and return")
	s.reset()
	h=s.cities[home]
	var old=h.guard
	assert(s.manage(h,"征兵") and h.guard==old+500)
	assert(s.manage(h,"招募") and "邓艾" in h.pool)
	assert(s.manage(h,"升级") and h.level==4)
	assert(s.manage(h,"市集") and not s.manage(h,"市集"))
	assert(s.dispatch(h,["陈泰","陈泰"],500,"骑兵")==-1)
	assert(s.dispatch(h,h.pool,500,"骑兵")==-1)
	var uid=s.dispatch(h,["陈泰","邓艾"],500,"骑兵")
	assert(uid==4 and h.guard==old and "邓艾" not in h.pool)
	var a=s.armies[uid]
	s.command(a,home,false,"入城")
	assert(not s.armies.has(uid) and h.guard==old+500 and "邓艾" in h.pool)
	uid=s.dispatch(h,["邓艾"],500,"骑兵")
	a=s.armies[uid]
	var other=s.dispatch(h,["王双"],500,"重步兵")
	s.command(a,home,false,"合并",other)
	assert(not s.armies.has(uid) and s.armies[other].men==1000)
	a=s.armies[1]
	assert(s.command(a,s.idx([5,1])))
	assert(s.command(a,s.idx([4,1]),true))
	for i in 120:s.run(.1)
	assert(a.p==s.idx([4,1]) and a.queue.is_empty())
	assert(s.state.day==1)
	assert(s.command(a,s.idx([5,1])))
	s.run(.25)
	assert(s.save_game())
	var pos=a.pos
	s.reset()
	assert(s.load_game() and s.armies[1].pos==pos and s.cities[home].level==4)
	s.reset()
	a=s.armies[0]
	s.command(a,s.armies[2].p)
	s.run(.01)
	assert(s.event.kind=="提示")
	var time=s.state.clock
	s.run(20)
	assert(time==s.state.clock)
	s.retreat()
	for i in 40:s.run(.1)
	assert(a.p!=home and not a.retreat)
	s.command(a,home)
	for i in 40:s.run(.1)
	assert(s.event.kind=="提示")
	var winseed=-1
	var defeats=0
	for k in range(1,81):
		s.reset()
		s.rng.seed=k
		s.command(s.armies[0],s.armies[2].p)
		s.run(.1)
		s.resolve()
		assert(s.event.kind=="战报" and s.event.own==s.armies[0].men+s.event.lost)
		if not s.event.win:defeats+=1
		elif winseed==-1:winseed=k
	assert(defeats and winseed>0)
	var victories=0
	for k in range(1,21):
		s.reset()
		s.rng.seed=k
		a=s.armies[0]
		for goal in [s.idx([8,2]),s.idx([8,3]),s.idx([8,5]),s.idx([7,6]),s.idx([5,7])]:
			if a.men<=0:break
			s.command(a,goal)
			for j in 160:
				s.run(.1)
				if s.event:break
			if not s.event:break
			s.resolve()
			var success=s.event.win
			s.event={}
			if not success:break
		if s.state.ends.begins_with("蜀道"):
			victories+=1
			print("Campaign win ",k)
	assert(victories>0)
	print("PASS M2.5 squads, city, economy, routing, save/load, retreat, 80 battles, campaign wins ",victories)
