extends SceneTree
var checks=0
var failures=0
var ui
var max_gap=0.
var max_contact=0.
var high=0.
var low=100.
func _initialize():run.call_deferred()

func verify(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<=10:push_error(str(label))

func edges(close):
	var stage=ui.scene.stage
	var t=stage.terrain
	for p in ui.b.land:
		var ring=t.contour(p,47.92)
		var center=ui.point(p)
		if ui.on_map(center):
			ui.pointer=center
			verify(ui.pick()==p,["center",p,close])
		if ui.b.land[p] not in ["桥梁","浅河","山峰"]:
			low=minf(low,t.place(p).y)
			high=maxf(high,t.place(p).y)
		var poly=ui.shape(p,47.92)
		if not close:verify(Geometry2D.triangulate_polygon(poly).size()>0,["fill",p])
		for i in 6:
			var q=p+ui.style.ACROSS[i]
			if not ui.b.land.has(q):continue
			var other=t.contour(q,47.92)
			for j in 5:
				var a=ring[(i*4+j)%24]
				var b=other[((i+4)*4-j)%24]
				max_gap=maxf(max_gap,a.distance_to(b))
			var inside=stage.canvas(poly[i*4+2]).lerp(center,.18)
			if ui.on_map(inside):
				ui.pointer=inside
				verify(ui.pick()==p,["inside",p,i,close])

func feet():
	var stage=ui.scene.stage
	var terrain=stage.terrain
	for id in stage.medium:
		var rank=stage.medium[id]
		var mm=rank.multimesh
		for i in mm.instance_count:
			var q=rank.global_transform*mm.get_instance_transform(i).origin
			max_contact=maxf(max_contact,absf(q.y-terrain.contact_height(q.x,q.z)))
			verify(is_finite(q.y),["foot",id,i])

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.battles.themes.choose("jade")
	seed(5241)
	g.begin("wu","228")
	g.panel="选国"
	g.battles.open(g,"hex",1)
	ui=g.rts
	ui.command("南方山地")
	for ford in [true,false]:
		if not ford:
			var req=ui.samples[6].duplicate(true)
			req.waterway=false
			req.ground_seed=2531
			ui.start(req,Vector2.ZERO)
		var stage=ui.scene.stage
		verify(stage.terrain.rolling,"variant")
		edges(false)
		feet()
		ui.command("镜头")
		edges(true)
		feet()
		ui.command("镜头")
		if ford:
			for y in [1,4,7]:
				var q=stage.terrain.place(ui.b.at(6,y))
				verify(is_equal_approx(stage.terrain.contact_height(q.x,q.z),.22),"deck")
		var u=ui.b.units[1]
		var saved=ui.scene.snapshot()
		verify(ui.b.move(u,ui.b.at(3,4)),"move")
		ui.scene.animate(saved)
		for frame in 17:
			ui.scene.age=ui.scene.duration*frame/16.
			stage.update_units(ui.scene)
			feet()
	verify(max_gap<.001,"height discontinuity")
	verify(max_contact<.005,"grounding")
	verify(high-low>2.5,"range")
	print("RELIEF5241 checks=",checks," failures=",failures," edge_gap=",max_gap," foot_gap=",max_contact," elevations=",low,"..",high)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
