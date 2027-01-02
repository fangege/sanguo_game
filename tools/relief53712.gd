extends SceneTree

var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<=15:print("FAIL ",label)
func _initialize():run.call_deferred()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.styles.tests=true
	g.styles.apply("jade",false)
	g.begin("cao","190")
	var s=g.sim
	var w=g.world
	var h={}
	var city_count=0
	var seen={}
	var pad=0.
	var worst=0.
	var worst_id=""
	var routes=0
	for i in s.cities:
		var c=s.cities[i]
		var y=w.place(i).y
		check(is_finite(y) and y>w.level(s.point(i)),c.title+" foundation")
		if c.type!="city":continue
		h[c.title]=y
		city_count+=1
		seen[roundi(y*10)]=true
		for a in [-8.,0.,8.]:
			for b in [-5.,0.,5.]:
				var delta=absf(w.ground(s.point(i)+Vector2(a,b))-y)
				pad=maxf(pad,delta)
				check(delta<.40,[c.title,"pad",a,b,delta])
	check(city_count==61 and seen.size()>=30,"city variation")
	print("centres ",h," max pad deviation ",pad)
	check(h["武威"]>h["晋阳"] and h["晋阳"]>h["长安"] and h["长安"]>h["洛阳"] and h["洛阳"]>h["吴郡"],"northern descent")
	check(h["云南"]>h["成都"] and h["成都"]>h["江州"] and h["江州"]>h["江陵"] and h["江陵"]>h["建业"],"southern descent")
	# M5.37.11 clearance contract: no crags above the higher endpoint.
	for i in s.graph.weights:
		for j in s.links[i]:
			if j<=i or j not in s.graph.weights:continue
			routes+=1
			var ceiling=maxf(w.place(i).y,w.place(j).y)
			var peak=0.
			for n in range(1,18):
				var q=s.point(i).lerp(s.point(j),n/18.)
				peak=maxf(peak,w.ground(q)-ceiling)
			if peak>worst:
				worst=peak
				worst_id=str([i%s.w,i/s.w,j%s.w,j/s.w])
			check(peak<=.55,["pass",i,j,peak])
	print("routes ",routes," max excess ",worst," at ",worst_id)
	var reaches=0
	for river in s.map.rivers:
		var last=INF
		var prior=null
		for xy in river:
			var p=s.point(s.idx(xy))
			var level=w.level(p)
			check(level<last,["upstream",xy,level,last])
			if prior!=null:
				var previous=last
				for j in range(1,13):
					var q=prior.lerp(p,j/12.)
					check(w.level(q)<=previous+.0001 and w.relief(q)<-.1,["channel",q])
					previous=w.level(q)
			prior=p
			last=level
			reaches+=1
		print("river ",river[0]," ",w.level(s.point(s.idx(river[0])))," -> ",last)
	var mesh=w.ground_node.mesh.surface_get_arrays(0)
	var v=mesh[Mesh.ARRAY_VERTEX]
	var levels=mesh[Mesh.ARRAY_TEX_UV2]
	check(v.size()==648*352 and levels.size()==v.size(),"mesh")
	for k in v.size():
		check(absf(v[k].y-levels[k].x-levels[k].y)<.001 and absf(levels[k].x-w.elevation[k])<.001,"mesh stage")
	check(w.landings.size()==s.river.docks.size(),"piers")
	var highest=0.
	for i in w.landings:
		var pier=w.landings[i]
		highest=maxf(highest,pier.level)
		check(absf(w.dock_point(i).y-w.level(w.logical_map(pier.tip))-2.9)<.001,["dock",i])
		var side=Vector2(pier.axis.y,-pier.axis.x)
		for a in [-1.6,0.,1.6]:
			for b in [-.6,.6,1.7]:
				var p=w.logical_map(pier.tip+side*a+pier.axis*b)
				check(w.relief(p)<-.09,["bed",i,w.relief(p)])
	print("piers ",w.landings.size()," highest ",highest," river nodes ",reaches)
	g.selected=[]
	g.follow=false
	g.hidden=true
	for i in s.cities:
		g.focus=s.point(i)
		for pitch in [.82,1.38]:
			g.pitch=pitch
			g.yaw=.15
			g.zoom=55.
			g.camera(2.)
			var eye=g.cam.position
			check(eye.y>w.surface(w.logical_map(Vector2(eye.x,eye.z))),"camera")
			check(g.hit(g.screen(w.place(i)))==i,["pick",i,pitch])
	w.update(1.,g.cam.position)
	for ship in w.life.ships:
		var p=w.logical_map(Vector2(ship.position.x,ship.position.z))
		check(absf(ship.position.y-w.level(p)-.17)<.11,"ship")
	# Isolate placement from the path / AP tests in ports53615.
	var a=s.armies[0]
	var t={id=729,side=s.player,path=[],heading=0.,cargo=[0,0,0,0,100]}
	s.state.convoys.append(t)
	for i in [3,20,43]:
		var p=s.idx(s.map.rivers[1][i])
		a.p=p
		a.pos=s.point(p)
		a.port=s.river.docks.keys()[0]
		t.p=p
		t.node=p+s.freight.SEA
		w.update(1.,g.cam.position)
		check(absf(w.vessels[a.id].position.y-w.level(a.pos)-.32)<.001,"military boat")
		check(absf(w.freight_view.fleet[t.id].position.y-w.level(a.pos)-.34)<.067,"freight boat")
	a.port=-1
	a.erase("station")
	for city in ["cd","n8","n7"]:
		a.p=s.by_id[city]
		a.pos=s.point(a.p)
		t.p=a.p
		t.node=a.p
		w.update(1.,w.place(a.p)+Vector3.UP*30.)
		var wagon=w.freight_view.fleet[t.id]
		check(wagon.position.distance_to(w.at(a.pos+Vector2(5.2,3.9)))<.001,"cart")
		var group=w.mounts[a.id]
		check(group.position.distance_to(w.at(g.location(a)))<.001,"troops")
	print("RELIEF checks=",checks," failures=",failures)
	g.free()
	quit(int(failures>0))
