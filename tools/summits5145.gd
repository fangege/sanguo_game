extends SceneTree
var checks=0
var failures=0
func check(ok,title):
	checks+=1
	if not ok:
		failures+=1
		if failures<=12:push_error(title)
func _initialize():call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.styles.tests=true
	g.styles.apply("scroll",false)
	g.begin("jian","190")
	var s=g.sim
	var geo=g.world.geography
	var peaks={1256:"东岳·泰山",1557:"西岳·华山",1564:"中岳·嵩山",765:"北岳·恒山",2444:"南岳·衡山"}
	var a=s.armies[0]
	a.erase("station")
	a.p=1255
	a.pos=s.point(a.p)
	check(s.summits==peaks and s.barriers.size()==11,"summit and lake cells")
	check(s.command(a,1257),"valid destination")
	var prior=a.path.duplicate()
	var march=load("res://game/march.gd").new()
	march.refresh(s,a)
	for p in peaks:
		check(not s.legal(p) and not s.graph.has_point(p) and s.terrain_at(p)==5,peaks[p])
		check(not s.river.water.has_point(p) and p not in s.river.docks,"not navigable")
		check(p not in s.cities and p not in s.state.buildings,"no site collision")
		check(not s.command(a,p) and not s.command(a,p,true),"reject direct and queued order")
		check(a.path==prior and not a.queue and s.note.contains(peaks[p]),"preserve order")
		check(not march.hover(s,a,p) and p not in march.reach,"preview")
		check(s.path(a.p,p,"cao",[],true).is_empty(),"AI destination")
		check(geo.summit_hits[p][0].position.distance_to(g.world.place(p))<.01,"aligned model")
	for e in s.roads:check(e/10000 not in peaks and e%10000 not in peaks,"road clearance")
	check(s.state.buildings.get(1485)=="烽火台","beacon")
	for pair in [[1397,1398],[1398,1399],[1403,1404],[1404,1405]]:
		check(s.graph.are_points_connected(pair[0],pair[1]),"pass approach")
	for c in s.cities:check(s.graph.get_id_path(s.by_id.n7,c).size()>0,"site "+s.cities[c].title)
	for style in ["classic","hero","scroll"]:
		g.styles.apply(style,false)
		for p in peaks:
			var node=geo.summit_hits[p][0]
			g.focus=s.point(p)
			g.smooth=g.focus
			for distance in [62.,125.,218.]:
				g.zoom=distance
				g.distance=distance
				for k in 4:
					g.yaw=k*PI*.5
					g.pitch=.84
					g.camera(2.)
					var xy=g.screen(node.global_position+Vector3.UP*node.scale.y*.68)
					check(g.hit(xy)==p,"3D pick "+style+peaks[p]+str([k,distance]))
	for year in s.eras.YEARS:
		for side in s.eras.campaigns[year].starts:
			s.reset(side,year,false,true)
			for p in [1256,2444]:
				for ai in [false,true]:
					var route=s.path(p-1,p+1,side,[0,0,0,0,1],ai)
					check(route.size()==3 and route.back()==p+1 and not route.any(func(q):return q in s.barriers),"bypass "+side)
	var args=OS.get_cmdline_user_args()
	for p in [1256,2444]:
		s.reset("jian","190")
		a=s.armies[0]
		a.p=p-1
		a.pos=s.point(a.p)
		check(s.command(a,p+1),"issue detour")
		print(peaks[p]," route ",a.path)
		for tick in 220:
			if not a.path:break
			if s.points(a)==0:s.daily()
			s.run(.125,"player")
			check(a.p!=p and s.nearest(a.pos)!=p,"no cutting across mountain")
		check(a.p==p+1 and not a.path,"arrival")
		if not args:continue
		check(s.load_game(args[0]+str(p)+".sav"),"old placement")
		a=s.armies[0]
		check(a.p in s.links[p] and s.legal(a.p) and a.pos==s.point(a.p) and a.queue==[[p+1,"行军",-1]],"relocate and filter")
		var file="user://summits5145.test"
		var pos=a.p
		check(s.save_game(file) and s.load_game(file) and s.armies[0].p==pos,"reload")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		check(s.load_game(args[0]+"route"+str(p)+".sav"),"old march")
		a=s.armies[0]
		check(a.path and a.path.back()==p+1 and p not in a.path and a.pos==s.point(p-1),"replan")
		check(s.load_game(args[0]+"goal"+str(p)+".sav") and not s.armies[0].path,"drop invalid endpoint")
	print("summit checks=",checks," failures=",failures)
	quit(1 if failures else 0)
