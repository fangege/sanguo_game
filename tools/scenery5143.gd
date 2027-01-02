extends SceneTree
# Pass an optional path prefix after -- to test saves from the previous executable.
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if ok:return
	failures+=1
	if failures<=12:push_error(label)
func _initialize():call_deferred("run")

# Count steps over the original hex adjacency, ignoring rivers, paths and costs.
func distances(s,src):
	var dist={src:0}
	var queue=[src]
	var index=0
	while index<queue.size():
		var p=queue[index]
		index+=1
		for n in s.links[p]:
			if n not in dist:
				dist[n]=dist[p]+1
				queue.append(n)
	return dist

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.styles.tests=true
	g.styles.apply("scroll",false)
	g.begin("dong","190")
	var s=g.sim
	var w=g.world
	var geo=w.geography
	var towns=s.cities.values().filter(func(a):return a.type=="city")
	var pairs=0
	var closest=100
	for a in towns:
		var dist=distances(s,a.p)
		for b in towns:
			if a.p>=b.p:continue
			pairs+=1
			closest=mini(closest,dist[b.p])
			check(dist[b.p]>=4,a.title+" / "+b.title)
	check(towns.size()==61 and pairs==1830 and s.cities.size()==81,"城市数量")
	for pair in [["n7","wc"],["cd","ja"],["dy","jy"],["n10","n11"]]:
		var a=s.by_id[pair[0]]
		var b=s.by_id[pair[1]]
		print(pair," ",distances(s,a)[b])
		check(distances(s,a)[b]>=4,"保留三格")
	var sites=s.OLD_SEATS.duplicate()
	sites.merge(s.PRE_SPACING,true)
	for id in sites:
		var p=s.by_id[id]
		check(s.graph.has_point(p) and not p in s.state.buildings,"城址 "+id)
		check(s.links[p].any(func(q):return s.edge(p,q) in s.roads),"接路 "+id)
		check(distances(s,p)[s.idx(sites[id])]<=2,"局部移城 "+id)
		check(not geo.water(s.point(p)) and not s.river.water.has_point(p),"避水 "+id)
		check(not p in s.river.docks,"码头独立 "+id)
		check(s.links[p].filter(func(q):return s.war.land_edge(s,q,p)).size()>=3,"陆路入口 "+id)
		for i in [-9,0,9]:
			for j in [-5,0,5]:
				check(absf(w.ground(s.point(p)+Vector2(i,j))-w.place(p).y)<.4,"城基 "+id)
	check(s.state.buildings.get(s.idx([26,26]))=="市集" and s.state.buildings.get(s.idx([56,25]))=="营寨","设施让位")
	check(geo.summits.size()==5 and geo.anchors.size()==(19 if s.piers.size()==19 else 10),"山川数量")
	for title in geo.MARKS:
		var a=geo.MARKS[title]
		var q=geo.point(a)
		var v=w.project_map(q)
		if a.size()>2:
			var clearance=INF
			for edge in s.roads:
				var left=s.point(edge/10000)
				var right=s.point(edge%10000)
				var last=w.project_map(left)
				for j in range(1,9):
					var end=w.project_map(w.renderer.lane_point(left/.375,right/.375,edge,j/8.)*.375)
					clearance=minf(clearance,v.distance_to(Geometry2D.get_closest_point_to_segment(v,last,end))-a[2])
					last=end
			print(title," road clearance=",clearance)
			check(clearance>1.54,"山与驿道 "+title)
			check(geo.anchors[title].y>w.ground(q)+5.,"山高 "+title)
		else:
			var p=s.nearest(q)
			print(title," mark=",geo.water(q)," ground=",s.cells[p]," legal=",s.legal(p))
			check(geo.water(q) and geo.reserve(q),"湖河水纹 "+title)
			check(not s.river.water.has_point(p) and not p in s.river.docks,"景观无渡口 "+title)
			if s.map.has("lakes") and title in s.map.lakes:
				check(s.lakes.get(p)==title and not s.legal(p) and not s.graph.has_point(p),"湖面禁行 "+title)
				continue
			check(s.legal(p),"小河不禁行 "+title)
			var adj=s.links[p].filter(func(n):return s.legal(n))
			check(adj.size()>=2 and s.graph.are_points_connected(adj[0],p) and s.graph.are_points_connected(p,adj[1]),"陆路 "+title)
	var roads=s.roads.duplicate()
	var cells=s.cells.duplicate()
	var links=s.graph.get_point_ids()
	var docks=s.river.docks.duplicate()
	var water=s.river.water.get_point_ids()
	var first=w.geography.summits[0].global_transform
	for style in ["classic","hero","scroll"]:
		g.styles.apply(style,false)
		g.camera(1.)
		w.update(0,g.cam.position)
		check(w.ground_paint.get_shader_parameter("decor_water")!=null,"主题水纹 "+style)
		check(w.geography.summits.size()==5 and first==w.geography.summits[0].global_transform,"山体固定")
		check(s.cells==cells and s.roads==roads and links==s.graph.get_point_ids() and s.roads.size()==562,"路网不变")
		check(s.river.docks==docks and water==s.river.water.get_point_ids() and s.map.walk.crossings.size()==s.piers.size() and s.map.rivers.size()==5,"航线不变")
	var args=OS.get_cmdline_user_args()
	if args:
		for side in ["dong","cao","yan","jian"]:
			var file=args[0]+side+".sav"
			check(s.load_game(file),"迁移旧档 "+side)
			check(s.armies[0].p==s.home() and s.stationed(s.armies[0]),"驻军 "+side)
			check(s.state.bulletins[0].p==s.home(),"军报 "+side)
			check(s.state.buildings.get(s.idx([26,26]))=="市集" and s.state.buildings.get(s.idx([56,25]))=="营寨","旧档设施 "+side)
			for id in s.OLD_SEATS:check(s.cities[s.by_id[id]].id==id,"旧城归属 "+id)
			var temp="user://test5143-"+side+".sav"
			check(s.save_game(temp) and s.load_game(temp) and s.stationed(s.armies[0]),"二次读写 "+side)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		check(s.load_game(args[0]+"march.sav"),"旧围城存档")
		var base=s.cities[s.by_id.n7]
		check(s.armies[0].p in s.links[base.p] and s.war.current(s,base)==s.armies[0],"旧围城与城防")
		check(s.armies[1].path and s.armies[1].path.back()==s.by_id.jy,"建业目标重算")
		check(s.armies[1].queue and s.armies[1].queue[0][0]==s.by_id.cd,"成都后续命令")
	print("checks=",checks," failures=",failures," pairs=",pairs," minimum=",closest)
	quit(1 if failures else 0)
