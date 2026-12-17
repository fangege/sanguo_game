extends SceneTree
const GATES={"jm":["hz","zt"],"yg":["n5","hz"],"ng":["gy","n27"],"hl":["n7","bp"],"sg":["n17","n21"],"tg":["n5","n7"]}

func connected_road(s,p,q):
	var seen={p:true}
	var todo=[p]
	while todo:
		var t=todo.pop_back()
		for n in s.links[t]:
			if n in seen or not s.roads.has(s.edge(t,n)):continue
			if n==q:return true
			seen[n]=true
			todo.append(n)
	return false

func march(s,a,p,q,sea):
	s.state.day+=1
	a.p=p
	a.pos=s.point(p)
	a.erase("station")
	for n in a.names:s.heroes[n].energy=100
	assert(s.command(a,q))
	if sea:
		assert(a.voyage and a.port==p)
		var prev=p
		for t in a.voyage:
			assert(t in s.links[prev])
			if t!=q:assert(s.cells[t]=="~" and s.river.water.has_point(t))
			prev=t
	else:
		assert(a.path and a.port<0)
		var prev=p
		for t in a.path:
			var edge=s.edge(prev,t)
			if p in s.river.seaports or q in s.river.seaports:
				# A cheaper diagonal across grass can skip a bend. Check the road separately.
				assert(t in s.links[prev] and s.legal(t))
			else:assert(edge in s.roads or edge in s.crossings,"off road %s %s"%[prev,t])
			prev=t
	var landed=false
	for i in 1800:
		s.run(.125,"player")
		assert(not s.event)
		if a.get("landed",-1)==s.state.day:
			landed=true
			assert(s.points(a)==0)
		if a.p==q and a.port<0 and a.pos.distance_to(s.point(q))<.01:break
		if not s.points(a):s.state.day+=1
	assert(a.p==q and a.port<0 and not a.voyage and not a.path)
	if sea:assert(landed and s.points(a)==0)
	return landed

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var land_count=0
	var sea_count=0
	var gates=s.map.sites.filter(func(c):return c.type=="gate")
	assert(gates.size()==GATES.size())
	for road in s.map.roads:
		var prev=-1
		for xy in road:
			var t=s.idx(xy)
			assert(s.legal(t) and (prev<0 or t in s.links[prev]))
			prev=t
	for year in s.eras.YEARS:
		s.reset(s.eras.campaigns[year].starts.keys()[0],year)
		var a=s.armies[0]
		s.armies.erase(1)
		var ports=s.river.seaports.keys()
		assert(ports.size()==13)
		for p in ports:
			assert(s.state.fords[p].side==s.cities[s.river.seaports[p]].side)
			for id in ["dp","wjp","yp"]:assert(s.river.route(s.by_id[id],p))
		for c in s.cities.values():c.side=s.player
		for post in s.state.fords.values():post.side=s.player
		for g in gates:
			var gate=s.by_id[g.id]
			for id in GATES[g.id]:
				var other=s.by_id[id]
				for pair in [[gate,other],[other,gate]]:
					print(year," ",g.name," ",id," ",pair)
					var landed=march(s,a,pair[0],pair[1],false)
					assert(landed==(id=="n27"))
					land_count+=1
		for p in ports:
			var town=s.river.seaports[p]
			assert(connected_road(s,town,p) and s.graph.get_id_path(town,p).size()>1)
			assert(not march(s,a,town,p,false))
			assert(not march(s,a,p,town,false))
			for ch in s.river.docks[p]:
				for f in ["res://art/ui.otf","res://art/text.otf"]:assert(load(f).has_char(ch.unicode_at(0)))
			for q in ports:
				if p==q:continue
				march(s,a,p,q,true)
				sea_count+=1
		print("PASS coast ",year)
	s.reset("wei","228")
	var landing=s.armies[0]
	var xm=s.idx([58,34])
	var st=s.idx([55,36])
	landing.p=xm
	landing.pos=s.point(xm)
	s.state.fords[xm].side=s.player
	s.state.fords[st].side="wu"
	assert(s.command(landing,st))
	for i in 200:
		s.run(.125,"player")
		if s.event:break
		if not s.points(landing):s.state.day+=1
	assert(s.event.get("landing",false) and s.event.f==-2)
	s.event.chance=100
	s.resolve()
	assert(s.state.fords[st].side==s.player and s.points(landing)==0 and landing.port<0)
	print("PASS Xiamen to Shantou contested landing")
	print("PASS coast4914 ",land_count," gate trips, ",sea_count," voyages")
	quit()
