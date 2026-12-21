extends RefCounted

func check(g):
	g.begin("liao","228")
	var s=g.sim
	var w=g.world
	var a=s.armies[0]
	assert(a.p==s.by_id.n20 and a.names.size()>=2)
	var start=a.pos
	var saved=g.styles.current
	for theme in ["classic","hero","scroll"]:
		g.styles.apply(theme,false)
		for d in [24.,51.,110.]:
			g.distance=d
			for k in 8:
				a.dir=Vector2.DOWN.rotated(k*TAU/8.)
				w.update(0,w.place(a.p)+Vector3.UP*50.)
				var group=w.mounts[0]
				assert(group.visible and group.position.distance_to(w.at(g.location(a)))<.001)
				assert(absf(group.position.y-w.ground(start))<.5)
				for m in group.get_children():
					var foot=m.global_position
					assert(absf(foot.y-w.ground(w.logical_map(Vector2(foot.x,foot.z))))<.001)
					assert(absf(foot.y-group.position.y)<.81)
					if m.get_index():assert(group.position.distance_to(foot)>1.5)
	assert(a.pos==start and a.path.is_empty())
	var count=0
	for i in s.graph.weights:
		for j in s.links[i]:
			if j<=i or j not in s.graph.weights:continue
			var ceiling=maxf(w.place(i).y,w.place(j).y)+.55
			for n in range(1,18):
				assert(w.ground(s.point(i).lerp(s.point(j),n/18.))<=ceiling)
			count+=1
	g.styles.apply(saved,false)
	g.begin("wei","228")
	print("PASS grounding Xiangping close/far, eight headings and ",count," land links")
