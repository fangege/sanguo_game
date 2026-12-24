extends SceneTree
var count=0
var failures=0
func check(ok,label):
	count+=1
	if not ok:
		failures+=1
		push_error(str(label))

func _initialize():run.call_deferred()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var w=g.world
	var s=g.sim
	for year in ["190","196","228"]:
		g.begin("shu" if year=="228" else "ma",year)
		g.styles.apply("hero",false)
		g.camera(1.)
		w.update(0.,g.cam.position)
		var total=0
		for c in s.cities.values():
			for near in [true,false]:
				if c.type!="city" and not c.type in ["gate","port"]:continue
				var m=w.renderer.landmark(c,0,near,w.catalog_capital(c.id),"north","ff0000",4)
				check((m.get_meta("model_id","")=="MAP-135")==(c.type=="city"),year+" "+c.id)
			if c.type=="city":total+=1
		print(year," cities ",total)
	g.chengdu()
	g.pitch=.52
	g.distance=46.
	g.zoom=46.
	g.hidden=true
	g.camera(1.)
	var c=s.cities[s.by_id.cd]
	var previous=0.
	var shared
	for tier in range(1,6):
		c.level=tier
		w.update(0.,g.cam.position)
		var pair=w.local_lod.cd
		var m=pair[1].mesh
		if tier==1:shared=m
		check(m==shared and m.get_meta("model_id","")=="MAP-135","shared")
		check(m.get_surface_count()==1 and m.surface_get_array_index_len(0)==91647,"near geometry")
		check(pair[2].mesh.surface_get_array_index_len(0)==55122,"far geometry")
		check(pair[1].scale.x>previous and pair[1].transform==pair[2].transform,"scale")
		previous=pair[1].scale.x
		check(pair[1].visible and not pair[2].visible,"near")
		check(is_equal_approx(pair[0].rotation.y,w.facing(c)),"gate facing")
		var flag=pair[0].get_node("Standard")
		check(absf(flag.position.y-pair[1].scale.y*m.get_aabb().end.y)<.5,"flag")
		for point in [Vector3(0,5.75,-1.),Vector3(3.,1.,2.)]:
			check(g.pick(g.screen(pair[1].global_transform*point),true)==10000+c.p,"pick "+str(point))
		w.update(0.,pair[0].global_position+Vector3.UP*100.)
		check(not pair[1].visible and pair[2].visible,"far")
	var old=w.local_lod.cd[0].get_node("Standard").frames
	c.side="wei"
	w.update(0.,g.cam.position)
	check(w.local_lod.cd[0].get_node("Standard").frames!=old,"capture")
	check(w.local_lod.cd[1].mesh==shared,"shared after capture")
	var selected=g.selected.duplicate()
	var day=s.state.day
	for id in ["classic","scroll","hero"]:
		g.styles.apply(id,false)
		w.update(0.,g.cam.position)
		var m=w.local_lod.cd[1].mesh
		check((m.get_meta("model_id","")=="MAP-135")==(id=="hero"),id)
		check(g.selected==selected and s.state.day==day and c.side=="wei","state "+id)
	w.renderer.chique=[null,null]
	var fallback=w.renderer.landmark(c,0,true,true,"cd","0000ff",4)
	check(fallback!=null and not fallback.has_meta("model_id"),"missing asset fallback")
	print("CHIQUE5194 ",count," checks, ",failures," failures")
	quit(int(failures>0))
