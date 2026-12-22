extends SceneTree
# godot --headless --main-pack build/SanGuo-M5.14.1.exe -s /absolute/path/to/scroll5141.gd
var failures=0
var checks=0
func _initialize():call_deferred("run")
func check(ok,title):
	checks+=1
	if not ok:
		failures+=1
		if failures<10:push_error(title)
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.styles.tests=true
	var ui=load("res://game/controls_test.gd").new()
	var h=g.hud
	var w=g.world
	await ui.draw(g)
	check(h.era_scroll.atlas!=null,"画卷素材")
	for i in 3:
		ui.hit_button(g,"画卷/"+str(i))
		await ui.draw(g)
		check(h.era_scroll.selected==i and g.era_pick=="","选中画卷")
		ui.hit_button(g,"出卷")
		await ui.draw(g)
		check(g.era_pick==g.sim.eras.YEARS[i],"势力页")
		ui.key(g,KEY_ESCAPE)
		await ui.draw(g)
	ui.key(g,KEY_RIGHT)
	ui.key(g,KEY_ENTER)
	check(g.era_pick=="190","方向键与确认")
	ui.key(g,KEY_ESCAPE)
	await ui.draw(g)
	ui.hit_button(g,"展开/演武")
	await ui.draw(g)
	check(h.buttons.size()==7,"六个演武入口与关闭区")
	ui.click(g,Vector2(700,325))
	check(not h.era_scroll.popup and not g.era_pick,"弹层拦截点击")
	await ui.draw(g)
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=Vector2(1095,420)
	ev.pressed=true
	ev.double_click=true
	g._input(ev)
	check(g.era_pick=="228","双击画卷")
	ui.key(g,KEY_ESCAPE)
	var art=h.era_scroll.atlas
	h.era_scroll.atlas=null
	await ui.draw(g)
	check(h.buttons.size()==8,"缺图仍能选择及打开菜单")
	h.era_scroll.atlas=art
	ui.hit_button(g,"展开/主题")
	await ui.draw(g)
	ui.hit_button(g,"主题/scroll")
	g.begin("dong","190")
	var a=g.sim.cities.values().filter(func(c):return c.title=="洛阳")[0]
	var b=g.sim.cities.values().filter(func(c):return c.title=="虎牢关")[0]
	g.focus=g.sim.point(a.p).lerp(g.sim.point(b.p),.5)
	g.smooth=g.focus
	var pose={}
	var roads=g.sim.roads.duplicate()
	for z in [28.,54.,96.,145.]:
		g.distance=z
		g.zoom=z
		for j in 8:
			g.yaw=j*PI/4.
			await ui.draw(g)
			for c in [a,b]:
				var pair=w.local_lod[c.id]
				if not pose.has(c.id):pose[c.id]=pair[1].global_transform
				check(pair[1].global_transform.is_equal_approx(pose[c.id]),"相机改变不旋转缩放模型")
				check(pair[1].visible!=pair[2].visible,"只绘制一档模型")
				if z==96.:check(g.pick(g.city_xy(c))==10000+c.p,"城关点选 "+c.title)
	var total=0
	var mountains=0
	var trees=0
	for c in g.sim.cities.values():
		for near in [true,false]:
			var model=w.renderer.landmark(c,0,near,w.catalog_capital(c.id),c.id,"ac8439",0)
			var bounds=model.get_aabb().size
			check(model is ArrayMesh and bounds.x>1. and bounds.y>1. and bounds.z>1.,c.title)
		total+=1
	for small in [false,true]:
		var start=mountains
		var begin=trees
		for k in w.zones:
			var batch=Node3D.new()
			w.renderer.forests(w,k,batch,small)
			for stand in batch.get_children():
				var id=int(str(stand.name).get_slice("_",1))
				var mesh=stand.multimesh.mesh
				check(mesh is ArrayMesh and mesh.get_aabb().size.z>.1,"景物体积")
				var radius=0.
				for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					radius=maxf(radius,Vector2(v.x,v.z).length())
				for tr in stand.get_meta("placements"):
					var p=Vector2(tr.origin.x,tr.origin.z)
					var margin=w.renderer.clearance(p)-radius*tr.basis.x.length()
					if id>=20:
						mountains+=1
						check(margin>=1.54,"山脚占道")
					elif id<=5:
						trees+=1
						check(margin>=1.54,"树冠占道")
			batch.free()
		print("far=",small," peaks=",mountains-start," trees=",trees-begin)
	check(total==77 and mountains>0 and trees>0,"全图检查")
	check(g.sim.roads==roads,"道路数据不变")
	print("scroll checks=",checks," failures=",failures," sites=",total," peaks=",mountains," trees=",trees," roads=",roads.size())
	quit(1 if failures else 0)
