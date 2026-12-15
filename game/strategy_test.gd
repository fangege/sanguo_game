extends RefCounted
func run(g):
	var s=g.sim
	s.reset()
	s.rng.seed=285
	var h=s.cities[s.home()]
	var east=s.cities[s.idx([21,2])]
	var before=east.gold
	var own=h.gold
	assert(s.manage(h,"征兵"))
	assert(east.gold==before and h.gold==own-300)
	var regular=s.daily_income(h)[0]
	h.tax=2
	assert(s.daily_income(h)[0]>regular)
	h.tax=0
	assert(s.daily_income(h)[0]<regular)
	h.policy=2
	var farm=h.farm
	s.daily()
	s.daily()
	assert(h.farm>farm)
	var start=h.food
	assert(s.economy.send(s,h,east.p,2))
	assert(h.food==start-1500)
	assert(s.save_game() and s.load_game())
	east=s.cities[east.p]
	h=s.cities[s.home()]
	assert(s.state.convoys.size()==1 and h.tax==0)
	var old=east.food
	for j in 12:s.economy.transit(s)
	assert(s.state.convoys.size()==0 and east.food==old+1500)
	assert(s.economy.send(s,h,east.p,1))
	var escort=s.armies[2]
	escort.p=s.state.convoys.front().route.front()
	s.economy.transit(s)
	assert(not s.state.convoys and east.food==old+1500)
	var a=s.armies[0]
	a.grain=0
	var men=a.men
	s.daily()
	assert(a.men<men and a.morale<88)
	print("PASS M2.7 local ledgers, tax, delegation, transit, interception, save, attrition")
	for seed_value in [285,642,732]:
		s.reset()
		s.rng.seed=seed_value
		var initial=s.cities[s.idx([18,6])].guard
		var recruited=false
		for j in 1200:
			if s.event:
				if s.event.kind=="提示":s.resolve()
				else:s.event={}
			if j==248:
				assert(s.save_game() and s.load_game())
			s.run(.2)
			if s.cities[s.idx([18,6])].guard>initial:recruited=true
		var seen={}
		for c in s.cities.values():
			assert(c.guard>=0 and c.gold>=0 and c.food>=0)
			assert(not c.gov or c.gov in c.pool)
			for n in c.pool+c.captives:
				assert(n not in seen,n)
				seen[n]=true
		for team in s.armies.values():
			for n in team.names:
				assert(n not in seen,n)
				seen[n]=true
		print("AI seed ",seed_value," days ",s.state.day," orders ",s.state.ai_orders," battles ",s.state.ai_battles," captures ",s.state.ai_captures)
		print(s.state.log.slice(0,4))
		assert(recruited and s.state.ai_orders>=2 and s.state.ai_battles>=1 and s.state.ai_captures>=1)
	print("PASS M2.8 AI operations, battles, captures and ownership")
	s.reset()
	g.chengdu()
	g.camera(1.)
	g.world.update(0,g.cam.position)
	var city=g.world.landmarks.cd
	assert(city[1].visible and not city[2].visible)
	g.distance=88
	g.zoom=88
	g.camera(1.)
	g.world.update(0,g.cam.position)
	assert(not city[1].visible and city[2].visible)
	g.action("郡府")
	assert(g.panel=="内政")
	g.action("全委任")
	assert(s.cities[s.home()].policy==1)
	g.action("派车")
	assert(s.state.convoys.size()==1)
	g.hud.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	print("PASS M2.8.5 Chengdu LOD and administration controls")
	if FileAccess.file_exists("res://build/cities/models.json"):
		g.world.external_catalog(ProjectSettings.globalize_path("res://build/cities"))
		assert(g.world.catalog.cd.model=="chengdu.glb")
		s.revision+=1
		g.world.update(0,g.cam.position)
		var ext=g.world.landmarks.cd
		for model in [ext[1],ext[2]]:
			var instance=model as MeshInstance3D
			if not instance:instance=model.find_child("*",true,false) as MeshInstance3D
			assert(instance!=null and instance.mesh and instance.mesh.get_surface_count()>=10)
		print("PASS external GLB import and model swap")
