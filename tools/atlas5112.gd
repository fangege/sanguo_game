# Run with a debug Godot binary and the final embedded pack.
extends SceneTree

func _initialize():call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	var driver=load("res://game/controls_test.gd").new()
	var h=g.hud
	var s=g.sim
	var m=h.territories
	for data in [["dong","190","classic"],["ma","196","hero"],["wu","228","scroll"]]:
		g.fog_choice=false
		g.begin(data[0],data[1])
		g.styles.apply(data[2],false)
		g.action("势力地图")
		var seed=s.rng.state
		var before=g.selected.duplicate()
		await driver.draw(g)
		assert(m.painted.size()==1053 and h.ranks.captions.size()==s.cfg.starts.size())
		var occupied=[]
		for i in h.ranks.captions:
			var label=h.ranks.captions[i]
			assert(h.ranks.AREA.encloses(label))
			for other in occupied:assert(not other.intersects(label))
			for p in s.cities:assert(not label.has_point(h.ranks.AREA.position+h.chart(s.point(p))*.5))
			occupied.append(label)
		var seat=s.home()
		var color=m.painted[seat]
		var old=m.meshes[color]
		g.mouse=Vector2(1002,245)
		await driver.draw(g)
		assert(m.meshes[color]==old and seed==s.rng.state and before==g.selected)
		var label=h.ranks.captions[seat]
		g.mouse=label.get_center()
		await driver.draw(g)
		driver.click(g,g.mouse)
		assert(g.panel=="城池" and g.city_id==seat)
		g.action("势力地图")
		s.state.fog=true
		s.sight.refresh(s)
		await driver.draw(g)
		assert(s.sight.enabled and m.painted.size()<m.owner.size() and seat in m.painted)
		for p in m.owner:
			assert(m.painted.has(p)==(s.sight.seen(p) and s.sight.seen(m.owner[p])))
		for p in h.ranks.captions:assert(s.sight.seen(p))
		print("PASS ",data[1]," seats=",occupied.size()," labels, click, cache and fog visible=",m.painted.size())
		s.state.fog=false
		s.sight.refresh(s)
		await driver.draw(g)
		assert(m.painted.size()==1053)
	g.fog_choice=false
	g.begin("ma","190")
	assert(s.frontier.size()==1035)
	var a=s.armies[0]
	for p in s.frontier:
		assert(not s.legal(p) and not s.graph.has_point(p) and p not in m.owner)
		assert(s.path(a.p,p,"ma").is_empty() and s.path(a.p,p,"dong").is_empty())
	for p in s.cities:
		assert(not s.graph.get_id_path(a.p,p).is_empty())
	for p in s.river.docks:assert(s.legal(p))
	for pair in [["n2","n1"],["n1","n0"],["n0","n3"],["n3","n4"],["cd","nz"],["nz","n25"],["n25","n23"],["n23","n24"],["n25","n26"]]:
		# Reachable entirely by land and river crossings, without any sea links.
		var queue=[s.by_id[pair[0]]]
		var seen={queue[0]:true}
		var i=0
		while i<queue.size():
			var p=queue[i]
			i+=1
			for n in s.graph.get_point_connections(p):
				if n in seen or (p in s.river.seaports and n in s.river.seaports):continue
				queue.append(n)
				seen[n]=true
		assert(s.by_id[pair[1]] in seen)
	print("PASS west boundary, 1035 exclusions, 77 connected sites, all docks and nine regional routes")
	var blocked=s.idx([3,7])
	assert(blocked in s.frontier)
	assert(not s.command(a,blocked))
	var next=s.links[a.p].filter(func(p):return s.legal(p) and p not in s.cities).front()
	a.path=[next]
	assert(not s.command(a,blocked,true) and not a.queue and a.path==[next])
	var path="user://atlas5112-%d.test"%OS.get_process_id()
	var b=s.armies[1]
	a.p=blocked
	a.pos=s.point(blocked)
	a.queue=[[blocked,"行军",-1]]
	b.path=[blocked]
	var record=[a.men,a.grain,a.names.duplicate(),b.men,b.grain]
	assert(s.save_game(path) and s.load_game(path))
	a=s.armies[0]
	b=s.armies[1]
	assert(s.legal(a.p) and a.pos==s.point(a.p) and not a.path and not a.queue and not b.path)
	assert(a.p!=b.p and record==[a.men,a.grain,a.names,b.men,b.grain])
	DirAccess.remove_absolute(path)
	print("PASS blocked commands, queued orders, old position and path migration without losses")
	quit()
