extends SceneTree
var hits=0
var failures=0
func check(value,label):
	hits+=1
	if not value:
		failures+=1
		push_error(label)

func _initialize():run.call_deferred()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.begin("liao","228")
	var a=g.sim.armies[0]
	for name in ["classic","scroll","hero"]:
		g.styles.apply(name,false)
		for distance in [44.,96.,42.]:
			g.world.update(.4,g.world.place(a.p)+Vector3.UP*distance)
			var squad=g.world.mounts[0]
			check(squad.visible and squad.get_child_count()==a.names.size(),"party")
			for mount in squad.get_children():
				check(mount.rider.model_id==preload("res://game/themes/gallery_assets.gd").lookup(a.names[mount.get_index()])[0] and mount.rider.detailed==(distance<70),"officer LOD")
				check(mount.rider.dye==Color(g.world.dye(a.side)),"faction color")
				check((mount.banner!=null)==(mount.get_index()==0),"leader flag")
				mount.animate(.3,true)
				check(mount.rider.last_motion.y==1.,"march")
				check(int(mount.rider.motion_data.joints) in [35,39] and mount.rider.clip_name=="奔跑","four independent hooves on map")
				var phase=mount.rider.clip_phase
				mount.animate(.46,true)
				check(absf(phase-mount.rider.clip_phase)>.01,"map gallop advances")
				mount.animate(.5,false)
				check(mount.rider.clip_name=="待机","map idle")
	print("PASS map mounts all themes")
	g.battles.themes.path=""
	g.battles.themes.choose("hero")
	g.begin("wu","228")
	g.panel="选国"
	check(g.battles.open(g,"hex",1),"start")
	var ui=g.rts
	var scene=ui.scene
	var stage=scene.stage
	var b=ui.b
	var controls=preload("res://game/controls_test.gd").new()
	controls.key(g,KEY_F12)
	check(ui.stats_visible,"show metrics")
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	controls.key(g,KEY_F12)
	check(not ui.stats_visible,"hide metrics")
	var counts=[12,16,16,14,6,6,1]
	check(stage.medium.size()==14 and stage.engines.is_empty(),"no duplicated catapults")
	for side in 2:
		for k in 7:
			var rank=stage.medium[7*side+k]
			check(rank.role==k and rank.multimesh.instance_count==counts[k],"role count")
			check(rank.motion_data.has("timber")==(k==6),"timber isolated to catapult")
			if k==6 and rank.motion_data.has("timber"):
				var mat=rank.material_override
				check(mat.get_shader_parameter("has_timber")==true,"timber enabled")
				check(mat.get_shader_parameter("wood_map")==stage.medium[6].motion_data.timber.texture,"shared grain")
				for mesh in [rank.near_mesh,rank.far_mesh]:
					var uv=mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
					check(uv.size()==2*mesh.surface_get_array_len(0),"timber coordinates")
					check(uv.has(0.) and Array(uv).max()>.1 and Array(uv).max()<=1.,"wood and unpainted parts")
			if k in [4,5]:
				check(rank.motion_data.joints==18,"battle hoof rig")
			check(rank.dye==Color(ui.style.dyes[side]),"battle colors")
			check(rank.near_mesh==stage.medium[k].near_mesh,"shared model")
			var full=rank.near_mesh.surface_get_array_index_len(0)/3
			check(full==rank.COUNTS[k] and full*counts[k]<=320000,"triangle budget")
			check(rank.far_mesh.surface_get_array_index_len(0)<full,"distant reduction")
			check(rank.multimesh.mesh==rank.far_mesh,"overview")
			check(rank.motion_data.atlas==stage.medium[k].motion_data.atlas,"shared animation texture")
			check(rank.motion_data.clips.size()==[5,6,6,7,6,6,6][k],"actions")
			for i in rank.motion_data.clips.size():
				rank.play(i,.52)
				check(rank.clip_name==rank.motion_data.clips[i][0] and is_equal_approx(rank.material_override.get_shader_parameter("row"),51.*i+26.),"sample")
			rank.play(0,0.)
			var verts=rank.near_mesh.surface_get_arrays(0)
			var colors=verts[Mesh.ARRAY_TEX_UV]
			check(Array(colors).any(func(p):return p.y>.8),"paint")
	for k in 7:
		var u=b.units[k]
		var enemy=b.units[7+k]
		var home=u.p
		var origin=enemy.p
		u.p=b.at(4,4)
		enemy.p=b.at(4+b.RANGE[k],4)
		stage.close_up(stage.terrain.place(u.p))
		var saved=scene.snapshot()
		check(b.attack(u,enemy.p),"attack "+str(k))
		scene.animate(saved)
		check(scene.action==["短兵","盾击","长枪","射箭","冲击","冲击","投石"][k],"action")
		scene.age=scene.duration*(.15 if k==3 else .20 if k==6 else scene.impact)
		stage.update_units(scene)
		var rank=stage.medium[k]
		check(rank.multimesh.mesh==rank.near_mesh and rank.last_motion.z>.4,"strike "+str(k))
		check(rank.clip_name==["挥锤","盾击","突刺","射击","挥刀","冲锋","发射"][k],"attack animation")
		scene.age=scene.duration*(scene.impact+.09)
		stage.update_units(scene)
		if scene.counts[k+7]>b.army.count[k+7]:
			check(stage.medium[k+7].clip_name==("受击" if b.units.has(k+7) else ("倒地" if k!=6 else "损毁")),"damage animation")
		scene.age=scene.duration*(.15 if k==3 else .20 if k==6 else scene.impact)
		stage.update_units(scene)
		if k==6:
			check(rank.clip_name=="发射" and rank.clip_phase>=.18 and stage.shots[0].visible,"catapult")
		scene.age=scene.duration
		stage.update_units(scene)
		check(rank.last_motion.z==0.,"recover")
		u.p=home
		enemy.p=origin
	var count=b.army.count.duplicate()
	for name in ["jade","ink","hero"]:
		ui.themes.choose(name)
		ui.build_view(true)
		check(ui.b==b and b.army.count==count,"no replay")
		check(scene.stage.medium.size()==14,"theme")
		check(scene.stage.engines.size()==0,"crew")
	print("MEDIUM5218 ",hits," checks, ",failures," failures")
	quit(int(failures>0))
