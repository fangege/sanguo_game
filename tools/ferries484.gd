extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wu","228")
	var w=g.world
	var s=g.sim
	var controls=load("res://game/controls_test.gd").new()
	assert(w.landings.size()==43 and w.landings.size()==s.river.docks.size())
	var highest=-INF
	var largest=0.
	var water_samples=0
	for i in s.river.docks:
		var pier=w.landings[i]
		assert(pier.berth in s.river.berths[i] and not pier.has("narrow"))
		largest=maxf(largest,pier.last_step-.32)
		var side=Vector2(pier.axis.y,-pier.axis.x)
		for x in range(-7,8):
			for z in range(-3,10):
				var bed=w.Landing.bed(w,pier.tip+side*(x*.25)+pier.axis*(z*.25))
				highest=maxf(highest,bed)
				water_samples+=1
	print("water samples ",water_samples," highest bed ",highest," largest step ",largest)
	assert(highest<-.12 and largest<.19)
	g.styles.apply("hero",false)
	for i in s.river.docks:
		var pier=w.landings[i]
		g.focus=w.logical_map(pier.tip)
		g.smooth=g.focus
		await controls.draw(g)
		var group=w.active[w.chunk(s.point(i))]
		var model=group.get_node("Landing_"+str(i))
		assert(model.mesh==pier.mesh and model.is_visible_in_tree())
		var head=model.to_global(Vector3(0,2.9,pier.span))
		assert(head.distance_to(w.dock_point(i))<.001)
		g.mouse=Vector2(12,12)
		await controls.draw(g)
		assert(g.labels.is_empty() and g.hover==-1)
		var roof=g.screen(head-Vector3.UP*.67)
		assert(g.pick(roof)==30000+i)
		g.mouse=roof
		await controls.draw(g)
		assert(g.labels.size()==1 and g.labels.has(30000+i))
		var boat=g.screen(model.to_global(Vector3(0,.35,pier.span+1.7)))
		assert(g.pick(boat)==30000+i)
		var plank=g.screen(model.to_global(Vector3(0,.62,pier.span-1.65)))
		assert(g.pick(plank)==30000+i)
		g.mouse=Vector2(12,12)
		await controls.draw(g)
		assert(g.hover==-1 and g.labels.is_empty())
		g.mouse=roof
		await controls.draw(g)
		controls.click(g,roof)
		assert(g.panel=="渡口" and g.selected_build==i)
		g.panel=""
		print("dock ",i," ",s.river.docks[i])
	for theme in ["classic","pixel","ink","dark"]:
		g.styles.apply(theme,false)
		await controls.draw(g)
		var bank=s.river.docks.keys().back()
		assert(w.active[w.chunk(s.point(bank))].has_node("Landing_"+str(bank)))
	print("PASS ferries484 all landings, skiffs, click targets and five styles")
	quit()
