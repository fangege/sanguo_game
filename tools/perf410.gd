extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var s=g.sim
	var samples=[]
	var edges=[]
	for i in 6:
		var begin=Time.get_ticks_usec()
		var hits=0
		for j in 20000:
			if g.edge_direction(Vector2(j%1440,400),Vector2(1440,810))!=Vector2.ZERO:hits+=1
		var mid=Time.get_ticks_usec()
		for j in 50:
			assert(s.path(s.home(),s.by_id.cd,s.player))
		if i:
			samples.append(Time.get_ticks_usec()-mid)
			edges.append(mid-begin)
		assert(hits>0)
	samples.sort()
	edges.sort()
	print("PASS perf410 edge_us=",edges[2]," path_us=",samples[2])
	quit()
