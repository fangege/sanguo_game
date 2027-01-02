extends SceneTree
var checks=0
var failed=0
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		if failed<10:print("FAIL ",label)
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.begin("cao","190")
	var s=g.sim
	var w=g.wash
	var ctl=load("res://game/controls_test.gd").new()
	g.hud.s=s
	g.camera(2.)
	g.world.update(.1,g.cam.position)
	g.mouse=Vector2(600,300)
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	w.sync(g)
	check(not w.shown,"opening remains clear")
	g.selected=[]
	var unit=s.armies[0]
	var pos=g.unit_xy(unit)
	ctl.click(g,pos,MOUSE_BUTTON_LEFT)
	print("click ",pos," selected ",g.selected)
	s.state.allies={"cao":{"bei":10},"bei":{"cao":10}}
	s.peace.engage(s,"cao","dong")
	s.peace.engage(s,"cao","shao")
	s.peace.engage(s,"cao","shu_y")
	w.sync(g)
	check(w.shown and w.material!=null and g.world.ground_node.material_overlay==w.material,"terrain overlay")
	var expected={"cao":"己方","bei":"盟友","dong":"敌方","shao":"敌方","shu_y":"敌方","ma":"中立"}
	for x in expected:check(w.colors(s)[x]==expected[x],"relation "+x)
	var img=w.raster(s,w.colors(s),2)
	var colors={}
	for p in s.cells.size():
		var xy=Vector2i(((s.point(p)+w.OFFSET)*2.).round())
		var col=img.get_pixelv(xy)
		if not s.legal(p):
			check(col.a==0,"blocked")
			continue
		var name=s.land.relation(s,s.land.control(s,p))
		colors[name]=colors.get(name,0)+1
		check(col.to_html(false)==w.COLORS[name].to_html(false) and absf(col.a-.24)<.01,"pixel "+str(p))
	check(colors.size()==4,"four colors")
	print("COLORS ",colors)
	if OS.get_cmdline_user_args():
		var path=OS.get_cmdline_user_args()[0].get_base_dir()
		img.save_png(path+"/wash.png")
		var data=FileAccess.open(path+"/colors.json",FileAccess.WRITE)
		data.store_string(JSON.stringify(w.colors(s)))
		data.close()
	var rev=w.revision
	for i in 30:w.sync(g)
	check(rev==w.revision,"reuse")
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	g.hud.territories.refresh(g.hud)
	check(g.hud.territories.painted.size()==s.graph.weights.size() and g.hud.territories.seams.size()>0,"political map")
	for year in ["190","196","228"]:
		for side in s.eras.campaigns[year].starts:
			var preview=g.hud.lords.projection(g.hud,year,side)
			check(preview and preview.mesh and preview.nodes,"opening "+year+" "+side)
	s.state.fronts.erase(s.peace.key("cao","dong"))
	s.state.truces={s.peace.key("cao","dong"):10}
	w.sync(g)
	check(w.revision>rev and w.colors(s)["dong"]=="中立","truce")
	var city=s.cities[unit.p]
	var side=city.side
	city.side="bei"
	w.sync(g)
	check(w.revision==rev+2,"occupation")
	city.side=side
	s.state.fog=true
	w.sync(g)
	var fog=w.raster(s,w.colors(s),1)
	for p in s.land.owner:
		var xy=Vector2i((s.point(p)+w.OFFSET).round())
		check((fog.get_pixelv(xy).a>0)==(s.land.observed(s,p)!=""),"fog "+str(p)+" "+s.land.observed(s,p)+" col="+str(fog.get_pixelv(xy)))
	ctl.key(g,KEY_V)
	w.sync(g)
	check(not w.shown and not g.world.ground_node.material_overlay,"toggle off")
	ctl.key(g,KEY_V)
	w.sync(g)
	check(w.shown,"toggle on")
	g.panel="帮助"
	w.sync(g)
	check(not w.shown,"panel")
	g.panel=""
	g.turns.active=true
	w.sync(g)
	check(not w.shown,"turn")
	g.turns.active=false
	g.mobile.enabled=true
	w.sync(g)
	check(not w.shown,"mobile idle")
	g.mobile.aiming=true
	w.sync(g)
	check(w.shown,"mobile aim")
	g.mobile.aiming=false
	g.mobile.enabled=false
	var target=s.links[unit.p].filter(func(n):return s.legal(n) and n not in s.cities)[0]
	g.orders.travel(g,target)
	w.sync(g)
	check(not w.shown and not g.world.ground_node.material_overlay,"orders")
	ctl.key(g,KEY_ESCAPE)
	w.sync(g)
	check(not g.selected and not w.shown,"clear")
	print("WASH checks=",checks," failed=",failed)
	quit(int(failed>0))
