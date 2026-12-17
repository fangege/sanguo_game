extends SceneTree
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	for f in ["res://art/ui.otf","res://art/text.otf"]:
		var font=load(f)
		for ch in "阳平关虎牢关渤海碣石港东沓港蓬莱港":
			assert(font.has_char(ch.unicode_at(0)))
	for site in s.map.walk.seaports:
		var p=s.idx(site.at)
		assert(s.links[p].has(s.idx(site.berth)))
		for q in s.river.seaports:
			if q==p:continue
			var course=s.passage(p,q)
			for i in course.slice(0,-1):
				assert(s.cells[i]=="~" and s.river.water.has_point(i) and not s.legal(i))
			print(site.name," -> ",s.river.docks[q]," ",course)
	var path="user://coast4913.test"
	var journeys=0
	for year in s.eras.YEARS:
		s.reset(s.eras.campaigns[year].starts.keys()[0],year)
		var a=s.armies[0]
		var gate=s.by_id.hl
		var yg=s.by_id.yg
		var middle=s.idx([31,20])
		var south=s.idx([31,21])
		assert(gate==s.idx([44,17]) and s.river.water.has_point(s.idx([44,16])))
		assert(not s.cities.has(s.idx([44,15])))
		assert(Array(s.graph.get_id_path(yg,south))==[yg,middle,south])
		for id in ["hz","jm"]:assert(s.graph.get_id_path(yg,s.by_id[id]).has(middle))
		assert(s.graph.get_id_path(s.by_id.n7,s.by_id.bp).has(gate))
		for p in s.river.seaports:
			assert(s.state.fords[p].side==s.cities[s.river.seaports[p]].side)
			assert(s.graph.get_id_path(s.river.seaports[p],p).size()>1)
			assert(s.river.route(s.by_id.dp,p))
		for c in s.cities.values():c.side=s.player
		for post in s.state.fords.values():post.side=s.player
		s.armies.erase(1)
		a.p=yg
		a.pos=s.point(yg)
		assert(s.command(a,south))
		for t in 60:s.run(.125,"player")
		assert(a.p==south and a.port<0 and not a.voyage)
		for p in s.river.seaports:
			if s.river.coasts[p]!="渤海":continue
			for q in s.river.seaports:
				if s.river.coasts[q]!="渤海":continue
				if p==q:continue
				s.state.day+=1
				a.p=p
				a.pos=s.point(p)
				var prev=p
				for waypoint in s.passage(p,q):
					assert(waypoint in s.links[prev])
					prev=waypoint
				assert(s.command(a,q) and a.voyage==s.passage(p,q))
				for t in 240:
					s.run(.125,"player")
					if a.p==q and a.port<0:break
					if not s.points(a):s.state.day+=1
				assert(a.p==q and a.port<0 and s.points(a)==0)
				s.recruits.refresh(s)
				assert(s.save_game(path) and s.load_game(path))
				a=s.armies[0]
				assert(s.points(a)==0 and not s.moving(a))
				s.state.day+=1
				assert(s.points(a)>0)
				journeys+=1
		var ports=s.river.seaports.keys()
		a.p=ports[0]
		a.pos=s.point(a.p)
		assert(s.command(a,ports[1]))
		s.run(.125,"player")
		assert(a.port==a.p)
		s.peace.cancel(s,a)
		assert(a.port<0 and s.points(a)==0)
		s.state.day+=1
		a.side="bots"
		for post in s.state.fords.values():post.side=a.side
		a.path=[ports[1],ports[2]]
		a.objective=ports[2]
		for t in 200:s.regent.move(s,a,.125)
		assert(a.p==ports[1] and s.points(a)==0 and a.path==[ports[2]])
		print("PASS coast ",year)
	s.reset("wei","228")
	var harbors=s.river.seaports.keys()
	var boat=s.armies[0]
	boat.p=harbors[0]
	boat.pos=s.point(boat.p)
	s.state.fords[boat.p].side=s.player
	s.state.fords[harbors[1]].side="wu"
	assert(s.command(boat,harbors[1]))
	for step in 160:
		s.run(.125,"player")
		if s.event:break
		if not s.points(boat):s.state.day+=1
	assert(s.event.get("landing",false) and s.event.f==-2)
	s.event.chance=100
	s.resolve()
	assert(s.river.owner(s,harbors[1])==s.player and s.points(boat)==0)
	assert(boat.port<0 and not s.moving(boat))
	s.reset("wei","228")
	var old=s.idx([44,15])
	var gate=s.by_id.hl
	var city=s.cities[gate]
	s.cities.erase(gate)
	city.p=old
	s.cities[old]=city
	var a=s.armies[0]
	a.p=old
	a.station=old
	a.pos=s.point(old)
	for p in s.river.seaports:s.state.fords.erase(p)
	s.state.seed_state=s.rng.state
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_var(s.state,false)
	f.close()
	s.reset("wei","228")
	assert(s.load_game(path))
	assert(s.cities[gate].id=="hl" and s.armies[0].station==gate and s.armies[0].p==gate)
	for p in s.river.seaports:assert(p in s.state.fords)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS coast4913 ",journeys," voyages, AI, roads, landing, saves")
	quit()
